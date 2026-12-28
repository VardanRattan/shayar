#!/usr/bin/env bash
# Real Matugen and cliphist, disposable data, no live desktop hooks.
set -euo pipefail
repo=$(realpath "$(dirname "$0")/../..")
work=$(mktemp -d /tmp/shayar-commands.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
mkdir -m700 "$work"/{bin,run}
cp -a "$repo/config" "$work/.config"
cd "$work"
mkdir -p .config/shayar-backup/active/links/.config/quickshell
ln -s "$work/stage/etc/xdg/quickshell/shayar" .config/shayar-backup/active/links/.config/quickshell/caelestia
cp "$repo/shell/assets/wallpaper.webp" "example image.webp"
cat >bin/fuzzel <<'FIXTURE'
#!/bin/bash
if [[ -n ${CANCEL:-} ]]; then exit 1; fi
cut -f1
FIXTURE
cat >bin/wl-copy <<'FIXTURE'
#!/bin/bash
cat > "$HOME/copied"
FIXTURE
cat >bin/awww <<'FIXTURE'
#!/bin/bash
case "$1" in
    query) if [[ ! -e ready ]]; then touch ready; exit 1; fi ;;
    --version) echo 'awww 0.12.1' ;;
    img) echo "$2" > displayed ;;
esac
FIXTURE
for program in pkill hyprctl notify-send; do
    printf '#!/bin/bash\necho called >> "$HOME/hooks"\n' > "bin/$program"
done
chmod +x bin/*
# Replace any user extension and privileged display-manager action in the copy.
mv .config/shayar/extensions extensions
mv .config/shayar/bin/shayar-sddm-sync sddm-sync
env -i HOME="$work" PATH="$work/bin:$work/.config/shayar/bin:/usr/bin" LANG=C.UTF-8 \
    XDG_STATE_HOME="$work/state" XDG_RUNTIME_DIR="$work/run" bash -seuo pipefail <<'TEST'
scheme=state/caelestia/scheme.json
wall="$HOME/example image.webp"
shayar --shayar-active
[[ $(caelestia scheme get -nfv) == $'dynamic\nwallpaper\ntonalspot' ]]
caelestia wallpaper -p "$wall" --no-smart >preview
shayar-scheme preview "$wall" >direct-preview
cmp preview direct-preview
jq -e '.name == "dynamic" and .mode == "dark" and (.colours.primary | length == 6)' preview >/dev/null
[[ ! -e hooks && ! -e $scheme ]]
mkdir -p state/caelestia/wallpaper
echo "$wall" > state/caelestia/wallpaper/path.txt
caelestia scheme set -m light --notify
jq -e '.mode == "light"' "$scheme" >/dev/null
[[ $(wc -l <hooks) == 3 ]]
[[ $(jq -r .colours.primary "$scheme") != "$(jq -r .colours.primary preview)" ]]
caelestia scheme set -n shayar -f seed
for variant in vibrant tonalspot expressive fidelity content fruitsalad rainbow neutral monochrome; do
    caelestia scheme set -v "$variant"
    [[ $(caelestia scheme get -nfv) == $'shayar\nseed\n'"$variant" ]]
done
caelestia scheme set -n dynamic -f wallpaper -v tonalspot -m dark
jq -e --slurpfile original preview '. == $original[0]' "$scheme" >/dev/null
before=$(sha256sum hooks "$scheme")
shayar-scheme list | jq -e '.dynamic.wallpaper.primary and .shayar.seed.outline' >/dev/null
caelestia wallpaper -p "$wall" >/dev/null
caelestia wallpaper -p missing 2>/dev/null | jq -e .colours >/dev/null
if caelestia scheme set -v invalid 2>/dev/null; then exit 1; fi
[[ $(sha256sum hooks "$scheme") == "$before" ]]
echo 'PASS previews, two scheme sources, modes, nine variants and isolated hooks'
printf 'fixture content' | cliphist store
CANCEL=true caelestia clipboard
[[ ! -e copied ]]
caelestia clipboard
[[ $(cat copied) == 'fixture content' ]]
caelestia clipboard -d
[[ -z $(cliphist list) ]]
printf 'fixture content' | cliphist store
caelestia clipboard --wipe
[[ -z $(cliphist list) ]]
echo 'PASS clipboard selection, cancellation, deletion and wipe'
# Exercise random selection and the retry on daemon startup without applying a theme.
"$HOME/.config/shayar/scripts/shayar-wallpaper" --skip-theming --random
[[ -s displayed && $(cat displayed) == "$(cat state/caelestia/wallpaper/path.txt)" ]]
echo 'PASS random wallpaper dispatch and daemon retry'

# Distinguish the picker from the wallpaper engine and reject custom input.
cat >bin/fuzzel <<'MENU'
#!/bin/bash
if [[ ${CUSTOM:-} ]]; then
    echo 'unknown|touch unexpected'
else
    awk '/Wallpaper Random/ {print}'
fi
MENU
cat >.config/shayar/scripts/shayar-wallpaper <<'WALL'
#!/bin/bash
printf '%s\n' "$@" > menu-args
WALL
shayar-menu
[[ $(cat menu-args) == --random ]]
if CUSTOM=1 shayar-menu; then exit 1; fi
[[ ! -e unexpected ]]
shayar-wallpaper "$wall"
[[ $(cat menu-args) == "$wall" ]]
caelestia wallpaper -f "$wall" --no-smart
[[ $(cat menu-args) == "$wall" ]]
caelestia wallpaper -r --no-smart
[[ $(cat menu-args) == --random ]]
echo 'PASS menu dispatch, direct wallpaper and custom input rejection'
TEST
