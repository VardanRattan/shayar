#!/usr/bin/env bash
set -euo pipefail

if qs -c caelestia ipc call nexus displays 2>/dev/null; then
    exit 0
fi

apply_display() {
    if ! hyprctl eval "$1"; then
        notify-send -t 3500 -a "Display Switcher" "Display change failed" "Hyprland could not apply the requested monitor layout." || true
        return 1
    fi
}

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
        if ! ~/.config/hypr/scripts/pull-all.sh; then
            notify-send -t 3500 -a "Display Switcher" "Display change failed" "Could not move the windows to the laptop display." || true
            exit 1
        fi
        ;;
    *"Mirror"*)
        apply_display "hl.monitor({ output = '$internal', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })"
        apply_display "hl.monitor({ output = '$external', mode = 'preferred', position = 'auto-right', scale = 1, disabled = false, mirror = '$internal' })"
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Mirror Mode" "$external is mirroring $internal" || true
        ;;
    *"Extend (Right)"*)
        apply_display "hl.monitor({ output = '$internal', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })"
        apply_display "hl.monitor({ output = '$external', mode = 'preferred', position = 'auto-right', scale = 1, disabled = false, mirror = '' })"
        # Park external on workspace 99 so workspaces 1-10 are not held hostage
        hyprctl dispatch "hl.dsp.focus({ monitor = '$external' })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ workspace = 99 })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Extend (Right)" "$external placed to the right" || true
        ;;
    *"Extend (Left)"*)
        apply_display "hl.monitor({ output = '$external', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })"
        apply_display "hl.monitor({ output = '$internal', mode = 'preferred', position = 'auto-right', scale = 1, disabled = false, mirror = '' })"
        # Park external on workspace 99 so workspaces 1-10 are not held hostage
        hyprctl dispatch "hl.dsp.focus({ monitor = '$external' })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ workspace = 99 })" >/dev/null 2>&1 || true
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Extend (Left)" "$external placed to the left" || true
        ;;
    *"Laptop Only"*)
        apply_display "hl.monitor({ output = '$internal', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })"
        apply_display "hl.monitor({ output = '$external', disabled = true })"
        hyprctl dispatch "hl.dsp.focus({ monitor = '$internal' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "Laptop Only" "$external disabled" || true
        ;;
    *"External Only"*)
        apply_display "hl.monitor({ output = '$external', mode = 'preferred', position = '0x0', scale = 1, disabled = false, mirror = '' })"
        apply_display "hl.monitor({ output = '$internal', disabled = true })"
        hyprctl dispatch "hl.dsp.focus({ monitor = '$external' })" >/dev/null 2>&1 || true
        notify-send -t 2000 -a "Display Switcher" "External Only" "$internal disabled" || true
        ;;
esac
