"""Run the real gsr-cli against a local protocol fixture. Never capture a display."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time


TOOL = Path(__file__).resolve().parents[2] / "config/shayar/bin/shayar-record"
SERVER = r'''#!/usr/bin/python
import json, os, pathlib, socket, sys
if os.environ.get("FAIL_START"):
    sys.exit(9)
args = sys.argv[1:]
pathlib.Path("start.json").write_text(json.dumps(args))
address = args[args.index("-ipc") + 1]
output = args[args.index("-o") + 1]
server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
server.bind(address)
server.listen()
server.settimeout(10)
try:
    while True:
        client, _ = server.accept()
        with client:
            request = client.recv(4096)
            if not request:
                continue
            obj = json.loads(request)
            with open("commands", "a") as log:
                print(json.dumps(obj), file=log)
            result = {"id": obj["id"], "result": "ok"}
            if obj["name"] == "stop":
                result["data"] = output
            client.sendall((json.dumps(result) + "\n").encode())
            if obj["name"] == "stop":
                break
finally:
    os.unlink(address)
    pathlib.Path("done").touch()
'''


def test(tmp):
    # PATH deliberately contains only fixture commands, python and the IPC client.
    env = dict(PATH=str(tmp), HOME=str(tmp), WAYLAND_DISPLAY="wayland-42",
               XDG_RUNTIME_DIR=str(tmp), XDG_VIDEOS_DIR=str(tmp / "Video Directory"))
    (tmp / "python3").symlink_to(shutil.which("python3"))
    (tmp / "gsr-cli").symlink_to(shutil.which("gsr-cli"))
    for name, code in {
        "gpu-screen-recorder": SERVER,
        "slurp": '#!/bin/sh\n[ -n "$AREA" ] || exit 1\nprintf "%s\\n" "$AREA"\n',
        "hyprctl": """#!/bin/sh
echo '[{"focused":true,"name":"eDP-1","refreshRate":60.1,"width":1920,"height":1080,"x":0,"y":0},
{"focused":false,"name":"DP-1","refreshRate":144,"width":1920,"height":1080,"x":-960,"y":0,"scale":2}]'
"""
    }.items():
        path = tmp / name
        path.write_text(code)
        path.chmod(0o700)

    def run(*args, fail=False, **extra):
        result = subprocess.run([TOOL, *args], env=env | extra, cwd=tmp, capture_output=True,
                                text=True, timeout=6)
        assert (result.returncode != 0) == fail, (args, result)
        return result.stdout.strip()

    run("status", fail=True)
    run("stop", fail=True)
    run("start", "-r", fail=True)
    run("start", "-r", fail=True, AREA="not-a-region")
    run("start", "-r", fail=True, AREA="10x10+4000+100")
    run("start", "-r", fail=True, AREA="10x10+-200+800")
    run("start", fail=True, FAIL_START="1")
    assert not (tmp / "start.json").exists()
    for args, options in [
        ([], ["-w", "eDP-1", "-f", "60"]),
        (["-sr"], ["-w", "region", "-region", "300x100+-150+10", "-f", "144", "-a", "default_output"]),
    ]:
        out = run("start", *args, AREA="300x100+-150+10")
        assert Path(out).parent == tmp / "Video Directory/Recordings"
        assert json.loads((tmp / "start.json").read_text()) == [
            *options, "-ipc", str(tmp / "shayar-record-wayland-42.sock"), "-o", out]
        run("start", fail=True)
        run("status")
        run("stop", fail=True, WAYLAND_DISPLAY="wayland-99")
        run("pause")
        run("resume")
        run("stop")
        for _ in range(50):
            if (tmp / "done").exists():
                break
            time.sleep(.02)
        (tmp / "done").unlink()
        run("status", fail=True)
        commands = [json.loads(line) for line in (tmp / "commands").read_text().splitlines()]
        assert [(c["name"], c.get("data")) for c in commands] == [
            ("set-paused", True), ("set-paused", False), ("stop", None)], commands
        (tmp / "commands").unlink()
    # Exercise the fork's actual non-visual QML service with the same fake recorder.
    (tmp / "shayar-record").symlink_to(TOOL)
    (tmp / "services").mkdir()
    shutil.copy(Path(__file__).parent.parent / "services/Recorder.qml", tmp / "services")
    (tmp / "services/Time.qml").write_text("""pragma Singleton
import Quickshell
Singleton { property int seconds: 0 }
""")
    (tmp / "shell.qml").write_text("""import QtQuick
import Quickshell
import qs.services
ShellRoot {
    id: root
    property int step: 0
    property int ticks: 0
    Component.onCompleted: Recorder.refCount++
    Timer {
        running: true
        repeat: true
        interval: 100
        onTriggered: {
            if (++root.ticks > 65) {
                console.error("TIMEOUT", root.step, Recorder.running, Recorder.paused)
                Qt.quit()
                return
            }
            if (root.step === 0 && root.ticks > 3) {
                Recorder.start(["-r"])
                root.step++
            } else if (root.step === 1 && root.ticks > 8 && !Recorder.running) {
                Recorder.start(["-s"])
                root.step++
            } else if (root.step === 2 && Recorder.running) {
                Recorder.togglePause()
                root.step++
            } else if (root.step === 3 && Recorder.paused) {
                Recorder.togglePause()
                root.step++
            } else if (root.step === 4 && !Recorder.paused) {
                Recorder.stop()
                root.step++
            } else if (root.step === 5 && !Recorder.running) {
                console.log("PASS_RECORDER_SERVICE")
                Qt.quit()
            }
        }
    }
}
""")
    probe = subprocess.run([shutil.which("qs"), "-p", str(tmp)], cwd=tmp, timeout=10,
                           text=True, capture_output=True,
                           env=env | dict(LANG="C.UTF-8", QT_QPA_PLATFORM="offscreen",
                                          QT_QUICK_BACKEND="software",
                                          DBUS_SESSION_BUS_ADDRESS="unix:path=/nonexistent",
                                          DBUS_SYSTEM_BUS_ADDRESS="unix:path=/nonexistent"))
    log = probe.stdout + probe.stderr
    assert "PASS_RECORDER_SERVICE" in log and "TypeError" not in log, log
    assert [json.loads(line)["name"] for line in (tmp / "commands").read_text().splitlines()] == [
        "set-paused", "set-paused", "stop"]
    print("PASS Quickshell recording service lifecycle")
    print("PASS cancellation, failed startup, monitor, scaled region, audio, display isolation, pause/resume, stop")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="shayar-record-") as work:
        test(Path(work))
