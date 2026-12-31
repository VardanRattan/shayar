<p align="center">
  <img src="config/shayar/assets/shayar.svg" alt="Shayar" width="96">
</p>

# Shayar

Shayar (شاعر, ਸ਼ਾਇਰ) means *poet*. It’s a Hyprland desktop with a Quickshell bar, launcher, dashboard, notifications and lock screen. Pick a wallpaper and Matugen generates a palette for the shell, terminal and window manager.

The [Shayar shell](shell/README.md) is a local fork of Caelestia Shell 2.6.0. It runs without the packaged Caelestia shell or CLI. The desktop has been tested on Arch Linux with Hyprland’s Lua configuration.

![Shayar desktop with its wallpaper, bar and terminal](screenshots/desktop.png)

## Try it on Arch

Clone outside `~/.config`. The checkout stays in place because Shayar links directories into your home.

```bash
git clone https://github.com/VardanRattan/shayar.git ~/shayar
cd ~/shayar
bash scripts/test.sh
```

Install the runtime and build dependencies listed in the [shell recipe](aur/shayar-shell-git/PKGBUILD) and [dotfiles recipe](aur/PKGBUILD). Skip the local `shayar-shell-git` dependency when building from source. The shell needs `quickshell-git`, `qt6-m3shapes-git`, `libcava` and `ttf-rubik-vf` from outside the official Arch repositories. Review AUR recipes before installing them. Use a Hyprland build with Lua support.

Build and verify a private release. The last line is its absolute path.

```bash
bash scripts/install.sh --stage-shell
```

Save your work, log out of the graphical session and sign in on a text console as your normal user. Set `stage` to the path printed above. The installer links the **whole** `config/` tree, including application settings, and saves displaced files in `~/.config/shayar-backup/active`.

```bash
cd ~/shayar
stage=/path/to/the/verified/release
bash scripts/link.sh --standalone "$stage"
```

Log into Hyprland. Check the shell with `qs -c caelestia ipc call drawers list`. The name `caelestia` keeps existing shortcuts and IPC clients working.

For package installation, switching releases and recovery, see [session selection and rollback](shell/README.md#session-selection-and-rollback). To undo a full installation, log out and run `bash scripts/unlink.sh` from the original checkout on a text console. Keep the checkout and previous release until you’ve tested the new session.

> Running `scripts/install.sh` without arguments invokes the legacy bootstrap. It installs packages, downloads shell plugins, links configs, regenerates colors and writes `~/.zshrc`. Use `--stage-shell` for the standalone build.

## Everyday use

| Shortcut | Action |
|---|---|
| Super | Launcher |
| Super + Enter | Terminal |
| Super + Ctrl + D | Dashboard |
| Super + Ctrl + W | Wallpaper picker |
| Super + V | Clipboard |
| Super + Ctrl + L | Session menu |
| Super + Shift + L | Lock |
| Super + Ctrl + K | Show keybindings |
| Super + I | Settings |
| Alt + Space | Shayar menu |

Change app defaults in [shayar.conf](config/shayar/settings/shayar.conf). Run `shayar-wallpaper` to pick an image, `shayar-wallpaper --random` for a random choice, or `shayar-wallpaper ~/Pictures/wallpaper.png` to set a file. Use [local overrides](config/shayar/docs/overrides.md) for personal keybindings.

## Development

- [Project map](MAP.md) for the code paths behind startup, themes and commands.
- [Contributing](CONTRIBUTING.md) for testing and regenerating tokens.
- [Shell guide](shell/README.md) for native plugins, compatibility and isolated sessions.
- [Roadmap](plan.md) for current work and known limitations.

Shayar builds on [ML4W Dotfiles](https://github.com/mylinuxforwork/dotfiles) by Stephan Raabe, [Caelestia Shell](https://github.com/caelestia-dots/shell), [Quickshell](https://quickshell.outfoxxed.me/), [Hyprland](https://hyprland.org/) and [Matugen](https://github.com/InioX/matugen). The project uses [GPL-3.0](LICENSE). Bundled components retain their [own licenses](shell/README.md).
