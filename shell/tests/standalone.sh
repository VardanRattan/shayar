#!/usr/bin/env bash
# Run in a read-only mount namespace with the packaged shell and CLI masked.
set -euo pipefail
repo=$(realpath "$(dirname "$0")/../..")
preview=0
if [[ ${1:-} == --preview ]]; then
    preview=1
    shift
fi
if [[ ${1:-} == --package-root ]]; then
    package=$(realpath -e "${2:?supply the extracted package root}")
    stage=/usr/lib/shayar-shell
else
    stage=$(realpath -e "${1:?supply staged install root}")
fi
args=(--ro-bind / / --dev-bind /dev /dev --proc /proc --unshare-net --unshare-pid --die-with-parent)
if [[ -n ${package:-} ]]; then
    args+=(--overlay-src /usr --overlay-src "$package/usr" --ro-overlay /usr --setenv SHAYAR_PACKAGE_TEST 1)
fi
for dir in /etc/xdg/quickshell/caelestia /usr/lib/qt6/qml/Caelestia /usr/lib/caelestia /usr/lib/python*/site-packages/caelestia; do
    if [[ -d $dir ]]; then args+=(--tmpfs "$dir"); fi
done
if [[ -e /usr/bin/caelestia ]]; then args+=(--ro-bind /dev/null /usr/bin/caelestia); fi
work=$(mktemp -d /tmp/sh.XXXXXX)
args+=(--tmpfs /tmp --bind "$work" "$work")
if [[ $preview == 1 ]]; then
    socket=${WAYLAND_DISPLAY:?Run the preview from a Wayland session}
    [[ $socket == /* ]] || socket="$XDG_RUNTIME_DIR/$socket"
    [[ -S $socket && -z ${package:-} ]]
    mkdir -m700 "$work/run"
    args+=(--ro-bind "$socket" "$work/run/host-display" --setenv SHAYAR_PREVIEW 1)
fi
for path in "$repo" "$stage" "${WESTON_PREFIX:-}" "${NIRI_BIN:-}"; do
    if [[ $path == /tmp/* ]]; then args+=(--ro-bind "$path" "$path"); fi
done
bwrap "${args[@]}" --setenv SHAYAR_TEST_HOME "$work" -- bash "$repo/shell/tests/hyprland.sh" "$stage" standalone
