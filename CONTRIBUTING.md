# Contributing to Shayar

Branch from `dev` and target `dev` with your pull request. Describe the change, how you tested it and any limitations. Include a screenshot for visual changes. Keep machine-specific settings, logs and backups out of commits.

```bash
git switch -c fix/my-change origin/dev
bash scripts/test.sh
```

The [project map](MAP.md) points to the implementation. For a shell change, follow the [standalone test guide](shell/README.md#standalone-validation). A private test session lets you exercise drawer, lock and rollback behavior without touching your desktop.

## Design tokens

Edit `config/shayar/themes/design-tokens.json`. Use existing tokens for visual values. The following commands regenerate the tracked files from the checkout, including the Hyprland copy. Run them in a separate checkout if your desktop uses the same directory.

```bash
export XDG_CONFIG_HOME="$PWD/config"
export TOKENS_FILE="$PWD/config/shayar/themes/design-tokens.json"
export OUT_DIR="$PWD/config/shayar/themes"
config/shayar/scripts/shayar-design-tokens generate
config/shayar/scripts/shayar-design-tokens verify
```

Commit the source and generated changes together. The `--with-colors` option invokes Matugen using the current wallpaper or palette. Leave it out for a reproducible contribution.

To check token drift before committing, optionally link `scripts/pre-commit.sh` to `.git/hooks/pre-commit` if that path is unused.

## Tests

The smoke suite needs Bash, Python 3 and jq. Git and bsdtar enable the packaging fixture. Install Lua, ShellCheck and Qt 6 qmlformat for syntax checks. Matugen and cliphist enable the wallpaper and clipboard tests. CI runs the same suite on Arch and reports optional skips.

Use `python3 shell/tests/recorder.py` for recording changes. It uses a fake recorder and the real `gsr-cli`. Report any real hardware tests separately.

For native changes, rebuild the staged shell. Check formatting on the QML files you touched with `"$(qmake6 -query QT_INSTALL_BINS)/qmlformat" path/to/file.qml | diff -u path/to/file.qml -`. For QML changes, test the affected drawer and its close/reopen behavior. Preserve existing IPC names and verify both shell modes when changing the bridge.

For service changes, `shell/tests/services.py` exercises delayed work, credential preservation, wallpaper retry and settings routing using fake command results. `shell/tests/login_theme.py` checks palette generation and preview preparation without sudo. Both run through the smoke suite.

## Pull requests

- Keep behavior changes focused. Include a regression check when practical.
- Use quoted shell variables and clear error handling. Put desktop entry points in `config/shayar/bin/` and tests next to the code they exercise.
- Keep new Hyprland behavior in the relevant Lua module. Check local overrides before changing the loader.
- Check `git diff --check` and review the files you’re about to commit. Never include raw traces that expose private paths, credentials or clipboard contents.

Maintainers prepare releases from a clean `dev` checkout with `scripts/release.sh`. It switches branches, creates a release commit on `master` and tags it locally.
