#!/usr/bin/env bash
set -euo pipefail

# 1. Detect internal and external displays from DRM sysfs
internal="eDP-1"
external=""

for f in /sys/class/drm/*/status; do
    if [ "$(cat "$f" 2>/dev/null)" = "connected" ]; then
        dev=$(basename "$(dirname "$f")")
        mon="${dev#card*-}"
        if [[ "$mon" =~ ^(eDP|LVDS|DSI) ]]; then
            internal="$mon"
        else
            external="$mon"
        fi
    fi
done

if [ -z "$external" ]; then
    notify-send -t 2500 -a "Display Switcher" "No External Display" "No connected external monitor or projector found."
    exit 0
fi

# 2. Options menu
options=(
    "📥  Pull All to Laptop"
    "󰍺  Mirror (Duplicate)"
    "󰍹  Extend (Right)"
    "󰍺  Extend (Left)"
    "󰌢  Laptop Only"
    "󰍹  External Only"
)

entries=$(printf "%s\n" "${options[@]}")
if ! command -v fuzzel >/dev/null 2>&1; then
    notify-send -t 2500 -a "Display Switcher" "No External Display" "fuzzel not available" || true
    exit 0
fi
chosen=$(echo -e "$entries" | fuzzel --dmenu -p "Display ($external) > ")

if [ -z "$chosen" ]; then
    exit 0
fi

case "$chosen" in
    *"Pull All"*)
        ~/.config/hypr/scripts/pull-all.sh || true
        ;;
    *"Mirror"*)
        hyprctl eval "hl.monitor({ output = '$internal', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })" || true
        hyprctl eval "hl.monitor({ output = '$external', mode = 'preferred', position = 'auto-right', scale = 1, disabled = false, mirror = '$internal' })" || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Mirror Mode" "$external is mirroring $internal" || true
        ;;
    *"Extend (Right)"*)
        hyprctl eval "hl.monitor({ output = '$internal', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })" || true
        hyprctl eval "hl.monitor({ output = '$external', mode = 'preferred', position = 'auto-right', scale = 1, disabled = false, mirror = '' })" || true
        # Park external on workspace 99 so workspaces 1-10 are not held hostage
        hyprctl dispatch "hl.dsp.focus({ monitor = '$external' })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ workspace = 99 })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Extend (Right)" "$external placed to the right" || true
        ;;
    *"Extend (Left)"*)
        hyprctl eval "hl.monitor({ output = '$external', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })" || true
        hyprctl eval "hl.monitor({ output = '$internal', mode = 'preferred', position = 'auto-right', scale = 1, disabled = false, mirror = '' })" || true
        # Park external on workspace 99 so workspaces 1-10 are not held hostage
        hyprctl dispatch "hl.dsp.focus({ monitor = '$external' })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ workspace = 99 })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Extend (Left)" "$external placed to the left" || true
        ;;
    *"Laptop Only"*)
        hyprctl eval "hl.monitor({ output = '$internal', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })" || true
        hyprctl eval "hl.monitor({ output = '$external', disabled = true })" || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Laptop Only" "$external disabled" || true
        ;;
    *"External Only"*)
        hyprctl eval "hl.monitor({ output = '$external', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })" || true
        hyprctl eval "hl.monitor({ output = '$internal', disabled = true })" || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$external' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "External Only" "$internal disabled" || true
        ;;
esac
