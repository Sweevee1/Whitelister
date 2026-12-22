import logging
import threading
import time

from .amp_client import AMPClient, AMPCommandError
from .database import delete_entry, get_all_entries, get_expired_entries
from .fairy import end_for_removal

logger = logging.getLogger(__name__)


def start_expiry_thread(
    conn,
    amp_client: AMPClient,
    db_lock: threading.Lock,
    interval_seconds: int,
    get_config=None,
    ops_lock=None,
    on_removed=None,
) -> threading.Thread:
    thread = threading.Thread(
        target=_expiry_loop,
        args=(conn, amp_client, db_lock, interval_seconds, get_config, ops_lock, on_removed),
        daemon=True,
        name="whitelister-expiry",
    )
    thread.start()
    logger.info("Expiry thread started (interval=%ds)", interval_seconds)
    return thread


def _expiry_loop(
    conn,
    amp_client: AMPClient,
    db_lock: threading.Lock,
    interval_seconds: int,
    get_config=None,
    ops_lock=None,
    on_removed=None,
) -> None:
    while True:
        time.sleep(interval_seconds)
        try:
            process_expired(conn, amp_client, db_lock, int(time.time()), get_config,
                            ops_lock, on_removed)
        except Exception as e:
            logger.error("Expiry loop error: %s", e)


def process_expired(conn, amp_client: AMPClient, db_lock: threading.Lock, now: int,
                    get_config=None, ops_lock=None, on_removed=None) -> None:
    """Remove everyone whose time is up.

    ops_lock is held per player and shared with redemptions and the API, so a renewal
    happens either completely before a removal (which then skips it) or after it.
    """
    ops_lock = ops_lock or threading.Lock()
    with db_lock:
        expired = get_expired_entries(conn, now)

    if expired:
        logger.info("Processing %d expired whitelist entries", len(expired))

    for username, _role in expired:
        try:
            with ops_lock:
                # Renewed, changed or removed while we handled the ones before?
                with db_lock:
                    current = {row[0].lower(): row for row in get_all_entries(conn)}
                entry = current.get(username.lower())
                if entry is None or entry[2] > now:
                    logger.info("%s was renewed or removed meanwhile; skipping", username)
                    continue
                role = entry[3]
                cfg = get_config() if role is not None and get_config else {}
                # Fairies: fairy:end (+ optional kick) before the whitelist removal. These
                # never raise, so they can't block the expiry.
                end_for_removal(amp_client, username, role, cfg)
                amp_client.whitelist_remove(username)
                with db_lock:
                    delete_entry(conn, username)
                if on_removed:
                    on_removed(username)
            logger.info("Removed %s from whitelist (expired)", username)
        except AMPCommandError as e:
            logger.error(
                "Failed to remove %s: %s — will retry next cycle", username, e
            )
        except Exception as e:
            logger.error("Unexpected error removing %s: %s", username, e)
