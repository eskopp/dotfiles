# dotfiles

Personal Arch Linux dotfiles for a Hyprland desktop, mostly in Tokyo Night colors.

## Install

```sh
git clone https://github.com/eskopp/dotfiles.git ~/git/dotfiles
cd ~/git/dotfiles
./install.sh
```

`install.sh` installs the packages, sets up Zsh and links the configs with GNU Stow.
Files that are in the way are moved to `~/.dotfiles-backup/`. `uninstall.sh` removes the links.

The Neovim config lives in [eskopp/neovim](https://github.com/eskopp/neovim).

## Layout

| Folder | Linked to |
|---|---|
| `alacritty`, `btop`, `dunst`, `fastfetch`, `foot`, `hypr`, `imv`, `kitty`, `nano`, `rofi`, `shell`, `waybar`, `yazi` | `~/.config/` |
| `bash`, `tmux`, `zsh` | `~/` |
| `local-bin` | `~/.local/` |

## Local settings

Aliases and variables that do not belong in a public repository go into
`~/.config/shell/local.sh`. Bash and Zsh load it if it exists.

The wallpaper path in `hypr/hypr/hyprpaper.conf` points to a separate local folder.
