"""Shared access to config.yaml.

Several threads read it (console watcher, expiry) while the dashboard and Twitch token
refreshes write it. Everything goes through one lock, writes replace the file in one step
where the filesystem allows it, and a failed read returns the last good config instead of
an empty one (an empty config would read as "fairy role disabled").
"""
import copy
import logging
import os
import threading

import yaml

logger = logging.getLogger(__name__)


class ConfigStore:
    def __init__(self, path: str):
        self._path = path
        self._last_good = {}
        # Re-entrant: hold it around a read-change-write so no other write gets lost.
        self.lock = threading.RLock()

    def read(self) -> dict:
        with self.lock:
            try:
                with open(self._path, encoding="utf-8") as f:
                    cfg = yaml.safe_load(f)
                if not isinstance(cfg, dict):
                    raise ValueError("config is empty or not a mapping")
                self._last_good = cfg
            except Exception as e:
                logger.warning("Could not read %s, using the last good config: %s",
                               self._path, e)
            return copy.deepcopy(self._last_good)

    def write(self, cfg: dict) -> None:
        text = yaml.dump(cfg, default_flow_style=False, allow_unicode=True)
        with self.lock:
            tmp = self._path + ".tmp"
            try:
                with open(tmp, "w", encoding="utf-8") as f:
                    f.write(text)
                os.replace(tmp, self._path)
            except OSError:
                # For example config.yaml bind-mounted as a single file in Docker.
                try:
                    os.remove(tmp)
                except OSError:
                    pass
                with open(self._path, "w", encoding="utf-8") as f:
                    f.write(text)
            self._last_good = copy.deepcopy(cfg)
