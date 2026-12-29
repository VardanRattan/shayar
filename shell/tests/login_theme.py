#!/usr/bin/env python3
"""Verify login-theme generation and the non-installing CLI paths."""

import configparser
import json
import os
import runpy
import subprocess
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
generate = runpy.run_path(str(REPO / "config/shayar/scripts/login_theme.py"))["generate"]
tokens_path = REPO / "config/shayar/themes/design-tokens.json"
tokens = json.loads(tokens_path.read_text())

with tempfile.TemporaryDirectory(prefix="shayar-login-") as directory:
    root = Path(directory)
    palette = root / "scheme.json"
    output = root / "theme.conf"

    def values():
        result = configparser.ConfigParser()
        result.read(output)
        return result["General"]

    generate(tokens_path, output, palette, "sample")
    assert values()["accentColor"] == tokens["colors"]["primary"]
    palette.write_text(json.dumps({"colours": {"primary": "123abc", "onPrimary": "invalid"}}))
    generate(tokens_path, output, palette, "sample")
    assert values()["accentColor"] == "#123abc"
    assert values()["accentTextColor"] == tokens["colors"]["on_primary"]
    palette.write_text("{")
    generate(tokens_path, output, palette, "sample")
    assert values()["accentColor"] == tokens["colors"]["primary"]

    for invalid_shape in ([], {"colours": []}):
        palette.write_text(json.dumps(invalid_shape))
        generate(tokens_path, output, palette, "sample")
        assert values()["accentColor"] == tokens["colors"]["primary"]

    binaries = root / "bin"
    binaries.mkdir()
    greeter = binaries / "sddm-greeter-qt6"
    greeter.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$XDG_CACHE_HOME/preview-args"\n')
    greeter.chmod(0o755)
    sudo = binaries / "sudo"
    sudo.write_text('#!/bin/sh\necho unexpected-sudo >&2\nexit 99\n')
    sudo.chmod(0o755)
    env = os.environ | {
        "HOME": str(root),
        "XDG_CACHE_HOME": str(root / "cache"),
        "XDG_STATE_HOME": str(root / "state"),
        "PATH": str(binaries) + os.pathsep + os.environ["PATH"],
        "USER": "sample",
    }
    command = ["bash", str(REPO / "config/shayar/bin/shayar-login-install")]
    help_result = subprocess.run(command + ["--help"], env=env, capture_output=True, text=True)
    assert help_result.returncode == 0, help_result.stderr
    assert not (root / "cache").exists()
    invalid = subprocess.run(command + ["--unknown"], env=env, capture_output=True, text=True)
    assert invalid.returncode == 2, invalid.stderr
    assert not (root / "cache").exists()
    preview = subprocess.run(command + ["--preview"], env=env, capture_output=True, text=True)
    assert preview.returncode == 0, preview.stderr
    theme = root / "cache/shayar/login"
    assert all((theme / name).is_file() for name in ["Main.qml", "theme.conf", "metadata.desktop", "avatar.svg", "wallpaper.png", "picture.png"])
    assert (root / "cache/preview-args").read_text().splitlines() == ["--test-mode", "--theme", str(theme)]
print("PASS login palette fallback, colour validation, help, invalid options and isolated preview preparation")
