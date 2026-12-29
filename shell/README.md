# Shayar Shell

Local source fork of [Caelestia Shell v2.6.0](https://github.com/caelestia-dots/shell/tree/e357dfb27efd6fdc1313cf6f39e6003df4429a3b) by Caelestia Dots, under [GPL-3.0-only](LICENSE). The import includes the runtime, Qt plugins, build files and formatting settings. See the bundled licenses for [Google Sans Flex](assets/google-sans-flex/LICENSE) and [rgbcx](plugin/3rdparty/rgbcx/LICENSE).

## Nested measurements

Each cell shows median CPU percentage of one core and proportional memory in MiB for Quickshell across three five-minute runs per shell. Idle used the earlier build. Dashboard and simulated playback used the renamed build with the profile fix.

| Scenario | Packaged overlay | Shayar fork |
| --- | ---: | ---: |
| Idle | 0.09% / 392.89 | 0.09% / 375.11 |
| Dashboard | 3.273% / 408.71 | 2.690% / 397.63 |
| Simulated playback | 16.383% / 391.72 | 15.916% / 404.19 |

All 12 follow-up runs completed on AC with the battery reporting “Not charging”. Playback used a private PipeWire graph. The fork used less median CPU in both scenarios. Median memory fell by 11.08 MiB on the dashboard and rose by 12.47 MiB during playback.

The first renamed build ignored `SHAYAR_PROFILE` in native configuration, state and image cache paths. It loaded defaults and crashed during dashboard sampling. The corrected build reads the selected profile. The nested test checks the configured background flag and resource update interval against the active profile.

## Shayar integration

- Pin the build metadata to the upstream base and identify Shayar as distributor. Direct crash reports to Shayar.
- Use Shayar's logo, Nexus About page and lock screen Fetch, NotifDock and NotifGroup. The sidebar keeps its own notification components.
- Port BatteryMonitor with the 2.6 warning model. Hyprland owns initial profile application. UPower changes trigger the Shayar helper. Recheck battery state before a pending shutdown. The current Shayar configuration disables this action with a zero threshold.
- The desktop profile hides weather. The dashboard can still load its weather tab when enabled. The lock screen shows notification senders without message text.

Standalone Shayar uses the Shayar QML modules, native libraries and CLI. The compatibility bridge selects the existing profile for IPC, shortcuts, configuration and state. The old CLI name is an alias. The packaged recovery overlay converts five shared QML files to the upstream imports when linked. SDDM has its own greeter.

The fork runs `shayar-scheme`, `shayar-wallpaper` and `shayar-record` directly. The compatibility bridge handles older CLI calls and the existing IPC name. The source logo is `config/shayar/assets/shayar.svg`. CMake installs a regular copy into each release so the stage works independently of the checkout.

## Build and stage on Arch

Run from the Shayar repository root. See [native runtime and build dependencies](../aur/shayar-shell-git/PKGBUILD) and [desktop tools](../aur/PKGBUILD). The source build needs CMake, Ninja, a C++20 compiler and Qt 6 ShaderTools. Keep the staged root separate because installation paths overlap the system package.

From the source checkout, run `bash scripts/install.sh --stage-shell`. This mode only builds, installs to a new private release directory and validates it. It needs qmake6, qmlformat, ldd and the build dependencies above. Use `CMAKE_BUILD_PARALLEL_LEVEL=1` on memory-constrained machines. The last line prints the absolute stage path below `${XDG_DATA_HOME:-$HOME/.local/share}/shayar/shells/`. Use that path as `$stage` below. Rebuild after ABI changes or source updates.

The installer checks the expected plugin files, parses staged QML and checks library resolution. The entry point is `$stage/etc/xdg/quickshell/shayar/shell.qml`. A release stays inactive until explicitly selected.

For upstream fixes, compare the relevant paths against the pinned commit in a separate checkout. Port individual fixes and rerun the checks. Keep local edits in this directory when updating the base.

## Isolated session test

After staging, run `bash shell/tests/headless.sh "$stage"` from the repository root. Test-only tools are Sway with wlroots, dbus-run-session, grim and notify-send. The test needs permission to create local sockets. For a locally unpacked Sway, put its bin directory on PATH and supply its library directory in `SWAY_LIBDIR`.

The test uses a private home, runtime directory, session bus and headless Wayland output. It disables system bus access, uses software rendering and stubs the Shayar CLI and hardware helpers. It checks drawer transitions through the session PID, sends a notification, verifies persistence, opens Nexus and checks loaded Shayar library paths in procfs. The printed temporary directory contains logs, library paths and dashboard and Nexus screenshots. Review the screenshots separately.

Expect missing Hyprland protocols, hardware services, PipeWire, GPU buffers, profile photo and wallpaper scheme in this environment. Test shortcuts, focus across outputs, real audio, power, authentication and suspend separately on Hyprland.

### Nested Hyprland

Use `bash shell/tests/hyprland.sh "$stage"` with Weston, Niri, Hyprland with Lua, PipeWire, jq, Python with dbus and GObject bindings, UPower interface XML, notify-send and the packaged shell available. Set `WESTON_PREFIX` and `NIRI_BIN` for unpacked test binaries. The tests use private Wayland sockets, two private D-Bus buses, a temporary checkout of the configuration and a PipeWire null sink. Results stay under the printed temporary directory.

- The default test verifies selection, single-instance launch, global dashboard dispatch, lock shortcut registration, drawer IPC, notifications, simulated brightness and power events, library paths and packaged rollback.
- Append `hotplug` to add and remove a virtual monitor in both shells. The fork must survive three cycles and accept drawer commands after each one. The packaged comparison logs any remaining errors.
- Append `bench-check` for a short sampler test. The `bench-idle`, `bench-dashboard` and `bench-media` modes each take about 32 minutes. The media mode uses a mock MPRIS player and checks for a capture stream on the private PipeWire graph. Use `bench-media-check` for a short trial. They alternate three pairs of five-minute runs and stop on battery discharge.
- Run `python shell/tests/recorder.py` separately with gsr-cli and Quickshell available. Its private PATH contains a fake recorder and simulated monitor data. No screen capture occurs.
- Run `bash scripts/test.sh` for smoke checks including isolated links, rollback, prefetch and token generation. The packaging fixture requires git and bsdtar.

### Standalone validation

Use `bash shell/tests/standalone.sh "$stage"` with the nested test dependencies and Bubblewrap. It masks the system CLI, Python module, shell files, Qt plugins and version helper, and disables network access. Only the fork runs. The test links a clean temporary home, exercises scheme generation, startup, drawer commands, simulated devices and repeated output teardown, then confirms the compositor and shell agree on lock state. It ends the private locked session without entering credentials. Do not run this sequence on the live desktop.

Use `bash shell/tests/lean.sh "$stage"` to test hidden notification timers, session-only history, popup expiry, network event bursts, weather error handling and the audio capture lifecycle with artificial inputs. The media check uses dbus-send, a private MPRIS player and pw-dump on the private PipeWire graph. It logs which dashboard and settings components load. Its extra IPC handlers are added only to a temporary copy. See the [lean audit](../docs/lean-audit.md).

For an extracted pair of Arch packages, use `bash shell/tests/standalone.sh --package-root "$root"`, where `$root/usr` contains both packages. This mode uses a read-only overlay of the extracted files and runs the packaged bootstrap. The test still uses the host's other libraries. A clean Arch VM and real hardware remain separate checks.

`bash shell/tests/commands.sh` uses Matugen and a disposable cliphist database. Desktop hooks, the clipboard destination, picker and wallpaper daemon are simulated.

## Session selection and rollback

Use an offline TTY login as the desktop user with the standard `~/.config` location and `XDG_RUNTIME_DIR` available. Leave the graphical session first. Selection refuses to run while any Quickshell instance is listed. Keep `~/.local/bin` first on PATH.

- **Source checkout** — Build with `bash scripts/install.sh --stage-shell` and keep the release directory in place. From the checkout, `bash scripts/link.sh --standalone "$stage"` links the full dotfiles set and selects that release for the next login. No upstream shell or CLI package is required.
- **Arch packages** — Build `aur/shayar-shell-git` and then `aur` from a revision containing the fork. The VCS recipes fetch the Git remote. Install both packages and run `shayar-install` from a TTY. The shell lives under `/usr/lib/shayar-shell`. The bootstrap copies the runtime config to `${XDG_DATA_HOME:-$HOME/.local/share}/shayar/dotfiles` and refuses to overwrite an existing checkout.
- **Already linked** — `bash scripts/link.sh --shell-stage "$stage"` changes only shell selection. An ordinary link refresh preserves the selected release. The installer without flags still targets the legacy overlay.
- **Recovery** — From the same checkout and an offline TTY, select the last good release with `--shell-stage`. With both upstream packages installed, `bash scripts/link.sh --shell-overlay` restores the packaged overlay. Full rollback uses `bash scripts/unlink.sh` and originals in `~/.config/shayar-backup/active`. Keep the last working stage until the new session has passed login and unlock checks.

## Command compatibility

| Caller | Standalone implementation |
|---|---|
| Wallpaper file and random actions | Shayar's wallpaper pipeline. Preview renders only the shell template without applying desktop hooks. |
| Launcher schemes and mode | `shayar-scheme` uses Matugen for wallpaper palettes and the Shayar primary token as a fixed seed. Supports both modes and all nine launcher variants. The upstream preset catalog and arbitrary CLI options are outside this interface. |
| Clipboard | `shayar-cliphist` uses cliphist, fuzzel and wl-copy. |
| Recording | `shayar-record` uses GPU Screen Recorder and gsr-cli. Real capture, legacy notifications, clipboard actions and custom arguments remain unverified or unported. |
| Shell and Nexus | The local `shayar` command starts Quickshell with private libraries and routes Nexus through IPC. Unknown standalone commands fail locally. The packaged overlay can still delegate to the upstream CLI. |

The fork's About page reads Shayar metadata and the native plugin's upstream version. Drawer IPC handles missing compositor focus on a single output. A missing active screen yields an empty drawer list and unknown state.
