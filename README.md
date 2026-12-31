<p align="center">
  <img src="config/shayar/assets/shayar.svg" alt="Shayar" width="88">
</p>

# Shayar

Shayar (شاعر, ਸ਼ਾਇਰ) means _poet_. It’s my Arch + Hyprland desktop built around a standalone Quickshell fork of Caelestia 2.6.0, Hyprland’s Lua config, and Matugen.

![Desktop](screenshots/desktop.png)

| Dashboard                               | Utilities & Notifications                                 | Session                                  |
| --------------------------------------- | --------------------------------------------------------- | ---------------------------------------- |
| ![Dashboard](screenshots/dashboard.png) | ![Utilities and notifications](screenshots/utilities.png) | ![Session menu](screenshots/session.png) |

## Install on Arch

Clone outside `~/.config`. Shayar symlinks directly into your home.

```bash
git clone https://github.com/VardanRattan/shayar.git ~/shayar
cd ~/shayar
bash scripts/test.sh
```

Install the dependencies in [aur/shayar-shell-git/PKGBUILD](aur/shayar-shell-git/PKGBUILD) and [aur/PKGBUILD](aur/PKGBUILD). From outside the official repos, you’ll need `quickshell-git`, `qt6-m3shapes-git`, `libcava`, and `ttf-rubik-vf`.

Stage a shell release and note the path printed at the end:

```bash
bash scripts/install.sh --stage-shell
```

Log out to a TTY, then link the config and release (displaced files are backed up to `~/.config/shayar-backup/active`):

```bash
cd ~/shayar
bash scripts/link.sh --standalone /path/to/release
```

To install the matching SDDM login theme:

```bash
bash config/shayar/bin/shayar-login-install --install
```

Check the shell after logging in with `qs -c caelestia ipc call drawers list` (`caelestia` is kept as the IPC name so existing binds keep working). For switching releases or rolling back, see [shell/README.md](shell/README.md). To undo the links, run `bash scripts/unlink.sh` from a TTY.

> Running `scripts/install.sh` without `--stage-shell` runs the old bootstrap and overwrites `~/.zshrc`.

## Keybindings

| Key                       | Action                    |
| ------------------------- | ------------------------- |
| `Super`                   | Launcher                  |
| `Super + Enter`           | Terminal                  |
| `Super + Ctrl + D`        | Dashboard                 |
| `Super + Ctrl + N`        | Utilities & notifications |
| `Super + Ctrl + W`        | Wallpaper picker          |
| `Super + V`               | Clipboard                 |
| `Super + Ctrl + L`        | Power menu                |
| `Super + Shift + L`       | Lock                      |
| `Super + I`               | Settings                  |
| `Super + P`               | Display switcher          |
| `Super + Ctrl + K`        | Keybindings list          |
| `Alt + Tab`               | Window switcher           |
| `Print` / `Super + Print` | Area / full screenshot    |

App defaults live in [shayar.conf](config/shayar/settings/shayar.conf). Change wallpapers with `shayar-wallpaper`, `shayar-wallpaper --random`, or `shayar-wallpaper <path>`. Personal overrides are documented in [overrides.md](config/shayar/docs/overrides.md).

## Links

- [CHANGELOG.md](CHANGELOG.md)
- [MAP.md](MAP.md)
- [CONTRIBUTING.md](CONTRIBUTING.md)
- [shell/README.md](shell/README.md)
- [plan.md](plan.md)

Based on [ML4W](https://github.com/mylinuxforwork/dotfiles), [Caelestia Shell](https://github.com/caelestia-dots/shell), [Quickshell](https://quickshell.outfoxxed.me/), [Hyprland](https://hyprland.org/), and [Matugen](https://github.com/InioX/matugen). [GPL-3.0](LICENSE).
