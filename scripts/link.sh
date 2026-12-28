#!/usr/bin/env bash
# Install Shayar links without discarding existing files or symlinks.
set -euo pipefail
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
BACKUP="$HOME/.config/shayar-backup/active"
overlay=.config/quickshell/caelestia
mode=${1:-}
case "$mode:$#" in
    :0) ;;
    --standalone:2|--shell-stage:2|--shell-overlay:1)
        # Switching is an offline operation. A running shell may own the lock.
        [[ -n ${XDG_RUNTIME_DIR:-} && -d $XDG_RUNTIME_DIR && ${XDG_CONFIG_HOME:-$HOME/.config} == "$HOME/.config" ]] || {
            echo "Use a login with XDG_RUNTIME_DIR and the standard ~/.config location." >&2
            exit 1
        }
        [[ $mode == --standalone || $HOME/.local/bin/caelestia -ef $REPO_ROOT/config/shayar/bin/caelestia ]] || {
            echo "Link Shayar before selecting a shell." >&2
            exit 1
        }
        ;;
    *) echo "Usage: $0 [--standalone STAGE_ROOT | --shell-stage STAGE_ROOT | --shell-overlay]" >&2; exit 2 ;;
esac
if [[ $mode == --shell-stage || $mode == --standalone ]]; then
    for helper in shayar-record shayar-scheme; do
        if [[ ! -x $REPO_ROOT/config/shayar/bin/$helper || ( $mode == --shell-stage && ! $HOME/.local/bin/$helper -ef $REPO_ROOT/config/shayar/bin/$helper ) ]]; then
            echo "Missing $helper. Check your checkout and refresh Shayar links." >&2
            exit 1
        fi
    done
    stage=$(realpath -e -- "$2")
    [[ $stage != / && $stage != *:* ]] || exit 1
    "$REPO_ROOT/config/shayar/bin/shayar" --check-shayar-stage "$stage"
    shell_dir=$stage/etc/xdg/quickshell/shayar
    [[ -d $shell_dir ]] || shell_dir=$stage/etc/xdg/quickshell/caelestia
elif [[ $mode == --shell-overlay && ! -f /etc/xdg/quickshell/caelestia/shell.qml ]]; then
    echo "The packaged Caelestia shell is missing." >&2
    exit 1
fi

[[ -n $HOME && $HOME != / && ! $HOME/.config -ef $REPO_ROOT/config ]] || {
    echo "Cannot link over the source directory or an invalid home." >&2
    exit 1
}
# A checkout inside a managed destination would be moved with its own backup.
for item in "$REPO_ROOT/config"/*; do
    target="$HOME/.config/${item##*/}"
    if [[ -d $target && ! -L $target && $REPO_ROOT/ == "$(realpath "$target")/"* ]]; then
        echo "Move this checkout outside $target before linking." >&2
        exit 1
    fi
done
mkdir -p "$HOME/.config"
exec 9<"$HOME/.config"
flock -n 9 || { echo "Another link operation is running." >&2; exit 1; }
if [[ -n $mode ]]; then
    instances=$(qs list -a -j)
    [[ $instances == "No running instances." || $instances == "[]" ]] || {
        echo "Leave the Quickshell session before switching shells." >&2
        exit 1
    }
fi
mkdir -p -m 700 "$BACKUP"
if [[ -e $BACKUP/repo || -L $BACKUP/repo ]]; then
    [[ $(readlink "$BACKUP/repo") == "$REPO_ROOT" ]] || {
        echo "Unlink the previous Shayar checkout first." >&2
        exit 1
    }
else
    ln -sT "$REPO_ROOT" "$BACKUP/repo"
fi

