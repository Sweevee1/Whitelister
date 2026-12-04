import sqlite3


def init_db(db_path: str) -> sqlite3.Connection:
    conn = sqlite3.connect(db_path, check_same_thread=False)
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute("PRAGMA foreign_keys=ON")
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS whitelist_entries (
            username   TEXT PRIMARY KEY COLLATE NOCASE,
            added_at   INTEGER NOT NULL,
            expires_at INTEGER NOT NULL,
            role       TEXT
        )
        """
    )
    conn.execute(
        "CREATE INDEX IF NOT EXISTS idx_expires_at ON whitelist_entries (expires_at)"
    )
    _migrate(conn)
    conn.commit()
    return conn


def _migrate(conn: sqlite3.Connection) -> None:
    """Bring databases created by older versions up to the current schema."""
    columns = {row[1] for row in conn.execute("PRAGMA table_info(whitelist_entries)")}
    if "role" not in columns:
        # role: one of the gamemodes or "fairy"; NULL = no role (whitelist only).
        conn.execute("ALTER TABLE whitelist_entries ADD COLUMN role TEXT")


def upsert_entry(
    conn: sqlite3.Connection,
    username: str,
    added_at: int,
    expires_at: int,
    role: str = None,
) -> None:
    conn.execute(
        """
        INSERT INTO whitelist_entries (username, added_at, expires_at, role)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(username) DO UPDATE SET
            added_at   = excluded.added_at,
            expires_at = excluded.expires_at,
            role       = excluded.role
        """,
        (username, added_at, expires_at, role),
    )
    conn.commit()


def get_role(conn: sqlite3.Connection, username: str):
    """Role of an entry (None if it has no role or doesn't exist)."""
    row = conn.execute(
        "SELECT role FROM whitelist_entries WHERE username = ? COLLATE NOCASE", (username,)
    ).fetchone()
    return row[0] if row else None


def get_active_role(conn: sqlite3.Connection, username: str, now: int):
    """Role of an entry that hasn't expired yet (None otherwise)."""
    row = conn.execute(
        "SELECT role FROM whitelist_entries WHERE username = ? COLLATE NOCASE AND expires_at > ?",
        (username, now),
    ).fetchone()
    return row[0] if row else None


def get_expired_entries(conn: sqlite3.Connection, now: int) -> list:
    """[(username, role), ...] for entries whose time is up."""
    cursor = conn.execute(
        "SELECT username, role FROM whitelist_entries WHERE expires_at <= ?", (now,)
    )
    return [(row[0], row[1]) for row in cursor.fetchall()]


def delete_entry(conn: sqlite3.Connection, username: str) -> None:
    conn.execute(
        "DELETE FROM whitelist_entries WHERE username = ? COLLATE NOCASE", (username,)
    )
    conn.commit()


def get_all_entries(conn: sqlite3.Connection) -> list:
    """[(username, added_at, expires_at, role), ...]"""
    cursor = conn.execute(
        "SELECT username, added_at, expires_at, role FROM whitelist_entries"
    )
    return cursor.fetchall()
