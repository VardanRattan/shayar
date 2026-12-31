# Changelog

## [2.0.0] - 2026-12-31

### Added

- **Standalone Shayar Shell & Reversible Releases**:
  - Integrated the standalone `shell/` fork with staged builds, package recipes, and reversible shell selection.
  - Added Nexus Display (`DisplayPage.qml` with live safe-revert countdown) and Updates (`UpdatesPage.qml`) pages, reactive `PanelTokens.qml`, and shared `PanelSurface` / `PanelHeading` / `ScreenshotReview` components.
  - Added a custom Shayar poet-owl mascot asset for the session/power panel.
  - Added `scripts/release.sh` automated release pipeline and expanded isolated CI checks.
- **Canon Two-Stage Lock Screen & Matching SDDM Greeter**:
  - Built a two-stage Lock Screen (`LockSurface.qml`) with a blurred wallpaper greeting in random global languages, animated accent-color shimmer (no rainbow box artifacts), and circular avatar.
  - Upgraded the `shayar-next` SDDM theme (`config/shayar/sddm/Main.qml`) to match the canon Stage 1 greeting and Stage 2 3-column bento dashboard with symmetric glass cards, inline password row, ringed circular avatar, and clean `Restart` / `Shut down` tiles.
  - Updated `shayar-login-install` to sync `logo.svg`, `~/.face` avatar, and a true PNG wallpaper into `/usr/share/sddm/themes/shayar-next/`.
- **Desktop Automation & Theme Integration**:
  - Added battery profile automation (`shayar-battery-profile`), browser dark-mode flags, and Hyprland helper scripts.
  - Added a Matugen template for `fuzzel.ini` so clipboard and auxiliary pickers follow the active Material You palette.
  - Added live RTX 3050 GPU wattage and per-core CPU sparkline bars in the dashboard performance view, plus 3-ring resource indicators on the lock screen.

### Changed

- **Sculptural Glass Shell Redesign**:
  - Styled outer slabs as glassy surfaces with a `10px` concave frame emerging from the left rail and solid inner `PanelSurface` cards across all dashboard tabs.
  - Merged Notifications into the right-hand Utilities drawer under a single `Super+Ctrl+N` keybind and trimmed Quick Toggles to `Mic · DND · Game Mode · Settings`.
  - Switched the empty-state notification emblem across sidebar and lock docks to the canon top-rail Shayar logo (`assets/logo.svg`).
  - Redesigned the dashboard profile tile with a circular avatar, refined `dash/Media.qml` with rounded album art and hover marquee scrolling for long titles, and unified the native launcher with built-in actions (removing the duplicate `Alt+Space` bind).
- **Liquid Wallpaper Transitions & Shayar Identity**:
  - Renamed native libraries, QML modules, and CLI surfaces to Shayar while keeping the compatibility profile for existing shortcuts and state.
  - Upgraded wallpaper transitions to liquid `wave` animations and switched default GTK/icon themes to `adw-gtk3-dark` and Breeze Dark.
  - Removed legacy desktop hooks, Rasi output, stray duplicate assets (`default-1376x768.png`, `avatar.jpg`), and temporary workspace artifacts.

### Performance

- Reduced background work from notification timers, network events, idle recording, dashboard audio, and GPU polling.
- Gated dashboard per-core CPU `/proc/stat` and GPU telemetry polling to the active performance tab (`root.selected`).
- Tuned Hyprland blur, idle DPMS, and shell polling intervals.

### Fixed

- Fixed CPU per-core bar vertical overlap with the temperature line in `HeroCard.qml` (and removed invalid read-only `implicitHeight` assignment).
- Fixed duplicate legacy charger notifications by silencing `shayar-battery-profile` `notify-send` when the native Shayar shell toast monitor is running.
- Fixed SDDM wallpaper extension conversion in `shayar-login-install` and removed the stray Eren Yeager avatar fallback.
- Fixed network graph clipping and slow loading on the dashboard performance tab (`NetworkCard.qml`).
- Fixed touchpad tap-to-click defaults, `pavucontrol` window rule regex, GTK 3/4 theme compatibility, and hardened Wi-Fi/Bluetooth popouts.

