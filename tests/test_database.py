import sqlite3

from whitelister.database import (
    delete_entry,
    get_active_role,
    get_all_entries,
    get_expired_entries,
    get_role,
    init_db,
    upsert_entry,
)


def _old_schema_db(path):
    conn = sqlite3.connect(path)
    conn.execute(
        """CREATE TABLE whitelist_entries (
            username   TEXT PRIMARY KEY COLLATE NOCASE,
            added_at   INTEGER NOT NULL,
            expires_at INTEGER NOT NULL)"""
    )
    conn.execute("INSERT INTO whitelist_entries VALUES ('OldGuest', 100, 9999999999)")
    conn.commit()
    conn.close()


def test_migration_adds_role_column_and_keeps_rows(tmp_path):
    path = str(tmp_path / "old.db")
    _old_schema_db(path)
    conn = init_db(path)
    cols = {row[1] for row in conn.execute("PRAGMA table_info(whitelist_entries)")}
    assert "role" in cols
    assert get_all_entries(conn) == [("OldGuest", 100, 9999999999, None)]
    # Running the migration again is a no-op.
    conn.close()
    conn = init_db(path)
    assert get_all_entries(conn) == [("OldGuest", 100, 9999999999, None)]
    conn.close()


def test_role_persists_across_reopen(tmp_path):
    path = str(tmp_path / "w.db")
    conn = init_db(path)
    upsert_entry(conn, "Fae", 1, 9999999999, "fairy")
    upsert_entry(conn, "Steve", 1, 9999999999, "survival")
    upsert_entry(conn, "Plain", 1, 9999999999)
    conn.close()
    conn = init_db(path)  # simulates a Whitelister restart
    assert get_role(conn, "fae") == "fairy"  # case-insensitive
    assert get_role(conn, "Steve") == "survival"
    assert get_role(conn, "Plain") is None
    assert get_role(conn, "Nobody") is None
    conn.close()


def test_upsert_replaces_role(db):
    conn, _ = db
    upsert_entry(conn, "Fae", 1, 50, "fairy")
    upsert_entry(conn, "Fae", 2, 60, "survival")
    assert get_all_entries(conn) == [("Fae", 2, 60, "survival")]


def test_expired_entries_include_role(db):
    conn, _ = db
    upsert_entry(conn, "Old", 1, 100, "fairy")
    upsert_entry(conn, "New", 1, 1000, None)
    assert get_expired_entries(conn, 500) == [("Old", "fairy")]


def test_active_role_ignores_expired(db):
    conn, _ = db
    upsert_entry(conn, "Fae", 1, 100, "fairy")
    assert get_active_role(conn, "Fae", 50) == "fairy"
    assert get_active_role(conn, "Fae", 100) is None
    delete_entry(conn, "FAE")
    assert get_role(conn, "Fae") is None
