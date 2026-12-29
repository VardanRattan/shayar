#!/usr/bin/env python3
"""Render SDDM configuration from Shayar tokens and the current palette."""

import argparse
import getpass
import json
import re
import sys
from pathlib import Path


def generate(tokens_path, output_path, palette_path, account):
    tokens = json.loads(tokens_path.read_text())
    colours = dict(tokens["colors"])
    if palette_path.is_file():
        try:
            data = json.loads(palette_path.read_text())
            palette = data.get("colours", {}) if isinstance(data, dict) else {}
            if not isinstance(palette, dict):
                palette = {}
        except (OSError, ValueError) as error:
            print(f"Using default login colours: {error}", file=sys.stderr)
            palette = {}
        for key in colours:
            first, *rest = key.split("_")
            value = str(palette.get(first + "".join(word.title() for word in rest), "")).lstrip("#")
            if re.fullmatch(r"[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?", value):
                colours[key] = "#" + value

    colour_keys = {
        "backgroundColor": "background",
        "panelColor": "surface_container",
        "textColor": "on_surface",
        "mutedColor": "on_surface_variant",
        "errorColor": "error",
        "fieldColor": "surface_container_high",
        "outlineColor": "outline_variant",
        "accentColor": "primary",
        "accentTextColor": "on_primary",
    }
    values = {key: colours[token] for key, token in colour_keys.items()}
    shell = tokens["quickshell"]
    values.update(
        unit=shell["button_spacing"],
        corner=shell["net_panel_radius"],
        bodySize=shell["font_size_body"],
        titleSize=shell["font_size_title"] * 2,
        clockSize=tokens["typography"]["hyprlock_clock_size"],
        backdropOpacity=tokens["kitty"]["background_opacity"],
        accountName=account,
        fontFamily=tokens["typography"]["ui_family"],
    )
    output_path.write_text("[General]\n" + "".join(f"{key}={value}\n" for key, value in values.items()))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tokens", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--palette", required=True, type=Path)
    parser.add_argument("--account", default=getpass.getuser())
    args = parser.parse_args()
    generate(args.tokens, args.output, args.palette, args.account)
