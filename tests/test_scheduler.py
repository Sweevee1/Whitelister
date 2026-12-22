from whitelister.database import get_all_entries, upsert_entry
from whitelister.scheduler import process_expired


def _cfg(kick=True, msg="Time's up ✦", enabled=True):
    return lambda: {"fairy": {"enabled": enabled, "kick_on_expiry": kick, "expiry_message": msg}}


def test_fairy_expiry_sequence_with_kick(amp, db):
    conn, lock = db
    upsert_entry(conn, "Fae", 1, 100, "fairy")
    process_expired(conn, amp, lock, 200, _cfg())
    assert amp.commands == [
        "execute as Fae run function fairy:end",
        "kick Fae Time's up ✦",
        "whitelist remove Fae",
    ]
    assert get_all_entries(conn) == []


def test_fairy_expiry_without_kick(amp, db):
    conn, lock = db
    upsert_entry(conn, "Fae", 1, 100, "fairy")
    process_expired(conn, amp, lock, 200, _cfg(kick=False))
    assert amp.commands == ["execute as Fae run function fairy:end", "whitelist remove Fae"]


def test_non_fairy_expiry_unchanged(amp, db):
    conn, lock = db
    upsert_entry(conn, "Steve", 1, 100, "survival")
    upsert_entry(conn, "Plain", 1, 100)
    upsert_entry(conn, "Later", 1, 999, "fairy")
    process_expired(conn, amp, lock, 200, _cfg())
    assert sorted(amp.commands) == ["whitelist remove Plain", "whitelist remove Steve"]
    assert [row[0] for row in get_all_entries(conn)] == ["Later"]


def test_fairy_commands_failing_do_not_block_expiry(amp, db):
    conn, lock = db
    upsert_entry(conn, "Fae", 1, 100, "fairy")
    amp.fail_on = {"fairy:end", "kick"}
    process_expired(conn, amp, lock, 200, _cfg())
    assert amp.commands == ["whitelist remove Fae"]
    assert get_all_entries(conn) == []


def test_failed_whitelist_remove_keeps_row_for_retry(amp, db):
    conn, lock = db
    upsert_entry(conn, "Fae", 1, 100, "fairy")
    amp.fail_on = {"whitelist remove"}
    process_expired(conn, amp, lock, 200, _cfg())
    assert get_all_entries(conn) == [("Fae", 1, 100, "fairy")]


def test_renewal_during_the_run_is_kept(amp, db):
    conn, lock = db
    upsert_entry(conn, "First", 1, 100, "fairy")
    upsert_entry(conn, "Second", 1, 100, "fairy")
    send = amp.send_console_command
    renewed = []

    def send_and_renew(command):
        # While the first of the two is being handled, the other one redeems again.
        if not renewed:
            other = "Second" if "First" in command else "First"
            renewed.append(other)
            upsert_entry(conn, other, 200, 9999, "fairy")
        send(command)

    amp.send_console_command = send_and_renew
    removed = []
    process_expired(conn, amp, lock, 200, _cfg(), on_removed=removed.append)
    assert [row[0] for row in get_all_entries(conn)] == renewed
    assert not any(renewed[0] in c for c in amp.commands)
    assert len(removed) == 1
