#!/usr/bin/env bash
# Run the staged fork in its own Wayland, D-Bus and XDG session.
set -euo pipefail
stage=$(realpath "${1:?Supply the staged installation root}")
repo=$(realpath "$(dirname "$0")/../..")
qml="$stage/usr/lib/qt6/qml"
config="$stage/etc/xdg/quickshell/shayar"
test -f "$config/shell.qml"
test -d "$qml/Shayar"
sway=$(command -v sway)
work=$(mktemp -d /tmp/shayar-session.XXXXXXXX)
echo "Session logs in $work"
mkdir -p "$work"/{run,bin,.config/caelestia,.config/quickshell}
chmod 700 "$work/run"
ln -s "$config" "$work/.config/quickshell/shayar"
cp "$repo/config/caelestia/shell.json" "$work/.config/caelestia/"
mkdir -p "$work/.config/shayar/assets"
cp "$repo/config/shayar/assets/shayar.svg" "$work/.config/shayar/assets/"
cp "$repo/config/shayar/version.json" "$work/.config/shayar/"
for cmd in shayar ddcutil brightnessctl hyprctl systemctl shayar-battery-profile shayar-record; do
    ln -s /usr/bin/false "$work/bin/$cmd"
done
cd "$work"
ulimit -c 0
env -i HOME="$work" PATH="$work/bin:/usr/bin" LANG=C.UTF-8 SHELL=/bin/bash USER=shayar \
    XDG_RUNTIME_DIR="$work/run" DBUS_SYSTEM_BUS_ADDRESS="unix:path=$work/no-system" \
    SHAYAR_PROFILE=caelestia SHAYAR_LIB_DIR="$stage/usr/lib/shayar" QT_QPA_PLATFORM=wayland QML_IMPORT_PATH="$qml" LIBGL_ALWAYS_SOFTWARE=1 \
    dbus-run-session -- bash -seuo pipefail -- "$sway" "${SWAY_LIBDIR:-}" <<'SESSION'
printf 'xwayland disable\noutput * mode 1280x720\n' > sway.conf
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
    LD_LIBRARY_PATH="$2" "$1" -c "$HOME/sway.conf" >sway.log 2>&1 &
wm=$!
cleanup() {
    if [[ -n ${shell_pid:-} ]]; then kill "$shell_pid" 2>/dev/null || true; fi
    kill "$wm" 2>/dev/null || true
    wait || true
}
trap cleanup EXIT
for attempt in {1..100}; do
    for socket in "$XDG_RUNTIME_DIR"/wayland-*; do
        if [[ -S $socket ]]; then export WAYLAND_DISPLAY=${socket##*/}; break 2; fi
    done
    kill -0 "$wm" || { cat sway.log; exit 1; }
    sleep .1
done
: "${WAYLAND_DISPLAY:?No headless output}"
qs -c shayar >shell.log 2>&1 &
shell_pid=$!
drawers() { timeout 3 qs ipc --pid "$shell_pid" call drawers "$@"; }
for attempt in {1..100}; do
    if drawers list >drawers.txt 2>/dev/null && grep -qx launcher drawers.txt; then break; fi
    kill -0 "$shell_pid" || { tail -25 shell.log; exit 1; }
    sleep .1
done
grep -qx launcher drawers.txt || { tail -25 shell.log; exit 1; }
for drawer in launcher dashboard utilities sidebar session osd; do
    for expected in 1 0; do
        drawers toggle "$drawer"
        sleep .5
        if [[ $expected == 1 && $drawer == dashboard ]]; then
            timeout 4 grim dashboard.png
        fi
        [[ $(drawers isOpen "$drawer") == "$expected" ]] || { echo "$drawer expected $expected"; exit 1; }
    done
    echo "PASS $drawer"
done
timeout 4 notify-send -t 0 "Shayar notification test"
for attempt in {1..40}; do
    if grep -q 'Shayar notification test' .local/state/caelestia/notifs.json 2>/dev/null; then break; fi
    sleep .1
done
grep -q 'Shayar notification test' .local/state/caelestia/notifs.json
echo "PASS notification storage"
timeout 4 qs ipc --pid "$shell_pid" call nexus open
sleep 1
timeout 4 grim nexus.png
if grep -E 'TypeError:|ReferenceError:|Failed to load configuration|is not installed' shell.log; then exit 1; fi
awk '/\/libshayar.*\.so/ {print substr($0,index($0,"/"))}' "/proc/$shell_pid/maps" | sort -u > libraries.txt
awk -v root="$QML_IMPORT_PATH/" 'index($0,root)!=1 {print "Outside stage:",$0; bad=1} END {exit bad || !NR}' libraries.txt
echo "Loaded $(wc -l <libraries.txt) staged libraries"
SESSION