# Keep the original and the expected link separately so repeated installs
# cannot overwrite the first backup, even for dangling symlinks.
install_link() {
    local source=$1 relative=$2 expected=
    local target="$HOME/$relative" saved="$BACKUP/original/$relative" record="$BACKUP/links/$relative"
    mkdir -p "${target%/*}" "${record%/*}"
    if [[ -L $record ]]; then
        expected=$(readlink "$record")
        if [[ -e $target || -L $target ]]; then
            if [[ ! -L $target || $(readlink "$target") != "$expected" ]]; then
                echo "Local replacement at $target, refusing to overwrite it." >&2
                return 1
            fi
            [[ $source != "$expected" ]] || return 0
        fi
    elif [[ -e $target || -L $target ]]; then
        if [[ ! -L $target || $(readlink "$target") != "$source" ]]; then
            mkdir -p "${saved%/*}"
            [[ ! -e $saved && ! -L $saved ]] || { echo "Backup already exists at $saved" >&2; return 1; }
            mv -T -- "$target" "$saved"
            echo "Saved $target to $saved"
        fi
    fi
    if ! ln -sfnT "$source" "$record" || ! ln -sfnT "$source" "$target"; then
        if [[ -n ${expected:-} ]]; then
            ln -sfnT "$expected" "$record"
        elif [[ ! -e $target && ! -L $target && ( -e $saved || -L $saved ) ]]; then
            mv -Tn -- "$saved" "$target"
            [[ ! -L $record ]] || unlink "$record"
        fi
        return 1
    fi
}

if [[ $mode == --shell-stage ]]; then
    # Older checkouts only linked the compatibility command.
    if [[ ! -e $HOME/.local/bin/shayar && ! -L $HOME/.local/bin/shayar ]]; then
        install_link "$REPO_ROOT/config/shayar/bin/shayar" ".local/bin/shayar"
    fi
    install_link "$shell_dir" "$overlay"
    echo "Selected staged Shayar shell for the next login."
    exit 0
fi

if [[ -z $mode || $mode == --standalone ]]; then
    for item in "$REPO_ROOT/config"/*; do
        [[ -e $item ]] || continue
        install_link "$item" ".config/${item##*/}"
    done
    for item in "$REPO_ROOT/config/shayar/bin"/*; do
        [[ -e $item ]] || continue
        install_link "$item" ".local/bin/${item##*/}"
    done
    for item in "$REPO_ROOT/config/shayar/systemd"/*; do
        [[ -e $item ]] || continue
        install_link "$item" ".config/systemd/user/${item##*/}"
    done

    if [[ $mode == --standalone ]]; then
        install_link "$shell_dir" "$overlay"
        echo "Linked standalone Shayar for the next login."
        exit 0
    fi

    # A routine dotfile sync must preserve explicit opt-in.
    if [[ -L $BACKUP/links/$overlay && $(readlink "$BACKUP/links/$overlay") == */etc/xdg/quickshell/@(caelestia|shayar) ]]; then
        echo "Preserving staged shell selection."
        exit 0
    fi
fi

# Split only directories that contain overrides. Other directories stay linked
# as a whole so new files from the package are visible after upgrades.
upstream=/etc/xdg/quickshell/caelestia
if [[ -f $upstream/shell.qml ]]; then
    CAEL_DIR=$(mktemp -d "$BACKUP/overlay.XXXXXXXX")
    overrides="$REPO_ROOT/config/caelestia/overrides"
    for branch in . assets daemons modules modules/lock modules/nexus modules/nexus/pages; do
        [[ -d $upstream/$branch ]] || continue
        mkdir -p "$CAEL_DIR/$branch"
        for entry in "$upstream/$branch"/*; do
            [[ -e $entry ]] || continue
            name=${entry##*/}
            dest="$CAEL_DIR/$branch/$name"
            case "$branch/$name" in
                ./assets|./daemons|./modules|modules/lock|modules/nexus|modules/nexus/pages)
                    continue ;;
                assets/logo.svg)
                    entry="$REPO_ROOT/config/shayar/assets/shayar.svg" ;;
                daemons/BatteryMonitor.qml|modules/lock/*.qml|modules/nexus/pages/*.qml)
                    if [[ -f $overrides/$name ]]; then
                        sed "s/^import Shayar/import Caelestia/" "$overrides/$name" > "$dest"
                        continue
                    fi ;;
            esac
            ln -sT "$entry" "$dest"
        done
    done

    record="$BACKUP/links/$overlay"
    if [[ -L $record && $(readlink "$record") == "$BACKUP"/overlay.* ]] && diff -qr --no-dereference "$CAEL_DIR" "$(readlink "$record")" >/dev/null; then
        # Only this invocation's unused, freshly generated tree is disposable.
        rm -rf -- "$CAEL_DIR"
        CAEL_DIR=$(readlink "$record")
    fi
    install_link "$CAEL_DIR" "$overlay"
fi
echo "Shayar linked. Rollback data in $BACKUP"