## [1.1.0] - 2026-10-01

### Added

- **SDDM Caelestia Theme Branding Patch**:
  - Introduced `shayar-sddm-patch-branding.sh` to install Shayar Quill emblem and QML branding overrides (`CaelestiaFetch.qml`, `Logo.qml`, `shayar.svg`) into `/usr/share/sddm/themes/caelestia`.
  - Added native dual SDDM theme detection supporting both `shayar` and `caelestia` greeters in `shayar-wallpaper`.
- **Runtime Quickshell & Qt ABI Safety Guard**:
  - Added automated sanity validation to `caelestia` CLI shim to detect broken Quickshell binaries following system Qt ABI updates, triggering critical GUI desktop notifications with immediate recovery instructions (`yay -S --rebuild quickshell-git`).
- **RAM Disk Preloading for QML**:
  - Expanded `shayar-preload` to pre-warm `~/.cache/qmlcache/**/*` into physical Linux page cache for faster QML interface initialization.
  - Configured `QML_DISK_CACHE_PATH` in `shayar.lua` to centralize QML bytecode caching.

### Performance

- **In-RAM Single-Pass Python/PIL Wallpaper Engine**:
  - Implemented fast in-memory Python PIL blur generation in `shayar-wallpaper`, cutting blur and square thumbnail generation times from ~3.5s down to ~1.2s with automatic ImageMagick fallback.
- **Optimized Shell Spawn Latency**:
  - Cached `fzf --zsh` shell integration in `~/.cache/shayar/fzf.zsh` in `config/zshrc/20-customization`, removing subshell invocation on every new terminal instance.
  - Eliminated redundant `fast-syntax-highlighting` plugin from zsh configuration.
- **D-Bus & Sysfs Optimization**:
  - Streamlined `gtk.sh` with a single while-read loop and `set_gsetting` condition to avoid redundant D-Bus gsettings roundtrips when configuration is unchanged.
  - Modernized `shayar-scale-sync` to compute monitor scale factor and HiDPI boolean in a single `jq` expression, eliminating external runtime dependency on `bc`.
  - Refactored `shayar-vol-scroll` to use direct `wpctl` relative volume syntax (`0.05+` / `0.05-`), removing awk subprocess pipes.
  - Battery listener (`low-bat-notification.sh`) now exits early when Caelestia Shell's native UPower monitor is running.

### Fixed

- **CLI Search & Finder Robustness**:
  - Fixed handling of special characters and spaces in `shayar-apps` via null-delimited finding (`find -print0 | xargs -0 -r`).
  - Added folder pruning (`.git`, `node_modules`, `.cache`) in `shayar-finder` for instantaneous directory navigation.
- **Wallpaper Fallback Resolution**:
  - Ensured `shayar-autostart` and `shayar-wallpaper` always resolve valid absolute realpaths for `CACHE_FILE` and Caelestia's `wallpaper/path.txt`, preventing broken paths on fallback triggers.
- **Extension Hook Isolation**:
  - Wrapped extension execution in subshells in `library.sh` to prevent extension failure from interrupting dotfiles scripts.
- **Test Suite Modernization**:
  - Updated `scripts/test.sh` smoke test suite to validate `caelestia/shell.json` and resolved bash arithmetic evaluation warning.

### Changed

- Refreshed default wallpaper assets (`default.png`, `default-1376x768.png`), updated preview screenshot (`desktop.png`), and regenerated Material You palette tokens across all desktop components.
- Updated documentation in `AGENTS.md`, `MAP.md`, and `overrides.md` to reflect new startup sequence, Nexus keybind (`SUPER+I`), and utility tools.
