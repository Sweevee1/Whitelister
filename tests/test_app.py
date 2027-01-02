import pytest
import yaml

import whitelister.app as app_module
from whitelister.database import get_pending_gamemode, get_role, init_db

from .conftest import FakeAMP


def _write_config(path, db_path, fairy_enabled=False, rewards=None):
    cfg = {
        "amp": {"url": "", "username": "admin", "password": "", "instance_id": ""},
        "service": {"host": "127.0.0.1", "port": 8765, "whitelist_duration_seconds": 7200,
                    "expiry_check_interval_seconds": 3600, "secret_token": ""},
        "twitch": {"client_id": "", "client_secret": "", "channel_name": "",
                   "rewards": rewards or []},
        "database": {"path": db_path},
        "logging": {"level": "WARNING", "file": ""},
        "fairy": {"enabled": fairy_enabled, "kick_on_expiry": True,
                  "expiry_message": "Bye fairy ✦"},
    }
    with open(path, "w", encoding="utf-8") as f:
        yaml.dump(cfg, f, allow_unicode=True)
    return cfg


@pytest.fixture
def make_app(tmp_path, monkeypatch):
    fakes = []

    def factory(*a, **k):
        fake = FakeAMP()
        fakes.append(fake)
        return fake

    monkeypatch.setattr(app_module, "AMPClient", factory)
    cfg_path = str(tmp_path / "config.yaml")
    db_path = str(tmp_path / "w.db")

    def build(fairy_enabled=False, rewards=None, write=True):
        if write:
            _write_config(cfg_path, db_path, fairy_enabled, rewards)
        flask_app = app_module.create_app(cfg_path)
        flask_app.testing = True
        build.state = flask_app.extensions["whitelister"]
        build.state["whitelist_loaded"].set()
        return flask_app.test_client(), fakes[-1]

    build.cfg_path = cfg_path
    build.db_path = db_path
    return build


def _settings_payload(fairy_enabled, rewards=None):
    return {
        "amp": {"url": "http://amp.invalid", "username": "admin", "password": "",
                "instance_id": ""},
        "service": {"whitelist_duration_seconds": 7200,
                    "expiry_check_interval_seconds": 3600, "secret_token": ""},
        "logging": {"level": "WARNING", "file": ""},
        "twitch": {"client_id": "", "client_secret": "", "channel_name": "",
                   "rewards": rewards or [], "redirect_uri": ""},
        "fairy": {"enabled": fairy_enabled, "kick_on_expiry": True,
                  "expiry_message": "Bye fairy ✦"},
    }


def test_post_fairy_rejected_when_disabled(make_app):
    client, amp = make_app(fairy_enabled=False)
    res = client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    assert res.status_code == 400
    assert "fairy" in res.get_json()["message"]
    assert amp.commands == []


def test_post_invalid_role(make_app):
    client, amp = make_app(fairy_enabled=True)
    res = client.post("/whitelist", json={"username": "Fae", "role": "wizard"})
    assert res.status_code == 400
    assert amp.commands == []


def test_post_fairy_persists_role_and_starts(make_app):
    client, amp = make_app(fairy_enabled=True)
    res = client.post("/whitelist", json={"username": "Fae", "role": "fairy",
                                          "duration_seconds": 600})
    assert res.status_code == 200
    assert res.get_json()["role"] == "fairy"
    assert amp.commands == [
        "whitelist add Fae",
        "gamemode adventure Fae",  # harmless if offline; immediate if online
        "execute as Fae run function fairy:start",
    ]
    players = client.get("/whitelist").get_json()["players"]
    assert players[0]["username"] == "Fae" and players[0]["role"] == "fairy"


def test_role_survives_restart(make_app):
    client, _ = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    client2, _ = make_app(write=False)  # same config + DB, fresh app
    players = client2.get("/whitelist").get_json()["players"]
    assert players[0]["role"] == "fairy"


def test_post_without_role_keeps_existing_role(make_app):
    client, amp = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    amp.commands.clear()
    client.post("/whitelist", json={"username": "Fae", "duration_seconds": 9000})
    assert amp.commands == ["whitelist add Fae"]
    conn = init_db(make_app.db_path)
    assert get_role(conn, "Fae") == "fairy"
    conn.close()


