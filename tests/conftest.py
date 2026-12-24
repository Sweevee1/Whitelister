import threading

import pytest

from whitelister.amp_client import AMPClient, AMPCommandError
from whitelister.database import init_db


class FakeAMP(AMPClient):
    """Real AMPClient command builders; console commands are recorded, not sent."""

    def __init__(self, *args, **kwargs):
        super().__init__("http://amp.invalid", "user", "pass")
        self.commands = []
        self.fail_on = set()  # substrings: matching commands raise AMPCommandError

    def reconfigure(self, *args, **kwargs):
        pass

    def send_console_command(self, command: str) -> None:
        if any(part in command for part in self.fail_on):
            raise AMPCommandError(f"simulated failure: {command}")
        self.commands.append(command)

    def get_status(self) -> dict:
        return {"State": 20, "Module": "Minecraft"}


@pytest.fixture
def amp():
    return FakeAMP()


@pytest.fixture
def db(tmp_path):
    conn = init_db(str(tmp_path / "test.db"))
    yield conn, threading.Lock()
    conn.close()
