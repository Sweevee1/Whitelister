import hmac
import logging
import logging.handlers
import os
import threading
import time
from datetime import datetime, timezone

from flask import Flask, jsonify, redirect, render_template, request

from .amp_client import (
    FAIRY_ROLE,
    GAMEMODES,
    ROLES,
    USERNAME_RE,
    AMPAuthError,
    AMPClient,
    AMPCommandError,
)
from .amp_console_watcher import RetryNames, start_console_watcher
from .config_store import ConfigStore
from .database import (
    delete_entry,
    entry_exists,
    extend_entry,
    get_all_entries,
    get_role,
    init_db,
    set_needs_cleanup,
    upsert_entry,
)
from .fairy import (
    DEFAULT_FAIRY_CONFIG,
    end_fairy,
    end_for_removal,
    fairy_config,
    send_view_distance,
    start_fairy,
    validate_fairy_section,
)
from .scheduler import start_expiry_thread
from .twitch_client import (
    TwitchEventSubClient,
    build_auth_url,
    exchange_code,
    get_broadcaster_id,
    get_rewards,
)

FAIRY_DISABLED_MSG = (
    "the fairy role is disabled - enable it in Settings -> Fairy role "
    "(and install the fairy datapack) first"
)


# How long a redemption waits for the first answer to "whitelist list" after a restart.
WHITELIST_LOAD_WAIT_SECONDS = 20
# The cached whitelist is refreshed once a minute, so it can still list someone we removed.
RECENTLY_REMOVED_SECONDS = 150


def _build_rewards_map(twitch_cfg: dict) -> dict:
    return {
        r["reward_id"]: r.get("gamemode", "survival")
        for r in twitch_cfg.get("rewards", [])
        if r.get("reward_id")
    }


def _setup_logging(config: dict) -> None:
    level_name = config.get("logging", {}).get("level", "INFO").upper()
    level = getattr(logging, level_name, logging.INFO)
    handlers = [logging.StreamHandler()]
    log_file = config.get("logging", {}).get("file", "")
    if log_file:
        os.makedirs(os.path.dirname(log_file), exist_ok=True)
        handlers.append(
            logging.handlers.RotatingFileHandler(
                log_file, maxBytes=10_000_000, backupCount=3
            )
        )
    logging.basicConfig(
        level=level,
        handlers=handlers,
        format="%(asctime)s %(name)s %(levelname)s %(message)s",
    )


def _restore_whitelist(conn, amp_client: AMPClient, db_lock: threading.Lock) -> None:
    logger = logging.getLogger(__name__)
    with db_lock:
        entries = get_all_entries(conn)
    now = int(time.time())
    for username, _, expires_at, _role in entries:
        if expires_at > now:
            try:
                amp_client.whitelist_add(username)
                exp_iso = datetime.fromtimestamp(expires_at, tz=timezone.utc).isoformat()
                logger.info("Restored whitelist entry: %s (expires %s)", username, exp_iso)
            except (AMPAuthError, AMPCommandError) as e:
                logger.error("Failed to restore %s: %s", username, e)


DEFAULT_CONFIG = {
    "amp": {"url": "", "username": "admin", "password": "", "instance_id": ""},
    "service": {
        "host": "0.0.0.0",
        "port": 8765,
        "whitelist_duration_seconds": 7200,
        "expiry_check_interval_seconds": 60,
        "secret_token": "",
    },
    "twitch": {
        "client_id": "", "client_secret": "", "channel_name": "",
        "rewards": [], "access_token": "", "refresh_token": "", "broadcaster_id": "",
    },
    "database": {"path": "/config/whitelist.db"},
    "logging": {"level": "INFO", "file": ""},
    "fairy": dict(DEFAULT_FAIRY_CONFIG),
}