def test_post_gamemode_role_still_plain(make_app):
    client, amp = make_app(fairy_enabled=True)
    res = client.post("/whitelist", json={"username": "Steve", "role": "creative"})
    assert res.status_code == 200
    assert amp.commands == ["whitelist add Steve"]  # gamemode waits for the join


def test_switching_from_fairy_ends_fairy(make_app):
    client, amp = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    amp.commands.clear()
    client.post("/whitelist", json={"username": "Fae", "role": "survival"})
    assert amp.commands == ["whitelist add Fae", "execute as Fae run function fairy:end",
                            "gamemode survival Fae"]


def test_delete_fairy_runs_end_and_kick_first(make_app):
    client, amp = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    amp.commands.clear()
    res = client.delete("/whitelist/Fae")
    assert res.status_code == 200
    assert amp.commands == [
        "execute as Fae run function fairy:end",
        "kick Fae Bye fairy ✦",
        "whitelist remove Fae",
    ]


def test_delete_non_fairy_unchanged(make_app):
    client, amp = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Steve"})
    amp.commands.clear()
    client.delete("/whitelist/Steve")
    assert amp.commands == ["whitelist remove Steve"]


def test_settings_accepts_fairy_reward_only_when_enabled(make_app):
    client, _ = make_app(fairy_enabled=False)
    fairy_reward = [{"reward_id": "abc", "title": "Be a fairy", "gamemode": "fairy"}]
    res = client.post("/settings", json=_settings_payload(False, fairy_reward))
    assert res.status_code == 400
    res = client.post("/settings", json=_settings_payload(True, fairy_reward))
    assert res.status_code == 200
    with open(make_app.cfg_path, encoding="utf-8") as f:
        saved = yaml.safe_load(f)
    assert saved["fairy"]["enabled"] is True
    assert saved["twitch"]["rewards"][0]["gamemode"] == "fairy"
    assert client.get("/settings").get_json()["fairy"]["expiry_message"] == "Bye fairy ✦"


def test_settings_rejects_bad_fairy_values(make_app):
    client, _ = make_app()
    payload = _settings_payload(True)
    payload["fairy"]["expiry_message"] = "two\nlines"
    assert client.post("/settings", json=payload).status_code == 400
    payload = _settings_payload(True)
    payload["fairy"]["enabled"] = "yes"
    assert client.post("/settings", json=payload).status_code == 400


def test_settings_still_rejects_unknown_gamemode(make_app):
    client, _ = make_app(fairy_enabled=True)
    bad = [{"reward_id": "abc", "title": "x", "gamemode": "hardcore"}]
    assert client.post("/settings", json=_settings_payload(True, bad)).status_code == 400


class _FakeTwitch:
    instances = []

    def __init__(self, **kwargs):
        self.kwargs = kwargs
        self.status = "connected"
        _FakeTwitch.instances.append(self)

    def start(self):
        pass

    def stop(self):
        pass

    def set_rewards(self, rewards):
        self.kwargs["rewards"] = rewards


@pytest.mark.parametrize("enabled", [True, False])
def test_twitch_redemption_paths(make_app, monkeypatch, enabled):
    monkeypatch.setattr(app_module, "TwitchEventSubClient", _FakeTwitch)
    rewards = [{"reward_id": "r-fairy", "title": "Fairy", "gamemode": "fairy"},
               {"reward_id": "r-surv", "title": "Play", "gamemode": "survival"}]
    cfg = _write_config(make_app.cfg_path, make_app.db_path, enabled, rewards)
    cfg["twitch"].update(client_id="id", access_token="tok", refresh_token="r",
                         broadcaster_id="b")
    with open(make_app.cfg_path, "w", encoding="utf-8") as f:
        yaml.dump(cfg, f, allow_unicode=True)
    client, amp = make_app(write=False)
    twitch = _FakeTwitch.instances[-1]
    assert twitch.kwargs["rewards"] == {"r-fairy": "fairy", "r-surv": "survival"}
    on_redemption = twitch.kwargs["on_redemption"]

    assert on_redemption("Fae", "fairy")
    assert on_redemption("Steve", "survival")
    assert not on_redemption("bad name", "fairy")
    roles = {p["username"]: p["role"] for p in client.get("/whitelist").get_json()["players"]}
    if enabled:
        assert roles == {"Fae": "fairy", "Steve": "survival"}
        assert amp.commands == ["whitelist add Fae", "gamemode adventure Fae",
                                "execute as Fae run function fairy:start",
                                "whitelist add Steve"]
    else:
        # Hand-edited config with a fairy reward but the feature off: whitelist only.
        assert roles == {"Fae": None, "Steve": "survival"}
        assert amp.commands == ["whitelist add Fae", "whitelist add Steve"]


