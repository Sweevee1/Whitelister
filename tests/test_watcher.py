import threading
import time

from whitelister.amp_console_watcher import handle_join
from whitelister.database import upsert_entry

FUTURE = int(time.time()) + 3600
ENABLED = {"fairy": {"enabled": True}}
DISABLED = {"fairy": {"enabled": False}}


def _join(amp, db, name, cfg, pending=None):
    conn, db_lock = db
    pending = {} if pending is None else pending
    handle_join(name, amp, pending, threading.Lock(), conn, db_lock, lambda: cfg)
    return pending


def test_fairy_started_on_every_join(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    _join(amp, db, "Fae", ENABLED)
    _join(amp, db, "Fae", ENABLED)  # relog
    start = ["gamemode adventure Fae", "execute as Fae run function fairy:start"]
    assert amp.commands == start + start


def test_fairy_not_started_when_feature_disabled(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    _join(amp, db, "Fae", DISABLED)
    assert amp.commands == []


def test_non_fairy_gets_cleanup_then_first_join_gamemode(amp, db):
    upsert_entry(db[0], "Steve", 1, FUTURE, "survival")
    pending = {"steve": ("survival", 1)}
    _join(amp, db, "Steve", ENABLED, pending)
    _join(amp, db, "Steve", ENABLED, pending)
    assert amp.commands == [
        "execute as Steve run function fairy:end",
        "gamemode survival Steve",
        "execute as Steve run function fairy:end",  # second join: cleanup only
    ]


def test_disabled_feature_keeps_original_behaviour(amp, db):
    pending = {"steve": ("creative", 1)}
    _join(amp, db, "Steve", DISABLED, pending)
    _join(amp, db, "Steve", DISABLED, pending)
    assert amp.commands == ["gamemode creative Steve"]


def test_expired_fairy_entry_is_treated_as_non_fairy(amp, db):
    upsert_entry(db[0], "Fae", 1, 100, "fairy")  # long expired
    _join(amp, db, "Fae", ENABLED)
    assert amp.commands == ["execute as Fae run function fairy:end"]


def test_fairy_join_drops_stale_pending_gamemode(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    pending = _join(amp, db, "Fae", ENABLED, {"fae": ("survival", 1)})
    assert pending == {}
    assert "gamemode survival Fae" not in amp.commands


def test_start_failure_is_contained(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    amp.fail_on = {"gamemode adventure"}
    _join(amp, db, "Fae", ENABLED)  # must not raise
    assert amp.commands == []
