import os
import threading

from whitelister.config_store import ConfigStore


def test_bad_read_keeps_last_good_config(tmp_path):
    path = tmp_path / "config.yaml"
    store = ConfigStore(str(path))
    store.write({"fairy": {"enabled": True, "expiry_message": "Bye ✦"}})
    for broken in ("", "fairy: [unclosed"):
        path.write_text(broken, encoding="utf-8")
        assert store.read()["fairy"] == {"enabled": True, "expiry_message": "Bye ✦"}
    store.read()["fairy"]["enabled"] = False  # callers get their own copy
    assert store.read()["fairy"]["enabled"] is True


def test_write_works_when_replace_does_not(tmp_path, monkeypatch):
    path = tmp_path / "config.yaml"
    store = ConfigStore(str(path))

    def busy(*_args):
        raise OSError("Device or resource busy")  # a bind-mounted file

    monkeypatch.setattr(os, "replace", busy)
    store.write({"a": 1})
    assert ConfigStore(str(path)).read() == {"a": 1}
    assert os.listdir(tmp_path) == ["config.yaml"]


def test_readers_never_see_half_a_file(tmp_path):
    store = ConfigStore(str(tmp_path / "config.yaml"))
    store.write({"n": 0, "pad": "x" * 20000})
    bad = []

    def read():
        for _ in range(60):
            if "n" not in store.read():
                bad.append(1)

    threads = [threading.Thread(target=read) for _ in range(3)]
    [t.start() for t in threads]
    for n in range(60):
        store.write({"n": n, "pad": "x" * 20000})
    [t.join() for t in threads]
    assert not bad
