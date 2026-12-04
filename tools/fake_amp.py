"""Dev-only stand-in for the AMP API, backed by a local Minecraft server's RCON.

Lets you run Whitelister in dev mode against a throwaway local server (for example
to test the fairy datapack) without AMP. It implements only the endpoints
Whitelister uses:

  Core/Login           always succeeds
  Core/GetStatus       State 20 (running)
  Core/SendConsoleMessage   runs the command over RCON
  Core/GetUpdates      new lines from logs/latest.log + RCON replies, as ConsoleEntries

Usage (PowerShell):
  venv\\Scripts\\python tools\\fake_amp.py --server-dir "C:\\path\\to\\server" `
      --rcon-port 25576 --rcon-password secret --port 8090
then point config.dev.yaml at  amp.url: http://127.0.0.1:8090  (any username/password,
empty instance_id).

Never expose this to a network: it runs any console command it is sent.
"""
import argparse
import os
import re
import socket
import struct
import sys
import threading

from flask import Flask, jsonify, request

_LOG_PREFIX = re.compile(r"^\[[^\]]*\] \[[^\]]*\]: ")


class Rcon:
    def __init__(self, host: str, port: int, password: str):
        self.host, self.port, self.password = host, port, password
        self.lock = threading.Lock()
        self.sock = None
        self.next_id = 1

    def _send(self, ptype: int, body: str) -> int:
        rid = self.next_id
        self.next_id += 1
        data = struct.pack("<ii", rid, ptype) + body.encode("utf-8") + b"\x00\x00"
        self.sock.sendall(struct.pack("<i", len(data)) + data)
        return rid

    def _recv(self):
        def read(n):
            buf = b""
            while len(buf) < n:
                chunk = self.sock.recv(n - len(buf))
                if not chunk:
                    raise ConnectionError("RCON connection closed")
                buf += chunk
            return buf
        (length,) = struct.unpack("<i", read(4))
        payload = read(length)
        rid, _ptype = struct.unpack("<ii", payload[:8])
        return rid, payload[8:-2].decode("utf-8", "replace")

    def _connect(self):
        self.sock = socket.create_connection((self.host, self.port), timeout=10)
        self._send(3, self.password)
        rid, _ = self._recv()
        if rid == -1:
            raise ConnectionError("RCON authentication failed")

    def command(self, cmd: str) -> str:
        with self.lock:
            for attempt in (1, 2):
                try:
                    if self.sock is None:
                        self._connect()
                    self._send(2, cmd)
                    return self._recv()[1]
                except (OSError, ConnectionError):
                    self.sock = None
                    if attempt == 2:
                        raise
        return ""


def create_fake_amp(server_dir: str, rcon: Rcon) -> Flask:
    app = Flask(__name__)
    log_path = os.path.join(server_dir, "logs", "latest.log")
    state = {"offset": os.path.getsize(log_path) if os.path.exists(log_path) else 0,
             "pending": []}
    state_lock = threading.Lock()

    @app.post("/API/Core/Login")
    def login():
        return jsonify({"success": True, "sessionID": "fake-session"})

    @app.post("/API/Core/GetStatus")
    def status():
        return jsonify({"State": 20, "Module": "MinecraftModule"})

    @app.post("/API/Core/SendConsoleMessage")
    def send():
        message = (request.get_json(silent=True) or {}).get("message", "")
        reply = rcon.command(message)
        print(f"[fake-amp] > {message}\n[fake-amp] < {reply}", flush=True)
        if reply:
            with state_lock:
                state["pending"].extend(reply.splitlines())
        return ("", 204)

    @app.post("/API/Core/GetUpdates")
    def updates():
        lines = []
        with state_lock:
            if os.path.exists(log_path):
                size = os.path.getsize(log_path)
                if size < state["offset"]:  # log rotated
                    state["offset"] = 0
                with open(log_path, "rb") as f:
                    f.seek(state["offset"])
                    chunk = f.read()
                    state["offset"] = f.tell()
                for raw in chunk.decode("utf-8", "replace").splitlines():
                    lines.append(_LOG_PREFIX.sub("", raw))
            lines.extend(state["pending"])
            state["pending"].clear()
        return jsonify({"ConsoleEntries": [{"Contents": line} for line in lines if line]})

    return app


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--server-dir", required=True)
    ap.add_argument("--rcon-host", default="127.0.0.1")
    ap.add_argument("--rcon-port", type=int, default=25575)
    ap.add_argument("--rcon-password", required=True)
    ap.add_argument("--port", type=int, default=8090)
    args = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    rcon = Rcon(args.rcon_host, args.rcon_port, args.rcon_password)
    create_fake_amp(args.server_dir, rcon).run(host="127.0.0.1", port=args.port)


if __name__ == "__main__":
    main()
