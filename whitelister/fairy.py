"""Optional "fairy" reward role.

A fairy is an adventure-mode viewer who looks and flies like an allay. All the
in-game behaviour lives in the `fairy` datapack (datapack/fairy in this repo);
Whitelister only switches it on and off at the right times:

  on every join (while the entry is active):  fairyworld view-distance <chunks>
                                               gamemode adventure <name>
                                               execute as <name> run function fairy:start
  on expiry / manual removal:                  execute as <name> run function fairy:end
                                               kick <name> <message>   (if configured)

fairy:end also puts a real ex-fairy back in survival and lets them float down safely.

The whole feature is gated by `fairy.enabled` in config.yaml, so servers without
the datapack never receive fairy commands.
"""
import logging

from .amp_client import FAIRY_ROLE, USERNAME_RE, AMPAuthError, AMPCommandError

logger = logging.getLogger(__name__)

DEFAULT_EXPIRY_MESSAGE = "Your fairy time is up. Thanks for visiting! ✦"
# Chunks. The Fairy World mod's own limits; it also stays below the server's view distance.
MIN_VIEW_DISTANCE, MAX_VIEW_DISTANCE = 3, 32
DEFAULT_VIEW_DISTANCE = 18
DEFAULT_FAIRY_CONFIG = {
    "enabled": False,
    "kick_on_expiry": True,
    "expiry_message": DEFAULT_EXPIRY_MESSAGE,
    "view_distance": DEFAULT_VIEW_DISTANCE,
}


def fairy_config(cfg: dict) -> dict:
    """The `fairy:` section of a full config, with defaults filled in."""
    section = (cfg or {}).get("fairy") or {}
    merged = dict(DEFAULT_FAIRY_CONFIG)
    merged.update({k: v for k, v in section.items() if k in DEFAULT_FAIRY_CONFIG})
    merged["enabled"] = bool(merged["enabled"])
    merged["kick_on_expiry"] = bool(merged["kick_on_expiry"])
    merged["expiry_message"] = str(merged["expiry_message"] or "")
    if not _view_distance_ok(merged["view_distance"]):  # config.yaml edited by hand
        merged["view_distance"] = DEFAULT_VIEW_DISTANCE
    return merged


def _view_distance_ok(value) -> bool:
    return type(value) is int and MIN_VIEW_DISTANCE <= value <= MAX_VIEW_DISTANCE


def validate_fairy_section(section) -> str:
    """Return an error message for a bad `fairy` settings payload, or ''."""
    if not isinstance(section, dict):
        return "fairy settings must be an object"
    if "enabled" in section and not isinstance(section["enabled"], bool):
        return "fairy.enabled must be true or false"
    if "kick_on_expiry" in section and not isinstance(section["kick_on_expiry"], bool):
        return "fairy.kick_on_expiry must be true or false"
    if "view_distance" in section and not _view_distance_ok(section["view_distance"]):
        return (f"fairy.view_distance must be a whole number from {MIN_VIEW_DISTANCE} "
                f"to {MAX_VIEW_DISTANCE}")
    msg = section.get("expiry_message", "")
    if not isinstance(msg, str):
        return "fairy.expiry_message must be text"
    if len(msg) > 200 or "\n" in msg or "\r" in msg:
        return "fairy.expiry_message must be one line of at most 200 characters"
    return ""


def _valid(username: str) -> bool:
    if isinstance(username, str) and USERNAME_RE.match(username):
        return True
    logger.warning("Refusing fairy command for invalid username %r", username)
    return False


def send_view_distance(amp_client, cfg: dict) -> None:
    """Tell the Fairy World mod how far fairies may see. Raises AMP errors."""
    amp_client.send_console_command(
        f"fairyworld view-distance {fairy_config(cfg)['view_distance']}")


def start_fairy(amp_client, username: str, cfg: dict) -> bool:
    """Make an online player a fairy. Raises AMP errors (caller decides)."""
    if not _valid(username):
        return False
    send_view_distance(amp_client, cfg)  # every time: the server may have been reinstalled
    amp_client.send_console_command(f"gamemode adventure {username}")
    amp_client.run_function_as(username, "fairy:start")
    logger.info("Fairy started for %s", username)
    return True


def end_fairy(amp_client, username: str, *, kick: bool = False, message: str = "") -> bool:
    """Undo the fairy setup (and optionally kick). Never raises: these commands are
    harmless if the player is offline, so failures must not block expiry/removal."""
    if not _valid(username):
        return False
    ok = True
    try:
        amp_client.run_function_as(username, "fairy:end")
        logger.info("Fairy ended for %s", username)
    except (AMPAuthError, AMPCommandError) as e:
        ok = False
        logger.warning("Failed to send fairy:end for %s: %s", username, e)
    if kick:
        try:
            amp_client.kick(username, message or DEFAULT_EXPIRY_MESSAGE)
            logger.info("Kicked fairy %s (time is up)", username)
        except (AMPAuthError, AMPCommandError) as e:
            ok = False
            logger.warning("Failed to kick fairy %s: %s", username, e)
    return ok


def cleanup_non_fairy(amp_client, username: str) -> None:
    """Sent when a non-fairy joins, in case they were a fairy before and logged off
    before it ended. fairy:end is a no-op for players who never were fairies.
    Raises AMP errors (the caller retries)."""
    if _valid(username):
        amp_client.run_function_as(username, "fairy:end")


def end_for_removal(amp_client, username: str, role, cfg: dict) -> None:
    """Run the fairy end/kick steps before an entry is removed (expiry or manual).
    Runs for fairy entries even when the feature has since been disabled, so nobody
    is left stuck as a fairy."""
    if role != FAIRY_ROLE:
        return
    fcfg = fairy_config(cfg)
    end_fairy(
        amp_client,
        username,
        kick=fcfg["kick_on_expiry"],
        message=fcfg["expiry_message"],
    )
