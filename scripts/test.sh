#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# The generator also writes GTK and Hyprland settings. Keep all writes private.
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export XDG_CONFIG_HOME="$scratch/config"
export TOKENS_FILE="$ROOT/config/shayar/themes/design-tokens.json"
export OUT_DIR="$XDG_CONFIG_HOME/shayar/themes"
mkdir -p "$XDG_CONFIG_HOME"/{gtk-3.0,gtk-4.0,hypr,fastfetch}
cp config/fastfetch/config.jsonc "$XDG_CONFIG_HOME/fastfetch/"

PASS=0
FAIL=0
SKIP=0

pass()  { echo "  PASS  $1"; PASS=$((PASS + 1)); }
fail()  { echo "  FAIL  $1"; FAIL=$((FAIL + 1)); }
skip()  { echo "  SKIP  $1"; SKIP=$((SKIP + 1)); }

check() {
    local name="$1"
    shift
    local tmp_log
    tmp_log=$(mktemp)
    if "$@" >"$tmp_log" 2>&1; then
        pass "$name"
        rm -f "$tmp_log"
    else
        fail "$name"
        echo "=========================================" >&2
        echo "ERROR in: $name" >&2
        cat "$tmp_log" >&2
        echo "=========================================" >&2
        rm -f "$tmp_log"
    fi
}

echo "=== Shayar Smoke Tests ==="
echo ""

# ------------------------------------------------------------------
echo "--- JSON validity ---"
# ------------------------------------------------------------------
for f in config/shayar/themes/design-tokens.json config/shayar/themes/shayar.json config/shayar/version.json config/caelestia/shell.json; do
    check "$f" jq -e . "$f"
done

