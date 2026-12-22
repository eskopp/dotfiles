#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${REPO_DIR}/scripts/common.sh"

install_required_packages() {
  install_pacman_packages \
    stow \
    qt5-wayland \
    qt6-wayland \
    qt5ct \
    qt6ct \
    wireplumber \
    firefox \
    imv \
    fastfetch \
    btop \
    jq \
    papirus-icon-theme \
    ttf-font-awesome \
    ttf-fira-sans \
    ttf-fira-code \
    ttf-firacode-nerd \
    hyprland \
    hyprpaper \
    hyprlock \
    polkit-gnome \
    gnome-keyring \
    uwsm \
    neovim \
    xdg-desktop-portal-hyprland \
    xdg-desktop-portal-gtk \
    waybar \
    python-gobject \
    foot \
    alacritty \
    gnome-terminal \
    foot-terminfo \
    dunst \
    rofi \
    thunar \
    thunar-volman \
    tumbler \
    ffmpegthumbnailer \
    file-roller \
    wl-clipboard \
    cliphist \
    grim \
    slurp \
    swappy \
    brightnessctl \
    pavucontrol \
    wtype \
    libnotify \
    blueman \
    networkmanager \
    network-manager-applet \
    nm-connection-editor \
    zsh \
    git \
    curl \
    zoxide \
    tmux \
    nano \
    ripgrep \
    python \
    yazi \
    file \
    ffmpeg \
    7zip \
    poppler \
    fd \
    fzf \
    resvg \
    imagemagick
}


main() {
  require_arch
  require_sudo
  start_sudo_keepalive
  trap stop_sudo_keepalive EXIT

  ensure_base_dirs
  install_required_packages

  bash "${REPO_DIR}/scripts/install_zsh.sh"

  prepare_stow_tree
  cleanup_stale_dotfiles_symlinks
  backup_stow_targets
  stow_packages

  bash "${REPO_DIR}/scripts/install_gnome_terminal.sh"

  info "Enabling NetworkManager"
  sudo systemctl enable --now NetworkManager
  sudo systemctl disable --now iwd 2>/dev/null || true

  info "All installers finished successfully."
  printf '\n'
  printf 'Next steps:\n'
  printf '  1. Start Hyprland from a TTY with:\n'
  printf '     %s\n' "${HOME}/.local/bin/start-hyprland"
  printf '  2. Check Fastfetch with:\n'
  printf '     fastfetch\n'
}

main "$@"
