"""Measure the greeter's response to a simulated login without starting a session."""

import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time


def receive(client):
    size = int.from_bytes(client.recv(4, socket.MSG_WAITALL), "little")
    assert 0 < size < 4096
    return json.loads(client.recv(size, socket.MSG_WAITALL))


def send(client, **message):
    body = json.dumps(message).encode()
    client.sendall(len(body).to_bytes(4, "little") + body)


def exercise(client):
    client.settimeout(3)
    assert receive(client)["type"] == "create_session"
    send(client, type="auth_message", auth_message_type="visible", auth_message="vaultd-key-v1 2 bs")
    assert receive(client)["response"] == "0"
    time.sleep(0.25)
    start = time.monotonic()
    send(client, type="success")
    request = receive(client)
    elapsed = time.monotonic() - start
    assert request["type"] == "start_session" and request["cmd"][0] == "uwsm"
    assert "UWSM_SILENT_START=1" in request["env"]
    print(f"Authorization to session request took {elapsed * 1000:.0f} ms")
    assert elapsed < 0.4
    send(client, type="success")


def main():
    greeter = Path(__file__).resolve().parents[2] / "dotfiles/linux/quickshell/folio-greeter"
    with tempfile.TemporaryDirectory() as runtime, socket.socket(socket.AF_UNIX) as server:
        path = runtime + "/greetd.sock"
        server.bind(path)
        server.listen(1)
        server.settimeout(4)
        environment = dict(
            os.environ,
            GREETD_SOCK=path,
            FOLIO_GREETER_FLOATING="1",
            FOLIO_GREETER_USER="fixture",
            XDG_RUNTIME_DIR=runtime,
            QT_QPA_PLATFORM="offscreen",
            QT_QUICK_BACKEND="software",
            QT_NO_XDG_DESKTOP_PORTAL="1",
        )
        environment.pop("FOLIO_GREETER_DEMO", None)
        process = subprocess.Popen(["qs", "-p", greeter], env=environment)
        try:
            with server.accept()[0] as client:
                exercise(client)
                assert process.wait(timeout=3) == 0
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()


if __name__ == "__main__":
    main()