# ------------------------------------------------------------------
echo "--- Syntax checks ---"
# ------------------------------------------------------------------
for f in config/shayar/scripts/* config/shayar/themes/glass/theme.sh config/shayar/bin/* config/shayar/library.sh; do
    if [ -f "$f" ]; then
        shebang=$(head -1 "$f")
        case "$shebang" in
            *python*) check "python syntax: $f" python3 -c "import ast; ast.parse(open('$f').read())" ;;
            *)        
                check "bash syntax: $f" bash -n "$f"
                if command -v shellcheck &>/dev/null; then
                    # We use -S error to only fail on severe issues for now, since it's an existing codebase
                    check "shellcheck: $f" shellcheck -S error "$f"
                fi
                ;;
        esac
    fi
done

if command -v luac &>/dev/null; then
    while IFS= read -r -d '' f; do
        check "lua syntax: $f" luac -p "$f"
    done < <(find config/hypr/ -name "*.lua" -print0)
else
    skip "luac not found"
fi

echo "--- Token generation ---"
# ------------------------------------------------------------------
check "shayar-design-tokens generate" config/shayar/scripts/shayar-design-tokens generate

# Verify all expected output files exist
for f in design-tokens.css design-tokens.lua design-tokens.env design-tokens-hyprlock.conf design-tokens-kitty.conf design-tokens-gtk.ini shayar.json quickshell-tokens.json fastfetch.jsonc; do
    check "generated: $f" test -s "$OUT_DIR/$f"
done
check "Hyprland token sync" cmp "$OUT_DIR/design-tokens.lua" "$XDG_CONFIG_HOME/hypr/design-tokens.lua"
check "Tracked token files match the source" env OUT_DIR="$ROOT/config/shayar/themes" config/shayar/scripts/shayar-design-tokens verify
check "Tracked GTK settings" cmp "$OUT_DIR/design-tokens-gtk.ini" config/shayar/themes/design-tokens-gtk.ini
check "Tracked Hyprland tokens" cmp "$OUT_DIR/design-tokens.lua" config/hypr/design-tokens.lua
for gtk in gtk-3.0 gtk-4.0; do
    check "$gtk token sync" cmp "$OUT_DIR/design-tokens-gtk.ini" "$XDG_CONFIG_HOME/$gtk/settings.ini"
done

# ------------------------------------------------------------------
echo "--- Color consistency ---"
# ------------------------------------------------------------------
# Matugen writes both sets of runtime colours when a wallpaper is selected.
if [ -f config/hypr/colors.lua ] && [ -f config/shayar/colors/primary ]; then
    MISMATCH=0
    declare -A col_map=( ["primary"]="primary" ["secondary"]="secondary" ["onsurface"]="on_surface" ["onprimary"]="on_primary" )
    for f_col in "${!col_map[@]}"; do
        token="${col_map[$f_col]}"
        lua_val=$(sed -n "s/^$token = \"rgba(\\([a-fA-F0-9]\\{6\\}\\)ff)\"$/#\\1/p" config/hypr/colors.lua)
        file_val=$(cat "config/shayar/colors/$f_col" 2>/dev/null || echo "")
        if [[ -z $lua_val || ${file_val,,} != "${lua_val,,}" ]]; then
            echo "  COLOR MISMATCH: $f_col (token $token) lua=$lua_val file=$file_val" >&2
            MISMATCH=$((MISMATCH + 1))
        fi
    done
    if [ "$MISMATCH" -eq 0 ]; then
        pass "Hyprland and Shayar runtime colors match"
    else
        fail "$MISMATCH color mismatches between Hyprland and Shayar"
    fi
else
    skip "color consistency check (missing source files)"
fi

# ------------------------------------------------------------------
echo "--- Reference integrity ---"
# ------------------------------------------------------------------
check "caelestia shell config exists" test -f config/caelestia/shell.json
check "caelestia scheme template exists" test -f config/matugen/templates/caelestia-scheme.json
check "Shayar CLI exists" test -x config/shayar/bin/shayar
check "legacy CLI alias" test config/shayar/bin/caelestia -ef config/shayar/bin/shayar
check "shayar-power script exists" test -f config/shayar/bin/shayar-power
check "shayar-power-toggle script exists" test -f config/shayar/bin/shayar-power-toggle
check "shayar-calendar-toggle script exists" test -f config/shayar/bin/shayar-calendar-toggle
check "shayar-net-toggle script exists" test -f config/shayar/bin/shayar-net-toggle
check "shayar-bt-toggle script exists" test -f config/shayar/bin/shayar-bt-toggle
check "shayar-vol-toggle script exists" test -f config/shayar/bin/shayar-vol-toggle

# Keybinding Lua has no duplicate binds
if [ -f config/hypr/conf/keybindings/default.lua ]; then
    DUPES=$(grep -c 'mouse:272\|mouse:273' config/hypr/conf/keybindings/default.lua || true)
    if [ "$DUPES" -le 2 ]; then
        pass "no duplicate mouse bindings"
    else
        fail "duplicate mouse bindings found ($DUPES)"
    fi
fi

# ------------------------------------------------------------------
echo "--- Extension hooks ---"
# ------------------------------------------------------------------
if [ -f config/shayar/library.sh ]; then
    check "library.sh has run_extensions" grep -q "run_extensions()" config/shayar/library.sh
    check "library.sh has config_path" grep -q "config_path()" config/shayar/library.sh
fi
for hook in wallpaper-change matugen-complete theme-switch autostart post-reload; do
    FOUND=$(grep -rl "run_extensions \"$hook\"" config/shayar/ config/hypr/ 2>/dev/null || true)
    if [ -n "$FOUND" ]; then
        pass "hook '$hook' found in: $FOUND"
    else
        fail "hook '$hook' not wired to any script"
    fi
done

# ------------------------------------------------------------------
echo "--- Hyprland Lua module integrity ---"
check "Hyprland entry point" test -f config/hypr/hyprland.lua
while read -r module; do
    check "Hyprland module $module" test -f "config/hypr/${module//.//}.lua"
done < <(awk -F '"' '/^require\("/ {print $2}' config/hypr/hyprland.lua)

echo "--- Desktop startup and rollback ---"
check "Shayar native and QML names" python3 - <<'PYTEST'
from pathlib import Path

for path in Path("shell").rglob("*"):
    if {"tests", "3rdparty"}.intersection(path.parts) or path.suffix == ".md":
        continue
    if "caelestia" in path.name.casefold() or (
        path.is_file() and b"caelestia" in path.read_bytes().lower()
    ):
        raise SystemExit(f"Legacy name in {path}")
PYTEST
check "safe links, shell selection and rollback" bash shell/tests/links.sh
check "preload selection and ELF ranges" python3 shell/tests/preload.py
for script in scripts/*.sh shell/tests/*.sh; do
    check "bash syntax: $script" bash -n "$script"
done
if command -v qs >/dev/null; then
    check "service state and retry regressions" python3 shell/tests/services.py
else
    skip "service regression tests require Quickshell"
fi
check "login theme and CLI regressions" python3 shell/tests/login_theme.py

for helper in shayar-record shayar-scheme; do
    check "standalone helper: $helper" test -x "config/shayar/bin/$helper"
done
if command -v matugen >/dev/null && command -v cliphist >/dev/null; then
    check "standalone palette, clipboard and wallpaper commands" bash shell/tests/commands.sh
else
    skip "standalone command tests require matugen and cliphist"
fi
if command -v git >/dev/null && command -v bsdtar >/dev/null; then
    check "package contents and bootstrap" bash shell/tests/package.sh
else
    skip "package fixture requires git and bsdtar"
fi

if command -v qmake6 >/dev/null 2>&1 && qtbin=$(qmake6 -query QT_INSTALL_BINS) && [[ -x $qtbin/qmlformat ]]; then
    check "QML syntax" bash -c 'find shell -name "*.qml" -type f -print0 | xargs -0 "$1" >/dev/null' _ "$qtbin/qmlformat"
else
    skip "QML syntax requires Qt 6 qmlformat"
fi

echo "--- QML IPC references ---"
# ------------------------------------------------------------------
IPC_CALLS=$(grep -rhoE 'qs -c caelestia ipc call [a-zA-Z0-9_-]+ [a-zA-Z0-9_-]+' config/shayar/{bin,scripts} config/hypr | cut -d' ' -f6- | sort -u || true)

if [ -n "$IPC_CALLS" ]; then
    while read -r target method; do
        target_found=$(grep -rl --include='*.qml' "target: \"$target\"" shell/daemons shell/modules shell/services || true)

        if [ -n "$target_found" ]; then
            pass "QML IPC target '$target' exists"
            method_found=0
            for qml_file in $target_found; do
                if grep -Eq "function $method[[:space:]]*\\(" "$qml_file"; then
                    method_found=1
                    break
                fi
            done
            if [ "$method_found" -eq 1 ]; then
                pass "QML IPC method '$target.$method' exists"
            else
                fail "QML IPC method '$target.$method' is missing in $target_found"
            fi
        else
            fail "QML IPC target '$target' used in scripts but missing in QML"
        fi
    done <<< "$IPC_CALLS"
else
    skip "No qs ipc calls found in bin scripts"
fi

# ------------------------------------------------------------------
echo ""
echo "=== Results: $PASS passed, $FAIL failed, $SKIP skipped ==="
exit $((FAIL > 0 ? 1 : 0))
