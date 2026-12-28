#!/usr/bin/env bash
# Restore only destinations installed by this checkout.
set -euo pipefail
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
parent="$HOME/.config/shayar-backup"
active="$parent/active"
[[ -d $HOME/.config ]] || exit 0
exec 9<"$HOME/.config"
flock -n 9 || { echo "Another link operation is running." >&2; exit 1; }
shopt -s nullglob

# Older installs only saved top-level configs in a timestamped directory.
# Never select an arbitrary directory or overwrite a later local replacement.
if [[ ! -d $active ]]; then
    backups=("$parent"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9][0-9][0-9])
    for item in "$REPO_ROOT"/config/* "$REPO_ROOT"/config/shayar/{bin,systemd}/*; do
        case "${item%/*}" in
            */shayar/bin) target="$HOME/.local/bin/${item##*/}" ;;
            */shayar/systemd) target="$HOME/.config/systemd/user/${item##*/}" ;;
            *) target="$HOME/.config/${item##*/}" ;;
        esac
        [[ -L $target && $(readlink "$target") == "$item" ]] || continue
        unlink "$target"
        if [[ ${target%/*} == "$HOME/.config" && ${#backups[@]} -gt 0 ]]; then
            saved="${backups[-1]}/${item##*/}"
            if [[ -e $saved || -L $saved ]]; then
                mv -Tn -- "$saved" "$target"
            fi
        fi
    done
    echo "Checked legacy links. Any unmanaged overlay and remaining backups were preserved."
    exit 0
fi

[[ -L $active/repo && $(readlink "$active/repo") == "$REPO_ROOT" ]] || {
    echo "The active backup belongs to a different checkout." >&2
    exit 1
}
records=("$active/links"/{.config,.config/systemd/user,.config/quickshell,.local/bin}/*)
# Check all destinations before modifying any of them.
for record in "${records[@]}"; do
    [[ -L $record ]] || continue
    relative=${record#"$active/links/"}
    target="$HOME/$relative"
    if [[ -e $target || -L $target ]]; then
        if [[ ! -L $target || $(readlink "$target") != "$(readlink "$record")" ]]; then
            echo "Local replacement at $target. Rollback stopped before making changes." >&2
            exit 1
        fi
    fi
done

for record in "${records[@]}"; do
    [[ -L $record ]] || continue
    relative=${record#"$active/links/"}
    target="$HOME/$relative"
    saved="$active/original/$relative"
    if [[ -L $target && $(readlink "$target") == "$(readlink "$record")" ]]; then
        unlink "$target"
    fi
    if [[ -e $saved || -L $saved ]]; then
        mkdir -p "${target%/*}"
        mv -Tn -- "$saved" "$target"
        [[ ! -e $saved && ! -L $saved ]] || { echo "Could not restore $target" >&2; exit 1; }
        # Older overlays linked directly to the fork. Translate only those
        # links when restoring them to the packaged shell's QML namespace.
        if [[ $relative == .config/quickshell/caelestia && -d $target && ! -L $target ]]; then
            for file in "$target"/{daemons,modules/lock,modules/nexus/pages}/*.qml; do
                [[ -L $file && $(readlink "$file") == "$REPO_ROOT/config/caelestia/overrides/${file##*/}" ]] || continue
                tmp=$(mktemp "${file%/*}/.shayar.XXXXXXXX")
                sed 's/^import Shayar/import Caelestia/' "$file" > "$tmp"
                mv -T -- "$tmp" "$file"
            done
        fi
        echo "Restored $target"
    fi
    unlink "$record"
done
# Keep generated overlay revisions in case they contain hand edits.
archive=$(mktemp -d "$parent/restored.XXXXXXXX")
mv -T "$active" "$archive"
echo "Shayar unlinked. Previous overlay files retained in $archive."