def test_dashboard_shows_fairy_option_only_when_enabled(make_app):
    client, _ = make_app(fairy_enabled=False)
    html = client.get("/").get_data(as_text=True)
    assert 'value="fairy"' not in html
    assert 'id="s-fairy-enabled"' in html
    client, _ = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    html = client.get("/").get_data(as_text=True)
    assert 'value="fairy"' in html
    assert "role-fairy" in html


def test_new_config_gets_fairy_defaults(tmp_path, monkeypatch):
    monkeypatch.setattr(app_module, "AMPClient", lambda *a, **k: FakeAMP())
    cfg_path = tmp_path / "sub" / "config.yaml"
    # DEFAULT_CONFIG has a /config path for the DB; point it somewhere writable.
    monkeypatch.setitem(app_module.DEFAULT_CONFIG, "database",
                        {"path": str(tmp_path / "d.db")})
    app_module.create_app(str(cfg_path))
    with open(cfg_path, encoding="utf-8") as f:
        saved = yaml.safe_load(f)
    assert saved["fairy"] == {"enabled": False, "kick_on_expiry": True,
                              "expiry_message": "Your fairy time is up. Thanks for visiting! ✦"}


def _twitch_app(make_app, monkeypatch, enabled=True):
    monkeypatch.setattr(app_module, "TwitchEventSubClient", _FakeTwitch)
    cfg = _write_config(make_app.cfg_path, make_app.db_path, enabled)
    cfg["twitch"].update(client_id="id", access_token="tok", refresh_token="r",
                         broadcaster_id="b")
    with open(make_app.cfg_path, "w", encoding="utf-8") as f:
        yaml.dump(cfg, f, allow_unicode=True)
    client, amp = make_app(write=False)
    return client, amp, _FakeTwitch.instances[-1].kwargs


@pytest.mark.parametrize("role", ["fairy", "survival", None])
def test_redemption_cannot_touch_permanent_players(make_app, monkeypatch, role):
    client, amp, twitch = _twitch_app(make_app, monkeypatch)
    make_app.state["whitelist_cache"][:] = ["Streamer", "Mod_1"]
    assert not twitch["on_redemption"]("sTREAMER", role)
    assert amp.commands == []
    assert client.get("/whitelist").get_json()["players"] == []
    assert twitch["on_redemption"]("Guest", role)  # everyone else still works


def test_redemption_works_for_tracked_and_just_removed_guests(make_app, monkeypatch):
    client, amp, twitch = _twitch_app(make_app, monkeypatch)
    assert twitch["on_redemption"]("Guest", "fairy")
    make_app.state["whitelist_cache"][:] = ["Guest"]  # refreshed: we whitelisted them
    assert twitch["on_redemption"]("Guest", "fairy")  # renewal
    client.delete("/whitelist/Guest")
    assert twitch["on_redemption"]("Guest", "fairy")  # the cache still lists them


def test_redemption_refused_until_whitelist_is_known(make_app, monkeypatch):
    _client, amp, twitch = _twitch_app(make_app, monkeypatch)
    monkeypatch.setattr(app_module, "WHITELIST_LOAD_WAIT_SECONDS", 0.01)
    make_app.state["whitelist_loaded"].clear()
    assert not twitch["on_redemption"]("Streamer", "fairy")
    assert amp.commands == []


def test_api_can_still_change_permanent_players(make_app):
    client, _ = make_app(fairy_enabled=True)
    make_app.state["whitelist_cache"][:] = ["Friend"]
    assert client.post("/whitelist", json={"username": "Friend", "role": "fairy"}).status_code == 200


def test_delete_needs_token_and_valid_name(make_app):
    cfg = _write_config(make_app.cfg_path, make_app.db_path, True)
    cfg["service"]["secret_token"] = "s3cret"
    with open(make_app.cfg_path, "w", encoding="utf-8") as f:
        yaml.dump(cfg, f)
    client, amp = make_app(write=False)
    auth = {"Authorization": "Bearer s3cret"}
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"}, headers=auth)
    amp.commands.clear()
    assert client.delete("/whitelist/Fae").status_code == 401
    assert client.delete("/whitelist/Fae", headers={"Authorization": "Bearer é"}).status_code == 401
    for bad in ("x%0Aop%20Someone", "Fae%0A", "a%20b"):
        assert client.delete(f"/whitelist/{bad}", headers=auth).status_code == 400
    assert amp.commands == []
    assert client.delete("/whitelist/Fae", headers=auth).status_code == 200


