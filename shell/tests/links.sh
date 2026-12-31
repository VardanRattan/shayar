#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
repo=$(pwd -P)
export HOME
HOME=$(mktemp -d "/tmp/shayar links.XXXXXXXX")
trap 'rm -rf -- "$HOME"' EXIT
export XDG_CONFIG_HOME="$HOME/.config" XDG_RUNTIME_DIR="$HOME/run" PATH="$HOME/bin:$PATH"
mkdir -m700 "$HOME/run" "$HOME/bin"
cat > "$HOME/bin/qs" <<'MOCK'
#!/bin/bash
if [[ "$*" == 'list -a -j' ]]; then
    echo "${FAKE_QS_LIST:-No running instances.}"
else
    echo "$QML_IMPORT_PATH" "$SHAYAR_LIB_DIR" "$@" >"$HOME/args"
fi
MOCK
chmod +x "$HOME/bin/qs"
mkdir -p "$HOME"/{.config/{hypr,quickshell/caelestia,systemd/user},.local/bin}
printf 'original' > "$HOME/.config/hypr/marker"
printf 'original' > "$HOME/.config/quickshell/caelestia/shell.qml"
mkdir -p "$HOME/.config/quickshell/caelestia/daemons"
ln -s "$repo/config/caelestia/overrides/BatteryMonitor.qml" "$HOME/.config/quickshell/caelestia/daemons/BatteryMonitor.qml"
printf 'original' > "$HOME/.local/bin/caelestia"
ln -s missing "$HOME/.config/kitty"
ln -s ../unit "$HOME/.config/systemd/user/shayar-preload.service"
ln -s something "$HOME/.config/unrelated"
bash scripts/link.sh > "$HOME/link.log"
bash scripts/link.sh >> "$HOME/link.log"
[[ $(readlink "$HOME/.config/hypr") == "$repo/config/hypr" ]]
[[ $(readlink "$HOME/.local/bin/caelestia") == "$repo/config/shayar/bin/caelestia" ]]
if [[ -d /etc/xdg/quickshell/caelestia ]]; then
    [[ -L $HOME/.config/quickshell/caelestia && -f $HOME/.config/quickshell/caelestia/shell.qml ]]
    overlays=("$HOME"/.config/shayar-backup/active/overlay.*)
    [[ ${#overlays[@]} == 1 ]]
    overlay="$HOME/.config/quickshell/caelestia"
    for file in modules/lock/{Fetch,NotifDock,NotifGroup}.qml modules/nexus/pages/AboutPage.qml; do
        [[ ! -e /etc/xdg/quickshell/caelestia/$file ]] || cmp "$overlay/$file" <(sed "s/^import Shayar/import Caelestia/" "$repo/config/caelestia/overrides/${file##*/}")
    done
    cmp "$overlay/daemons/BatteryMonitor.qml" <(sed "s/^import Shayar/import Caelestia/" "$repo/shell/daemons/BatteryMonitor.qml")
fi
for file in Fetch NotifDock NotifGroup; do
    [[ $repo/config/caelestia/overrides/$file.qml -ef $repo/shell/modules/lock/$file.qml ]]
done
[[ $repo/config/caelestia/overrides/AboutPage.qml -ef $repo/shell/modules/nexus/pages/AboutPage.qml ]]
[[ $repo/config/caelestia/overrides/BatteryMonitor.qml -ef $repo/shell/daemons/BatteryMonitor.qml ]]
[[ $repo/shell/assets/logo.svg -ef $repo/config/shayar/assets/shayar.svg ]]
stage="$HOME/stage root"
mkdir "$stage"
if bash scripts/link.sh --shell-stage "$stage" >>"$HOME/link.log" 2>&1; then exit 1; fi
bash shell/tests/mock-stage.sh "$stage"
if FAKE_QS_LIST='[{"pid":123}]' bash scripts/link.sh --shell-stage "$stage" >>"$HOME/link.log" 2>&1; then exit 1; fi
unlink "$HOME/.local/bin/shayar-record"
if bash scripts/link.sh --shell-stage "$stage" >>"$HOME/link.log" 2>&1; then exit 1; fi
bash scripts/link.sh >>"$HOME/link.log"
unlink "$HOME/.local/bin/shayar"
bash scripts/link.sh --shell-stage "$stage" >>"$HOME/link.log"
[[ "$HOME/.local/bin/shayar" -ef "$repo/config/shayar/bin/shayar" ]]
bash scripts/link.sh >>"$HOME/link.log"
"$HOME/.local/bin/caelestia" shell -d
[[ $(cat "$HOME/args") == "$stage/usr/lib/qt6/qml $stage/usr/lib/shayar -c caelestia -n -d" ]]
"$HOME/.local/bin/caelestia" shell nexus open
[[ $(cat "$HOME/args") == *" -c caelestia ipc call nexus open" ]]
mv "$stage" "$stage.removed"
if "$HOME/.local/bin/caelestia" shell -d >>"$HOME/link.log" 2>&1; then exit 1; fi
if [[ -f /etc/xdg/quickshell/caelestia/shell.qml ]]; then
    bash scripts/link.sh --shell-overlay >>"$HOME/link.log"
    [[ -f $HOME/.config/quickshell/caelestia/shell.qml ]]
fi
ln -sfnT replacement "$HOME/.config/kitty"
if bash scripts/unlink.sh >> "$HOME/link.log" 2>&1; then exit 1; fi
[[ -L $HOME/.config/hypr && $(readlink "$HOME/.config/kitty") == replacement ]]
if bash scripts/link.sh >> "$HOME/link.log" 2>&1; then exit 1; fi
unlink "$HOME/.config/kitty"
bash scripts/unlink.sh >> "$HOME/link.log"
[[ $(cat "$HOME/.config/hypr/marker") == original ]]
[[ $(cat "$HOME/.config/quickshell/caelestia/shell.qml") == original ]]
[[ $(cat "$HOME/.local/bin/caelestia") == original ]]
grep -q '^import Caelestia' "$HOME/.config/quickshell/caelestia/daemons/BatteryMonitor.qml"
[[ $(readlink "$HOME/.config/kitty") == missing ]]
[[ $(readlink "$HOME/.config/systemd/user/shayar-preload.service") == ../unit ]]
[[ $(readlink "$HOME/.config/unrelated") == something ]]
[[ ! -L $HOME/.local/bin/shayar-menu ]]
bash scripts/unlink.sh >> "$HOME/link.log"
[[ $(cat "$HOME/.config/hypr/marker") == original ]]
mkdir -p "$HOME/.config/shayar-backup/20261227_123456"
mv "$HOME/.config/hypr" "$HOME/.config/shayar-backup/20261227_123456/"
ln -s "$repo/config/hypr" "$HOME/.config/hypr"
bash scripts/unlink.sh >> "$HOME/link.log"
[[ $(cat "$HOME/.config/hypr/marker") == original ]]
echo "PASS link, repeat, conflicting replacement, unlink, legacy restore"
