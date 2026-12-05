import logging
import threading
import time

from .amp_client import AMPClient, AMPCommandError
from .database import delete_entry, get_expired_entries
from .fairy import end_for_removal

logger = logging.getLogger(__name__)


def start_expiry_thread(
    conn,
    amp_client: AMPClient,
    db_lock: threading.Lock,
    interval_seconds: int,
    get_config=None,
) -> threading.Thread:
    thread = threading.Thread(
        target=_expiry_loop,
        args=(conn, amp_client, db_lock, interval_seconds, get_config),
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
) -> None:
    while True:
        time.sleep(interval_seconds)
        try:
            process_expired(conn, amp_client, db_lock, int(time.time()), get_config)
        except Exception as e:
            logger.error("Expiry loop error: %s", e)


def process_expired(conn, amp_client: AMPClient, db_lock: threading.Lock, now: int,
                    get_config=None) -> None:
    with db_lock:
        expired = get_expired_entries(conn, now)

    if expired:
        logger.info("Processing %d expired whitelist entries", len(expired))

    cfg = None
    for username, role in expired:
        try:
            if role is not None and cfg is None:
                cfg = get_config() if get_config else {}
            # Fairies: fairy:end (+ optional kick) before the whitelist removal. These
            # never raise, so they can't block the expiry.
            end_for_removal(amp_client, username, role, cfg or {})
            amp_client.whitelist_remove(username)
            with db_lock:
                delete_entry(conn, username)
            logger.info("Removed %s from whitelist (expired)", username)
        except AMPCommandError as e:
            logger.error(
                "Failed to remove %s: %s — will retry next cycle", username, e
            )
        except Exception as e:
            logger.error("Unexpected error removing %s: %s", username, e)
