#!/usr/bin/env bash
# Exercise the packaging function locally without fetching sources, sudo or pacman.
set -euo pipefail
repo=$(realpath "$(dirname "$0")/../..")
work=$(mktemp -d "/tmp/shayar-package.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/home" XDG_DATA_HOME="$work/home/data" XDG_CONFIG_HOME="$work/home/.config"
export XDG_RUNTIME_DIR="$work/run" PATH="$work/bin:$PATH"
mkdir -m700 "$work/run" "$work/bin"
printf '#!/bin/bash\necho "No running instances."\n' > "$work/bin/qs"
chmod +x "$work/bin/qs"
stage=${1:-$work/stage}
if [[ $# == 0 ]]; then bash "$repo/shell/tests/mock-stage.sh" "$stage"; else stage=$(realpath -e "$stage"); fi
srcdir="$work/src"
pkgdir="$work/pkg"
mkdir -p "$srcdir/shayar/scripts" "$HOME"
cp -a "$repo"/{config,LICENSE,version,.gitignore} "$srcdir/shayar/"
cp -a "$repo"/scripts/{link,unlink}.sh "$srcdir/shayar/scripts/"
cp -a "$repo/shell" "$srcdir/shayar/"
cd "$srcdir/shayar"
# The package uses git archive, exactly as it would for a fresh VCS source.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY
git init -q
git add config scripts LICENSE version shell
git -c user.name=Fixture -c user.email=test@localhost -c commit.gpgsign=false commit -qm fixture
touch config/private-test-file
source "$repo/aur/PKGBUILD"
package
share="$pkgdir/usr/share/shayar"
[[ ! -e $share/.git && ! -e $share/config/private-test-file && -x $share/config/shayar/bin/shayar-record ]]
for file in "$share"/config/caelestia/overrides/*.qml; do
    [[ -L $file && -f $file ]]
done
[[ -L $share/config/gtk-3.0/settings.ini && -f $share/config/gtk-3.0/settings.ini ]]
sed "s|/usr/share/shayar|$share|g; s|/usr/lib/shayar-shell|$stage|g" "$pkgdir/usr/bin/shayar-install" >"$work/install"
mkdir -p "$HOME/.config/shayar"
touch "$HOME/.config/shayar/marker"
bash "$work/install"
root="$XDG_DATA_HOME/shayar/dotfiles"
[[ -L $HOME/.config/shayar && $HOME/.config/shayar -ef $root/config/shayar ]]
[[ -x $HOME/.local/bin/shayar-record && -x $HOME/.local/bin/shayar-scheme ]]
[[ $(readlink "$HOME/.config/quickshell/caelestia") == "$stage/etc/xdg/quickshell/shayar" ]]
"$HOME/.local/bin/caelestia" --shayar-active
if bash "$work/install"; then exit 1; fi
bash "$root/scripts/unlink.sh"
[[ -f $HOME/.config/shayar/marker && ! -L $HOME/.config/shayar ]]
# Reproduce the old bootstrap layout. It must fail before moving the source.
cp -a "$share/." "$HOME/.config/shayar/"
if bash "$HOME/.config/shayar/scripts/link.sh"; then exit 1; fi
[[ -f $HOME/.config/shayar/marker && -x $HOME/.config/shayar/scripts/link.sh ]]
echo "PASS isolated package, bootstrap, rollback and nested checkout guard"
