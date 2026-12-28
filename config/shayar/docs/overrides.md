# Hyprland overrides

Shayar links whole config directories to the checkout. For keybindings and other Lua variants, use `~/.config/overrides/` to keep personal changes outside Git.

Copy the shipped keybindings once.

```bash
mkdir -p ~/.config/overrides/hypr/conf/keybindings
cp -n ~/.config/hypr/conf/keybindings/default.lua ~/.config/overrides/hypr/conf/keybindings/
```

Edit the copy and run `hyprctl reload`. The override replaces the entire variant. Compare it with the shipped file after updates to pick up new bindings. Move the override aside to return to the shipped version.

To copy every supported variant, run `~/.config/shayar/scripts/shayar-init-overrides`. It skips existing files. The supported directories under `hypr/conf/` are `animations`, `decorations`, `keybindings`, `layouts`, `windowrules`, `windows` and `workspaces`. The loader lives in [functions.lua](../../hypr/functions.lua).

The entry point loads `hypr/monitors.lua` directly. For local display rules use `hypr/custom.lua`, loaded last. Application preferences live in `shayar/settings/shayar.conf`. With a linked checkout, editing either file changes the working tree.