def create_app(config_path: str = None) -> Flask:
    if config_path is None:
        config_path = os.environ.get("CONFIG_PATH", "config.yaml")
    if not os.path.exists(config_path):
        os.makedirs(os.path.dirname(os.path.abspath(config_path)), exist_ok=True)
        ConfigStore(config_path).write(DEFAULT_CONFIG)
    store = ConfigStore(config_path)
    config = store.read()

    # One-time migration: legacy single `reward_id` -> `rewards` list. An empty
    # rewards list preserves today's behavior (any redemption whitelists, no gamemode
    # change); a non-empty legacy reward_id becomes a single entry. Persisted to disk
    # immediately so every other route (which re-reads the file fresh) sees the new
    # schema too, not just this in-memory `config`.
    twitch_migrating = config.setdefault("twitch", {})
    legacy_reward_id = twitch_migrating.pop("reward_id", None)
    if legacy_reward_id is not None:
        if legacy_reward_id and not twitch_migrating.get("rewards"):
            twitch_migrating["rewards"] = [
                {"reward_id": legacy_reward_id, "title": "", "gamemode": "survival"}
            ]
        else:
            twitch_migrating.setdefault("rewards", [])
        store.write(config)

    _setup_logging(config)
    logger = logging.getLogger(__name__)

    conn = init_db(config["database"]["path"])
    db_lock = threading.Lock()
    # Held for each whole add/change/remove of a player (AMP commands + DB), so a renewal
    # and an expiry of the same player can't interleave.
    ops_lock = threading.RLock()
    retry_joins = RetryNames()
    whitelist_cache: list = []  # names on AMP's actual whitelist, refreshed by the console watcher
    whitelist_cache_lock = threading.Lock()
    whitelist_loaded = threading.Event()  # set once the cache holds a real answer
    recently_removed: dict = {}  # username.lower() -> monotonic time; the cache lags behind
    amp = AMPClient(
        base_url=config["amp"]["url"],
        username=config["amp"]["username"],
        password=config["amp"]["password"],
        instance_id=config["amp"].get("instance_id", ""),
    )
    secret_token: str = config["service"].get("secret_token", "") or ""
    duration: int = int(config["service"]["whitelist_duration_seconds"])

    def _on_removed(username: str) -> None:
        with whitelist_cache_lock:
            recently_removed[username.lower()] = time.monotonic()

    if config["amp"].get("url") and config["amp"].get("password"):
        _restore_whitelist(conn, amp, db_lock)
        start_console_watcher(amp, retry_joins, whitelist_cache, whitelist_cache_lock,
                              whitelist_loaded, conn, db_lock, store.read, ops_lock)
    start_expiry_thread(
        conn, amp, db_lock, int(config["service"]["expiry_check_interval_seconds"]),
        get_config=store.read, ops_lock=ops_lock, on_removed=_on_removed,
    )

    # Mutable container so nested functions can reassign the client reference
    twitch_state = {"client": None}

    app = Flask(__name__)
    app.extensions["whitelister"] = {  # shared state, for tests
        "conn": conn, "whitelist_cache": whitelist_cache, "whitelist_loaded": whitelist_loaded,
        "retry_joins": retry_joins, "on_removed": _on_removed,
    }

    # ── Shared helpers ───────────────────────────────────────────────────────

    def _permanent_players(tracked_lower: set) -> list:
        with whitelist_cache_lock:
            cached = list(whitelist_cache)
            cutoff = time.monotonic() - RECENTLY_REMOVED_SECONDS
            for key in [k for k, at in recently_removed.items() if at < cutoff]:
                del recently_removed[key]
            skip = tracked_lower | set(recently_removed)
        return [name for name in cached if name.lower() not in skip]

    def _may_redeem_for(username: str) -> bool:
        """False for permanent players (on the server's whitelist, but not a guest of ours).
        Viewers type any name they like, and a guest entry would change that player's role
        now and take them off the whitelist when it expires."""
        with db_lock:
            if entry_exists(conn, username):
                return True
        if not whitelist_loaded.is_set():
            logger.error("Ignored redemption for %s: the server's whitelist hasn't been read "
                         "yet, so permanent players can't be told apart", username)
            return False
        if username.lower() in {name.lower() for name in _permanent_players(set())}:
            logger.warning("Ignored redemption for %s: they are permanently whitelisted",
                           username)
            return False
        return True

    def _authorized() -> bool:
        if not secret_token:
            return True
        given = request.headers.get("Authorization", "")
        return hmac.compare_digest(given.encode(), f"Bearer {secret_token}".encode())

    def _apply_role_change(username: str, old_role, new_role) -> None:
        """Switch fairy mode immediately if the player happens to be online already (these
        commands are no-ops if offline). Gamemode roles wait in the DB for the next join,
        except for a fairy who is online now: fairy:end puts them in survival."""
        fcfg = fairy_config(store.read())
        if new_role == FAIRY_ROLE and fcfg["enabled"]:
            with db_lock:
                set_needs_cleanup(conn, username, True)
            try:
                start_fairy(amp, username, store.read())
            except (AMPAuthError, AMPCommandError) as e:
                logger.warning("Could not start fairy for %s, will try again: %s", username, e)
                retry_joins.add(username)
        elif old_role == FAIRY_ROLE and new_role != FAIRY_ROLE:
            ok = end_fairy(amp, username)
            if ok and new_role in GAMEMODES:
                try:
                    amp.set_gamemode(username, new_role)
                except (AMPAuthError, AMPCommandError) as e:
                    logger.warning("Could not set gamemode for %s: %s", username, e)
                    ok = False
            if not ok:
                retry_joins.add(username)

    def _whitelist_player(username: str, gamemode: str = None) -> bool:
        if not USERNAME_RE.match(username):
            logger.warning("Ignored invalid username from Twitch: %r", username)
            return False
        role = gamemode or None
        if role == FAIRY_ROLE and not fairy_config(store.read())["enabled"]:
            logger.warning("Reward grants the fairy role but it is disabled; "
                           "whitelisting %s without a role", username)
            role = None
        # Outside ops_lock: the watcher thread needs that lock too.
        whitelist_loaded.wait(WHITELIST_LOAD_WAIT_SECONDS)
        with ops_lock:
            if not _may_redeem_for(username):
                return False
            try:
                amp.whitelist_add(username)
            except (AMPAuthError, AMPCommandError) as e:
                logger.error("AMP error whitelisting %s: %s", username, e)
                return False
            now = int(time.time())
            expires_at = now + duration
            with db_lock:
                old_role = get_role(conn, username)
                upsert_entry(conn, username, now, expires_at, role,
                             gamemode_pending=role in GAMEMODES)
            dt = datetime.fromtimestamp(expires_at, tz=timezone.utc)
            logger.info("Whitelisted %s via Twitch until %s (role: %s)",
                        username, dt.isoformat(), role or "none")
            _apply_role_change(username, old_role, role)
        return True

    def _player_rows(entries, now: int) -> list:
        players = []
        for username, _added_at, expires_at, role in entries:
            if expires_at > now:
                dt = datetime.fromtimestamp(expires_at, tz=timezone.utc)
                players.append({
                    "username": username,
                    "expires_at": expires_at,
                    "expires_str": f"{dt.hour}:{dt.minute:02d} UTC",
                    "role": role,
                })
        players.sort(key=lambda p: p["expires_at"])
        return players

    def _save_twitch_tokens(access_token: str, refresh_token: str) -> None:
        with store.lock:
            cfg = store.read()
            cfg.setdefault("twitch", {})
            cfg["twitch"]["access_token"] = access_token
            cfg["twitch"]["refresh_token"] = refresh_token
            store.write(cfg)

    def _start_twitch_client(twitch_cfg: dict) -> None:
        if twitch_state["client"]:
            twitch_state["client"].stop()
            twitch_state["client"] = None
        client = TwitchEventSubClient(
            client_id=twitch_cfg["client_id"],
            client_secret=twitch_cfg["client_secret"],
            access_token=twitch_cfg["access_token"],
            refresh_token=twitch_cfg["refresh_token"],
            broadcaster_id=twitch_cfg["broadcaster_id"],
            rewards=_build_rewards_map(twitch_cfg),
            on_redemption=_whitelist_player,
            on_token_refresh=_save_twitch_tokens,
        )
        client.start()
        twitch_state["client"] = client
        logger.info("Twitch EventSub client started")

    def _twitch_redirect_uri() -> str:
        return request.url_root.rstrip("/") + "/twitch/callback"

    # Auto-start Twitch if fully configured
    twitch_cfg = config.get("twitch", {})
    if (twitch_cfg.get("client_id") and twitch_cfg.get("access_token")
            and twitch_cfg.get("broadcaster_id")):
        try:
            _start_twitch_client(twitch_cfg)
        except Exception as e:
            logger.error("Failed to start Twitch client: %s", e)

    # ── Routes ───────────────────────────────────────────────────────────────

    @app.route("/", methods=["GET"])
    def dashboard():
        now = int(time.time())
        with db_lock:
            entries = get_all_entries(conn)
        tracked_lower = {row[0].lower() for row in entries}
        players = _player_rows(entries, now)
        permanent_players = _permanent_players(tracked_lower)

        cfg = store.read()
        cfg["fairy"] = fairy_config(cfg)

        client = twitch_state["client"]
        twitch_status = client.status if client else "disconnected"

        return render_template(
            "index.html",
            players=players,
            permanent_players=permanent_players,
            duration_hours=duration // 3600,
            config=cfg,
            secret_token=secret_token,
            twitch_status=twitch_status,
        )

    @app.route("/health", methods=["GET"])
    def health():
        return jsonify({"status": "ok"})

    @app.route("/amp/status")
    def amp_status():
        try:
            data = amp.get_status()
            module = data.get("Module") or data.get("ModuleName")
            state = data.get("State")
            logger.debug("AMP status raw response: %s", data)
            if not module and not amp._instance_id:
                return jsonify({
                    "status": "wrong_url",
                    "message": "Connected to AMP but this looks like the ADS panel. "
                               "Go to Settings → AMP Connection, click Load, then click "
                               "Use next to your Minecraft instance.",
                })
            return jsonify({"status": "connected", "module": module or "unknown", "state": state})
        except AMPAuthError as e:
            msg = str(e)
            reason = "unreachable" if "request failed" in msg else "auth_failed"
            return jsonify({"status": "error", "reason": reason, "message": msg})
        except AMPCommandError as e:
            return jsonify({"status": "error", "reason": "command_error", "message": str(e)})
        except Exception as e:
            return jsonify({"status": "error", "reason": "unreachable", "message": str(e)})

    @app.route("/amp/instances")
    def amp_instances():
        try:
            instances = amp.get_instances()
            return jsonify({"status": "ok", "instances": instances})
        except AMPAuthError as e:
            return jsonify({"status": "error", "message": str(e)}), 503
        except AMPCommandError as e:
            return jsonify({"status": "error", "message": str(e)}), 503
        except Exception as e:
            return jsonify({"status": "error", "message": str(e)}), 503

    # ── Settings ─────────────────────────────────────────────────────────────

    @app.route("/settings", methods=["GET"])
    def get_settings():
        cfg = store.read()
        return jsonify({
            "amp": cfg.get("amp", {}),
            "service": cfg.get("service", {}),
            "logging": cfg.get("logging", {}),
            "twitch": {k: v for k, v in cfg.get("twitch", {}).items()
                       if k not in ("access_token", "refresh_token", "broadcaster_id")},
            "fairy": fairy_config(cfg),
        })

    @app.route("/settings", methods=["POST"])
    def save_settings():
        with store.lock:
            result = _save_settings()
        # After letting go of the lock: a slow AMP must not hold up joins and expiries.
        cfg = store.read()
        if not isinstance(result, tuple) and fairy_config(cfg)["enabled"]:  # tuple = error
            try:
                send_view_distance(amp, cfg)
            except (AMPAuthError, AMPCommandError) as e:
                logger.warning("Fairy view distance not sent, the next fairy start will: %s", e)
        return result

    def _save_settings():
        data = request.get_json(silent=True)
        if data is None:
            return jsonify({"status": "error", "message": "invalid JSON"}), 400
        try:
            assert data.get("amp", {}).get("url"), "AMP URL is required"
            assert data.get("amp", {}).get("username"), "AMP username is required"
            int(data["service"]["whitelist_duration_seconds"])
            int(data["service"]["expiry_check_interval_seconds"])
        except (KeyError, TypeError, AssertionError) as e:
            return jsonify({"status": "error", "message": str(e)}), 400

        existing = store.read()

        # Fairy role (optional feature). Validate before touching anything else.
        new_fairy = fairy_config(existing)
        if "fairy" in data:
            err = validate_fairy_section(data["fairy"])
            if err:
                return jsonify({"status": "error", "message": err}), 400
            new_fairy.update(data["fairy"])
            new_fairy = fairy_config({"fairy": new_fairy})
        rewards_to_check = (data.get("twitch") or {}).get("rewards")
        if rewards_to_check is None:
            rewards_to_check = existing.get("twitch", {}).get("rewards", [])
        if (not new_fairy["enabled"] and isinstance(rewards_to_check, list)
                and any(isinstance(r, dict) and r.get("gamemode") == FAIRY_ROLE
                        for r in rewards_to_check)):
            return jsonify({
                "status": "error",
                "message": "a reward still grants the fairy role - change it before "
                           "disabling the fairy role",
            }), 400

        old_password = existing.get("amp", {}).get("password", "")
        existing["amp"] = data["amp"]

        # Hot-reload AMP client so changes take effect immediately without a restart
        amp_cfg = data["amp"]
        amp.reconfigure(
            base_url=amp_cfg["url"],
            username=amp_cfg["username"],
            password=amp_cfg.get("password") or old_password,
            instance_id=amp_cfg.get("instance_id", ""),
        )

        existing["service"] = data["service"]
        if "logging" in data:
            existing["logging"] = data["logging"]

        # Twitch: only update user-visible fields; preserve auth tokens
        if "twitch" in data:
            existing.setdefault("twitch", {})
            for field in ("client_id", "client_secret", "channel_name", "redirect_uri"):
                if field in data["twitch"]:
                    existing["twitch"][field] = data["twitch"][field]
            if "rewards" in data["twitch"]:
                rewards = data["twitch"]["rewards"]
                if not isinstance(rewards, list):
                    return jsonify({"status": "error", "message": "rewards must be a list"}), 400
                for r in rewards:
                    if not isinstance(r, dict) or not r.get("reward_id"):
                        return jsonify({"status": "error", "message": "each reward needs a reward_id"}), 400
                    if r.get("gamemode") not in ROLES:
                        return jsonify({"status": "error", "message": f"invalid gamemode: {r.get('gamemode')!r}"}), 400
                existing["twitch"]["rewards"] = rewards
            if twitch_state["client"]:
                twitch_state["client"].set_rewards(
                    _build_rewards_map(existing["twitch"]))

        existing["fairy"] = new_fairy

        store.write(existing)

        logger.info("Settings updated via dashboard")
        return jsonify({"status": "ok"})

    # ── Whitelist API ─────────────────────────────────────────────────────────

    @app.route("/whitelist", methods=["GET"])
    def list_whitelist():
        now = int(time.time())
        with db_lock:
            entries = get_all_entries(conn)
        tracked_lower = {row[0].lower() for row in entries}
        players = _player_rows(entries, now)
        permanent_players = _permanent_players(tracked_lower)
        return jsonify({"players": players, "permanent_players": permanent_players})

    @app.route("/whitelist", methods=["POST"])
    def add_to_whitelist():
        if not _authorized():
            return jsonify({"status": "error", "message": "unauthorized"}), 401

        data = request.get_json(silent=True)
        if data is None:
            return jsonify({"status": "error", "message": "invalid JSON"}), 400

        username = str(data.get("username", "")).strip()
        if not USERNAME_RE.match(username):
            return jsonify({
                "status": "error",
                "message": "invalid username (3-16 chars, letters/numbers/underscore only)",
            }), 400

        # Optional role: a gamemode (applied on first join) or "fairy". Leaving the
        # field out keeps the player's current role (e.g. when just extending time).
        role_given = "role" in data
        role = data.get("role")
        if role in ("", None):
            role = None
        elif role not in ROLES:
            return jsonify({
                "status": "error",
                "message": f"invalid role {role!r} (one of: {', '.join(sorted(ROLES))})",
            }), 400
        elif role == FAIRY_ROLE and not fairy_config(store.read())["enabled"]:
            return jsonify({"status": "error", "message": FAIRY_DISABLED_MSG}), 400

        custom_dur = data.get("duration_seconds")
        if custom_dur is not None:
            try:
                custom_dur = int(custom_dur)
                if custom_dur < 60:
                    raise ValueError
            except (TypeError, ValueError):
                return jsonify({"status": "error", "message": "duration_seconds must be at least 60"}), 400

        with ops_lock:
            try:
                amp.whitelist_add(username)
            except (AMPAuthError, AMPCommandError) as e:
                logger.error("AMP error adding %s: %s", username, e)
                return jsonify({"status": "error", "message": "AMP unreachable"}), 503

            now = int(time.time())
            expires_at = now + (custom_dur if custom_dur is not None else duration)
            with db_lock:
                old_role = get_role(conn, username)
                if role_given:
                    upsert_entry(conn, username, now, expires_at, role,
                                 gamemode_pending=role in GAMEMODES)
                else:
                    role = old_role
                    extend_entry(conn, username, now, expires_at)
            if role_given:
                _apply_role_change(username, old_role, role)

        expires_iso = (
            datetime.fromtimestamp(expires_at, tz=timezone.utc)
            .isoformat()
            .replace("+00:00", "Z")
        )
        logger.info("Whitelisted %s until %s (role: %s)", username, expires_iso, role or "none")
        return jsonify({"status": "ok", "username": username, "expires_at": expires_iso,
                        "role": role})

    @app.route("/whitelist/<username>", methods=["DELETE"])
    def remove_from_whitelist(username):
        if not _authorized():
            return jsonify({"status": "error", "message": "unauthorized"}), 401
        if not USERNAME_RE.match(username):  # it goes into a console command
            return jsonify({"status": "error", "message": "invalid username"}), 400
        with ops_lock:
            with db_lock:
                role = get_role(conn, username)
            # Fairies: fairy:end (+ optional kick) first. Never raises.
            end_for_removal(amp, username, role, store.read())
            try:
                amp.whitelist_remove(username)
            except (AMPAuthError, AMPCommandError) as e:
                logger.error("AMP error removing %s: %s", username, e)
                return jsonify({"status": "error", "message": "AMP unreachable"}), 503
            with db_lock:
                delete_entry(conn, username)
            _on_removed(username)
        logger.info("Manually removed %s from whitelist", username)
        return jsonify({"status": "ok", "username": username})

    # ── Twitch OAuth + EventSub ───────────────────────────────────────────────

    @app.route("/twitch/auth", methods=["GET", "POST"])
    def twitch_auth():
        if request.method == "GET":
            from flask import redirect as _redir, url_for as _url_for
            return _redir(_url_for("twitch_callback", **request.args))
        data = request.get_json(silent=True) or {}
        client_id = data.get("client_id", "").strip()
        client_secret = data.get("client_secret", "").strip()
        channel_name = data.get("channel_name", "").strip()
        redirect_uri = data.get("redirect_uri", "").strip() or _twitch_redirect_uri()

        if not client_id or not client_secret or not channel_name:
            return jsonify({
                "status": "error",
                "message": "Client ID, Client Secret and Channel Name are required",
            }), 400

        cfg = store.read()
        cfg.setdefault("twitch", {})
        cfg["twitch"]["client_id"] = client_id
        cfg["twitch"]["client_secret"] = client_secret
        cfg["twitch"]["channel_name"] = channel_name
        cfg["twitch"]["redirect_uri"] = redirect_uri
        store.write(cfg)

        auth_url = build_auth_url(client_id, redirect_uri)
        return jsonify({"auth_url": auth_url})

    @app.route("/twitch/callback")
    def twitch_callback():
        def _popup_html(msg_type: str, error: str = "") -> str:
            import json as _json
            payload = _json.dumps({"type": msg_type, "error": error})
            return f"""<!doctype html><html><body><script>
if (window.opener) {{
    window.opener.postMessage({payload}, '*');
    window.close();
}} else {{
    window.location = error ? '/?twitch=error&msg=' + encodeURIComponent({_json.dumps(error)}) : '/?twitch=connected';
}}
</script><p>{'Error: ' + error if error else 'Authorised — closing…'}</p></body></html>"""

        error = request.args.get("error")
        if error:
            desc = request.args.get("error_description", error)
            logger.error("Twitch OAuth error: %s", desc)
            return _popup_html("twitch_auth_error", desc)

        code = request.args.get("code")
        if not code:
            return _popup_html("twitch_auth_error", "No code returned by Twitch")

        cfg = store.read()
        twitch_cfg = cfg.get("twitch", {})

        redirect_uri = twitch_cfg.get("redirect_uri") or _twitch_redirect_uri()
        try:
            tokens = exchange_code(
                twitch_cfg["client_id"],
                twitch_cfg["client_secret"],
                code,
                redirect_uri,
            )
            broadcaster_id = get_broadcaster_id(
                twitch_cfg["client_id"],
                tokens["access_token"],
                twitch_cfg["channel_name"],
            )
        except Exception as e:
            logger.error("Twitch OAuth callback error: %s", e)
            return _popup_html("twitch_auth_error", str(e)[:200])

        with store.lock:
            cfg = store.read()  # again: settings may have been saved during the exchange
            cfg.setdefault("twitch", {})
            cfg["twitch"]["access_token"] = tokens["access_token"]
            cfg["twitch"]["refresh_token"] = tokens["refresh_token"]
            cfg["twitch"]["broadcaster_id"] = broadcaster_id
            store.write(cfg)

        _start_twitch_client(cfg["twitch"])
        return _popup_html("twitch_auth_success")

    @app.route("/twitch/status")
    def twitch_status():
        client = twitch_state["client"]
        cfg = store.read()
        twitch_cfg = cfg.get("twitch", {})
        return jsonify({
            "status": client.status if client else "disconnected",
            "channel_name": twitch_cfg.get("channel_name", ""),
            "rewards": twitch_cfg.get("rewards", []),
        })

    @app.route("/twitch/rewards")
    def twitch_rewards():
        client = twitch_state["client"]
        if not client:
            return jsonify({"status": "error", "message": "Not connected to Twitch"}), 400
        cfg = store.read()
        twitch_cfg = cfg.get("twitch", {})
        try:
            rewards = get_rewards(
                twitch_cfg["client_id"],
                twitch_cfg["access_token"],
                twitch_cfg["broadcaster_id"],
            )
        except Exception as e:
            logger.error("Failed to fetch rewards: %s", e)
            return jsonify({"status": "error", "message": "Failed to fetch rewards"}), 502
        return jsonify({"rewards": rewards})

    @app.route("/twitch/disconnect", methods=["POST"])
    def twitch_disconnect():
        if twitch_state["client"]:
            twitch_state["client"].stop()
            twitch_state["client"] = None
        with store.lock:
            cfg = store.read()
            for key in ("access_token", "refresh_token", "broadcaster_id"):
                cfg.get("twitch", {}).pop(key, None)
            store.write(cfg)
        logger.info("Twitch disconnected via dashboard")
        return jsonify({"status": "ok"})

    return app
