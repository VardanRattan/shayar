# Project map

Start with [the README](README.md) for setup. This page maps common tasks to the code that implements them.

| Task | Start here |
|---|---|
| Change the shell or a drawer | [shell/](shell/) for QML and native plugins. [shell.json](config/caelestia/shell.json) for runtime settings. |
| Change a shortcut | [Keybindings](config/hypr/conf/keybindings/default.lua) or [a personal override](config/shayar/docs/overrides.md). |
| Change an app or wallpaper folder | [shayar.conf](config/shayar/settings/shayar.conf) and the wrappers in the same directory. |
| Change typography, spacing or theme names | [Design tokens](config/shayar/themes/design-tokens.json) and [compiler](config/shayar/scripts/design_tokens.py). |
| Follow a wallpaper change | [Wallpaper script](config/shayar/scripts/shayar-wallpaper), [Matugen config](config/matugen/config.toml) and [templates](config/matugen/templates/). |
| Add a desktop command | [config/shayar/bin/](config/shayar/bin/) for PATH entry points. [config/shayar/scripts/](config/shayar/scripts/) for internal helpers. |
| Add a startup action | [Hyprland startup](config/hypr/conf/autostart.lua) or [Shayar listeners](config/shayar/listeners.sh). |
| Change installation or rollback | [Installer](scripts/install.sh), [linker](scripts/link.sh), [rollback](scripts/unlink.sh) and [package recipes](aur/). |
| Reproduce a regression | [Smoke suite](scripts/test.sh) or [isolated shell tests](shell/tests/). Service behavior is covered by [services.py](shell/tests/services.py). |
| Change the login screen | [SDDM QML and metadata](config/shayar/sddm/), [configuration generator](config/shayar/scripts/login_theme.py) and [installer/preview entry point](config/shayar/bin/shayar-login-install). |
| Change settings navigation | [PageRegistry](shell/modules/nexus/PageRegistry.qml) holds stable page keys. Use `indexFor()` when opening a page. |

## Session startup

[hyprland.lua](config/hypr/hyprland.lua) loads functions, monitors, input, gestures, startup, colors, tokens and the modules in `conf/`. It loads `custom.lua` last. [functions.lua](config/hypr/functions.lua) resolves personal Lua variants before the shipped defaults.

On `hyprland.start`, Hyprland starts the wallpaper daemon, Quickshell, idle handling, the clipboard watcher and background helpers. [shayar-autostart](config/shayar/scripts/shayar-autostart) checks wallpaper and palette caches before rebuilding them. [hypridle.conf](config/hypr/hypridle.conf) owns idle timeouts and requests a shell lock.

## Shell selection

The [Shayar CLI](config/shayar/bin/shayar) reads the selection recorded by `scripts/link.sh`. A standalone release supplies its own QML and Qt plugins. The packaged overlay converts the imports in the files linked in [config/caelestia/overrides/](config/caelestia/overrides/) when selected. Rebuild a stage after editing the source. Live QML iteration currently also updates the selected stage. A clean rebuild is required before releasing those changes. SDDM has separate greeter files.

Both modes keep the `caelestia` IPC name. For example, `qs -c caelestia ipc call drawers toggle dashboard` opens or closes the dashboard. See the [shell guide](shell/README.md) for supported commands and release management.

## Themes

- `design-tokens.json` defines Shayar’s static defaults. The compiler generates the component formats and copies Lua tokens into Hyprland. Regenerate after editing the source. See [the contributor instructions](CONTRIBUTING.md#design-tokens).
- `shayar-wallpaper` selects an image. The wallpaper script updates awww, invokes Matugen and writes shell state under `~/.local/state/caelestia/`. The shell watches this state.
- [Glass](config/shayar/themes/glass/theme.sh) applies the files listed in its [manifest](config/shayar/themes/glass/themed.lst) and runs the theme-switch extension hook.
- The fork has its own native settings and QML defaults. [The roadmap](plan.md) tracks the remaining work to connect those to Shayar’s tokens.

## Extensions

[The shared library](config/shayar/library.sh) calls enabled extensions. See [available extensions](config/shayar/extensions/available/) for examples. The smoke suite checks the wallpaper, Matugen, theme, startup and reload hooks.
