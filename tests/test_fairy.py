import pytest

from whitelister.fairy import (
    DEFAULT_EXPIRY_MESSAGE,
    cleanup_non_fairy,
    end_fairy,
    end_for_removal,
    fairy_config,
    start_fairy,
    validate_fairy_section,
)


def test_start_sequence(amp):
    assert start_fairy(amp, "Fae_1", {"fairy": {"view_distance": 12}})
    assert amp.commands == [
        "fairyworld view-distance 12",
        "gamemode adventure Fae_1",
        "execute as Fae_1 run function fairy:start",
    ]


def test_end_with_kick(amp):
    end_fairy(amp, "Fae_1", kick=True, message="Bye now ✦")
    assert amp.commands == [
        "execute as Fae_1 run function fairy:end",
        "kick Fae_1 Bye now ✦",
    ]


def test_end_without_kick(amp):
    end_fairy(amp, "Fae_1")
    assert amp.commands == ["execute as Fae_1 run function fairy:end"]


def test_kick_message_is_single_line_and_bounded(amp):
    end_fairy(amp, "Fae_1", kick=True, message="line one\nline two " + "x" * 500)
    kick = amp.commands[-1]
    assert "\n" not in kick
    assert kick.startswith("kick Fae_1 line one line two ")
    assert len(kick) <= len("kick Fae_1 ") + 200


def test_kick_default_message(amp):
    end_fairy(amp, "Fae_1", kick=True, message="")
    assert amp.commands[-1] == f"kick Fae_1 {DEFAULT_EXPIRY_MESSAGE}"


@pytest.mark.parametrize("bad", ["a b", "x;stop", "ab", "toolongusername_123", "@a", ""])
def test_invalid_usernames_never_reach_console(amp, bad):
    assert not start_fairy(amp, bad, {})
    assert not end_fairy(amp, bad, kick=True)
    cleanup_non_fairy(amp, bad)
    assert amp.commands == []


def test_end_never_raises(amp):
    amp.fail_on = {"fairy:end", "kick"}
    assert end_fairy(amp, "Fae_1", kick=True) is False  # no exception


def test_end_for_removal_only_for_fairies(amp):
    end_for_removal(amp, "Steve", "survival", {"fairy": {"enabled": True}})
    end_for_removal(amp, "Steve", None, {"fairy": {"enabled": True}})
    assert amp.commands == []
    # Fairy entries are ended even if the feature was disabled afterwards.
    end_for_removal(amp, "Fae", "fairy", {"fairy": {"enabled": False, "kick_on_expiry": False}})
    assert amp.commands == ["execute as Fae run function fairy:end"]


def test_fairy_config_defaults():
    cfg = fairy_config({})
    assert cfg == {"enabled": False, "kick_on_expiry": True, "view_distance": 18,
                   "expiry_message": DEFAULT_EXPIRY_MESSAGE}
    assert fairy_config({"fairy": {"enabled": True, "junk": 1}})["enabled"] is True
    assert fairy_config({"fairy": {"view_distance": "far"}})["view_distance"] == 18


def test_validate_fairy_section():
    assert validate_fairy_section({"enabled": True, "kick_on_expiry": False,
                                   "expiry_message": "bye"}) == ""
    assert validate_fairy_section({"enabled": "yes"})
    assert validate_fairy_section({"expiry_message": "a\nb"})
    assert validate_fairy_section({"expiry_message": "x" * 201})
    assert validate_fairy_section([])