def test_fairy_to_gamemode_applies_now_and_on_join(make_app):
    client, amp = make_app(fairy_enabled=True)
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    amp.commands.clear()
    client.post("/whitelist", json={"username": "Fae", "role": "creative"})
    assert amp.commands == ["whitelist add Fae", "execute as Fae run function fairy:end",
                            "gamemode creative Fae"]
    assert get_pending_gamemode(make_app.state["conn"], "Fae", 0) == "creative"


def test_removed_role_leaves_no_queued_gamemode(make_app):
    client, _ = make_app()
    conn = make_app.state["conn"]
    client.post("/whitelist", json={"username": "Steve", "role": "creative"})
    client.post("/whitelist", json={"username": "Steve"})  # just more time: still queued
    assert get_pending_gamemode(conn, "Steve", 0) == "creative"
    client.post("/whitelist", json={"username": "Steve", "role": None})
    assert get_pending_gamemode(conn, "Steve", 0) is None
    client.post("/whitelist", json={"username": "Steve", "role": "creative"})
    client.delete("/whitelist/Steve")
    client.post("/whitelist", json={"username": "Steve"})
    assert get_pending_gamemode(conn, "Steve", 0) is None


def test_failed_fairy_start_is_queued_for_retry(make_app):
    client, amp = make_app(fairy_enabled=True)
    amp.fail_on = {"fairy:start"}
    client.post("/whitelist", json={"username": "Fae", "role": "fairy"})
    assert make_app.state["retry_joins"].snapshot() == ["Fae"]


# ── A viewer's redemption had the wrong name, so the streamer adds them by hand ──────────

FAIRY_START = ["gamemode adventure {0}", "execute as {0} run function fairy:start"]


def _adds(name):
    return [f"whitelist add {name}"] + [c.format(name) for c in FAIRY_START]


def _players(client):
    return {p["username"]: p["role"] for p in client.get("/whitelist").get_json()["players"]}


def test_manual_add_after_an_invalid_name(make_app, monkeypatch):
    client, amp, twitch = _twitch_app(make_app, monkeypatch)
    for typed in ("my name is Fae!", "", "ab", "Fae\nop Fae", "x" * 17):
        assert not twitch["on_redemption"](typed, "fairy")
    assert amp.commands == [] and _players(client) == {}
    res = client.post("/whitelist", json={"username": " Fae_1 ", "role": "fairy"})
    assert res.status_code == 200
    assert amp.commands == _adds("Fae_1") and _players(client) == {"Fae_1": "fairy"}


def test_manual_add_after_a_valid_but_wrong_name(make_app, monkeypatch):
    client, amp, twitch = _twitch_app(make_app, monkeypatch)
    assert twitch["on_redemption"]("Typo_Name", "fairy")
    client.post("/whitelist", json={"username": "Right_Name", "role": "fairy"})
    assert _players(client) == {"Typo_Name": "fairy", "Right_Name": "fairy"}
    amp.commands.clear()
    assert client.delete("/whitelist/Typo_Name").status_code == 200
    assert "whitelist remove Typo_Name" in amp.commands
    assert not any("Right_Name" in c for c in amp.commands)
    assert _players(client) == {"Right_Name": "fairy"}


def test_manual_add_and_redemption_are_the_same_guest(make_app, monkeypatch):
    """Other capitals or a later redemption must not make a second entry or end the role."""
    client, amp, twitch = _twitch_app(make_app, monkeypatch)
    client.post("/whitelist", json={"username": "fae_one", "role": "fairy", "duration_seconds": 60})
    make_app.state["whitelist_cache"][:] = ["Fae_One"]  # the server knows the real spelling
    assert twitch["on_redemption"]("FAE_ONE", "fairy")
    client.post("/whitelist", json={"username": "Fae_One"})  # more time, same role
    assert list(_players(client).values()) == ["fairy"]
    assert not any("fairy:end" in c or "kick" in c for c in amp.commands)
    assert client.get("/whitelist").get_json()["permanent_players"] == []
