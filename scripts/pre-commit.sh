#!/usr/bin/env bash
# Shayar pre-commit hook: ensure generated token files stay in sync with
# design-tokens.json. Install from the checkout with:
#   ln -s "$(git rev-parse --show-toplevel)/scripts/pre-commit.sh" .git/hooks/pre-commit
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
XDG_CONFIG_HOME="$ROOT/config" \
TOKENS_FILE="$ROOT/config/shayar/themes/design-tokens.json" \
OUT_DIR="$ROOT/config/shayar/themes" \
bash "$ROOT/config/shayar/scripts/shayar-design-tokens" verify || {
    echo "commit blocked: design-tokens drifted — see CONTRIBUTING.md for regeneration"
    exit 1
}
