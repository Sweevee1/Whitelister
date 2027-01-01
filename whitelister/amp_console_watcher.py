import logging
import re
import threading
import time

from .amp_client import FAIRY_ROLE, GAMEMODES, AMPAuthError, AMPClient, AMPCommandError
from .database import (
    clear_pending_gamemode,
    get_active_role,
    get_pending_gamemode,
    needs_cleanup,
    set_needs_cleanup,
)
from .fairy import cleanup_non_fairy, fairy_config, start_fairy

logger = logging.getLogger(__name__)

POLL_INTERVAL_SECONDS = 5
WHITELIST_REFRESH_INTERVAL_SECONDS = 60

# Vanilla/Spigot/Paper log a line like "[12:34:56] [Server thread/INFO]: Notch joined the game"
# regardless of AMP version. Confirmed live against a real AMP instance that ConsoleEntries'
# `Contents` field is already the clean message text with no timestamp/thread prefix baked in,
# but allow the log prefix anyway in case other AMP versions differ. Nothing else may come
# first: chat is logged as "<Name> text", so players can't fake these lines.
_PREFIX = r"^(?:(?:\[[^\]]*\]\s*)+:\s*)?"
# Minecraft 26.3 logs joins as "System chat: Notch joined the game".
_JOIN_RE = re.compile(_PREFIX + r"(?:System chat: )?([a-zA-Z0-9_]{3,16}) joined the game")

# Confirmed live: "whitelist list" responds with e.g.
# "There are 5 whitelisted player(s): Name1, Name2, Name3". The zero-player phrasing
# ("There are no whitelisted players") wasn't observed live — handled defensively below.
_WHITELIST_LIST_RE = re.compile(_PREFIX + r"There are \d+ whitelisted player\(s\): (.+)")
_WHITELIST_EMPTY_RE = re.compile(_PREFIX + r"There are no whitelisted players", re.IGNORECASE)


class RetryNames:
    """Players whose join commands failed; the watcher tries them again every poll."""

    def __init__(self):
        self._names = {}  # lower-case name -> name
        self._lock = threading.Lock()

    def add(self, name: str) -> None:
        with self._lock:
            self._names[name.lower()] = name

    def discard(self, name: str) -> None:
        with self._lock:
            self._names.pop(name.lower(), None)

    def snapshot(self) -> list:
        with self._lock:
            return list(self._names.values())


def start_console_watcher(
    amp_client: AMPClient,
    retry_joins: "RetryNames",
    whitelist_cache: list,
    whitelist_cache_lock: threading.Lock,
    whitelist_loaded: threading.Event,
    conn,
    db_lock: threading.Lock,
    get_config,
    ops_lock,
) -> threading.Thread:
    thread = threading.Thread(
        target=_watch_loop,
        args=(amp_client, retry_joins, whitelist_cache, whitelist_cache_lock,
              whitelist_loaded, conn, db_lock, get_config, ops_lock),
        daemon=True,
        name="whitelister-amp-console-watcher",
    )
    thread.start()
    logger.info("AMP console watcher thread started (interval=%ds)", POLL_INTERVAL_SECONDS)
    return thread


def _watch_loop(
    amp_client: AMPClient,
    retry_joins: "RetryNames",
    whitelist_cache: list,
    whitelist_cache_lock: threading.Lock,
    whitelist_loaded: threading.Event,
    conn,
    db_lock: threading.Lock,
    get_config,
    ops_lock,
) -> None:
    # All AMP console polling for the whole app happens in this single thread — Core/GetUpdates
    # is a since-last-poll cursor tied to the AMP session, not per-caller, so a second concurrent
    # poller (e.g. a Flask request handler) would race this thread for the same console entries.
    last_whitelist_refresh = 0.0
    while True:
        time.sleep(POLL_INTERVAL_SECONDS)
        try:
            due_for_refresh = (
                time.monotonic() - last_whitelist_refresh >= WHITELIST_REFRESH_INTERVAL_SECONDS
            )
            if due_for_refresh:
                try:
                    amp_client.send_console_command("whitelist list")
                    time.sleep(1.5)
                except (AMPAuthError, AMPCommandError) as e:
                    logger.warning("Console watcher: failed to request whitelist list: %s", e)
                last_whitelist_refresh = time.monotonic()

            try:
                entries = amp_client.get_console_updates()
            except (AMPAuthError, AMPCommandError) as e:
                logger.warning("Console watcher: failed to read console updates: %s", e)
                entries = []

            for entry in entries:
                text = entry.get("Contents") or entry.get("Message") or str(entry)

                match = _JOIN_RE.search(text)
                if match:
                    retry_joins.add(match.group(1))  # handled below, until it works
                    continue

                list_match = _WHITELIST_LIST_RE.search(text)
                if list_match:
                    names = [n.strip() for n in list_match.group(1).split(",") if n.strip()]
                    with whitelist_cache_lock:
                        whitelist_cache[:] = names
                    whitelist_loaded.set()
                    logger.debug("Whitelist cache refreshed: %s", names)
                elif _WHITELIST_EMPTY_RE.search(text):
                    with whitelist_cache_lock:
                        whitelist_cache[:] = []
                    whitelist_loaded.set()
                    logger.debug("Whitelist cache refreshed: empty")

            for name in retry_joins.snapshot():
                with ops_lock:
                    if handle_join(name, amp_client, conn, db_lock, get_config):
                        retry_joins.discard(name)
        except Exception as e:
            logger.error("Console watcher loop error: %s", e)


def handle_join(name: str, amp_client: AMPClient, conn, db_lock: threading.Lock,
                get_config) -> bool:
    """React to "<name> joined the game". Returns False if it should be tried again.

    Fairies (role persisted in the DB) are (re)started on *every* join while their
    entry is active. Everyone else gets a pending reward gamemode on their first join
    after redeeming. Non-fairies also get a harmless fairy:end first when the feature is
    enabled, or whenever they were a fairy before and may not have been cleaned up.
    All of these commands are harmless if the player has left again.
    """
    now = int(time.time())
    try:
        fcfg = fairy_config(get_config())
        with db_lock:
            role = get_active_role(conn, name, now)
            gamemode = get_pending_gamemode(conn, name, now)
            was_fairy = needs_cleanup(conn, name)

        if role == FAIRY_ROLE and fcfg["enabled"]:
            with db_lock:
                set_needs_cleanup(conn, name, True)
            start_fairy(amp_client, name)
            return True
        if role == FAIRY_ROLE:
            logger.warning(
                "%s has the fairy role but the fairy feature is disabled; not starting it",
                name,
            )

        if fcfg["enabled"] or was_fairy:
            cleanup_non_fairy(amp_client, name)
            if was_fairy:
                with db_lock:
                    set_needs_cleanup(conn, name, False)

        if gamemode in GAMEMODES:
            amp_client.set_gamemode(name, gamemode)
            with db_lock:
                clear_pending_gamemode(conn, name)
            logger.info("Applied gamemode %s to %s on join", gamemode, name)
        return True
    except (AMPAuthError, AMPCommandError) as e:
        logger.warning("Join commands for %s failed, will try again: %s", name, e)
        return False
