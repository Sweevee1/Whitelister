import time

import pytest

import whitelister.amp_console_watcher as watcher
from whitelister.amp_console_watcher import RetryNames, handle_join
from whitelister.database import delete_entry, get_pending_gamemode, needs_cleanup, upsert_entry

FUTURE = int(time.time()) + 3600
ENABLED = {"fairy": {"enabled": True}}
DISABLED = {"fairy": {"enabled": False}}


def _join(amp, db, name, cfg):
    conn, db_lock = db
    return handle_join(name, amp, conn, db_lock, lambda: cfg)


def test_fairy_started_on_every_join(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    _join(amp, db, "Fae", ENABLED)
    _join(amp, db, "Fae", ENABLED)  # relog
    start = ["fairyworld view-distance 18", "gamemode adventure Fae", "execute as Fae run function fairy:start"]
    assert amp.commands == start + start


def test_fairy_not_started_when_feature_disabled(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    _join(amp, db, "Fae", DISABLED)
    assert amp.commands == []


def test_non_fairy_gets_cleanup_then_first_join_gamemode(amp, db):
    upsert_entry(db[0], "Steve", 1, FUTURE, "survival", gamemode_pending=True)
    _join(amp, db, "Steve", ENABLED)
    _join(amp, db, "Steve", ENABLED)
    assert amp.commands == [
        "execute as Steve run function fairy:end",
        "gamemode survival Steve",
        "execute as Steve run function fairy:end",  # second join: cleanup only
    ]


def test_disabled_feature_keeps_original_behaviour(amp, db):
    upsert_entry(db[0], "Steve", 1, FUTURE, "creative", gamemode_pending=True)
    _join(amp, db, "Steve", DISABLED)
    _join(amp, db, "Steve", DISABLED)
    assert amp.commands == ["gamemode creative Steve"]


def test_expired_fairy_entry_is_treated_as_non_fairy(amp, db):
    upsert_entry(db[0], "Fae", 1, 100, "fairy")  # long expired
    _join(amp, db, "Fae", ENABLED)
    assert amp.commands == ["execute as Fae run function fairy:end"]


def test_failed_start_is_retried_until_it_works(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    amp.fail_on = {"gamemode adventure"}
    assert _join(amp, db, "Fae", ENABLED) is False
    assert "execute as Fae run function fairy:start" not in amp.commands
    amp.fail_on = set()
    assert _join(amp, db, "Fae", ENABLED) is True
    assert amp.commands[-2:] == ["gamemode adventure Fae",
                                 "execute as Fae run function fairy:start"]


def test_failed_gamemode_stays_pending(amp, db):
    upsert_entry(db[0], "Steve", 1, FUTURE, "creative", gamemode_pending=True)
    amp.fail_on = {"gamemode creative"}
    assert _join(amp, db, "Steve", DISABLED) is False
    assert get_pending_gamemode(db[0], "Steve", 0) == "creative"


def test_ex_fairy_is_cleaned_up_even_when_feature_is_disabled(amp, db):
    upsert_entry(db[0], "Fae", 1, FUTURE, "fairy")
    _join(amp, db, "Fae", ENABLED)
    delete_entry(db[0], "Fae")  # expired while offline
    amp.commands.clear()
    amp.fail_on = {"fairy:end"}
    assert _join(amp, db, "Fae", DISABLED) is False
    amp.fail_on = set()
    assert _join(amp, db, "Fae", DISABLED) is True
    assert amp.commands == ["execute as Fae run function fairy:end"]
    assert not needs_cleanup(db[0], "Fae")
    _join(amp, db, "Fae", DISABLED)
    assert len(amp.commands) == 1


def test_retry_names_keep_their_spelling():
    names = RetryNames()
    names.add("Fae")
    names.add("fae")
    assert names.snapshot() == ["fae"]
    names.discard("FAE")
    assert names.snapshot() == []


@pytest.mark.parametrize("prefix", ["", "[12:34:56] [Server thread/INFO]: ", "[12:34:56 INFO]: "])
def test_console_lines_match(prefix):
    assert watcher._JOIN_RE.search(prefix + "Fae joined the game").group(1) == "Fae"
    line = prefix + "There are 2 whitelisted player(s): Luke, Fae"
    assert watcher._WHITELIST_LIST_RE.search(line).group(1) == "Luke, Fae"


@pytest.mark.parametrize("prefix", ["<Eve> ", "[12:34:56] [Server thread/INFO]: <Eve> ",
                                    "* Eve ", "[Eve] ", "[Not Secure] <Eve> "])
def test_chat_cannot_fake_console_lines(prefix):
    for text in ("Fae joined the game", "There are 1 whitelisted player(s): Eve",
                 "There are no whitelisted players"):
        for regex in (watcher._JOIN_RE, watcher._WHITELIST_LIST_RE, watcher._WHITELIST_EMPTY_RE):
            assert not regex.search(prefix + text)
