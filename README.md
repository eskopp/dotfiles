# dotfiles

Personal Arch Linux dotfiles for a Hyprland desktop, mostly in Tokyo Night colors.

## Install

```sh
git clone https://github.com/eskopp/dotfiles.git ~/git/dotfiles
cd ~/git/dotfiles
./install.sh
```

`install.sh` installs the packages, sets up Zsh and links the configs with GNU Stow.
Conflicting files and symlinks are moved to a unique folder in `~/.dotfiles-backup/`.
Unrelated files stay in place. The installer refuses to replace whole directories or
traverse unmanaged directory symlinks. `uninstall.sh` removes the managed links and
reports Stow errors.

The Neovim config lives in [eskopp/neovim](https://github.com/eskopp/neovim).

## Layout

| Folder | Linked to |
|---|---|
| `alacritty`, `btop`, `dunst`, `fastfetch`, `hypr`, `imv`, `nano`, `rofi`, `shell`, `waybar`, `yazi` | `~/.config/` |
| `bash`, `tmux`, `zsh` | `~/` |
| `local-bin` | `~/.local/` |

## Local settings

Aliases and variables that do not belong in a public repository go into
`~/.config/shell/local.sh`. Bash and Zsh load it if it exists.

Existing non-Git Zsh plugin directories are left untouched; move them aside manually
if you want the installer to clone a replacement.

The wallpaper path in `hypr/hypr/hyprpaper.conf` points to a separate local folder.
