#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT
export HOME="${tmp}/home"
fixture="${tmp}/repo"
mkdir -p "${HOME}/.config/hypr" "${HOME}/.local/bin" "${fixture}/scripts" \
  "${fixture}/hypr/hypr" "${fixture}/fastfetch/fastfetch" \
  "${fixture}/waybar/waybar" "${fixture}/zsh/.oh-my-zsh/custom/themes" \
  "${fixture}/rofi/rofi" "${fixture}/alacritty/alacritty" "${fixture}/btop/btop" \
  "${HOME}/.config/alacritty" "${HOME}/.config/btop"
cp "${root}/scripts/common.sh" "${root}/scripts/install_zsh.sh" "${fixture}/scripts/"
printf 'new\n' > "${fixture}/hypr/hypr/config.lua"
printf 'fastfetch\n' > "${fixture}/fastfetch/fastfetch/config.jsonc"
printf 'waybar\n' > "${fixture}/waybar/waybar/config.jsonc"
printf 'rofi\n' > "${fixture}/rofi/rofi/config.rasi"
printf 'alacritty\n' > "${fixture}/alacritty/alacritty/alacritty.toml"
printf 'btop\n' > "${fixture}/btop/btop/btop.conf"
printf 'theme\n' > "${fixture}/zsh/.oh-my-zsh/custom/themes/frisk.zsh-theme"
git -C "${fixture}" init -q
git -C "${fixture}" add .
printf 'old\n' > "${HOME}/.config/hypr/config.lua"
printf 'keep\n' > "${HOME}/.config/hypr/local.conf"
printf 'blocking file\n' > "${HOME}/.config/waybar"
mkdir -p "${HOME}/.oh-my-zsh/custom/themes"
printf 'mine\n' > "${HOME}/.oh-my-zsh/custom/themes/frisk.zsh-theme"
printf 'untouched\n' > "${HOME}/.oh-my-zsh/custom/themes/my-theme.zsh-theme"
# Exercise absolute and relative links at both directory and file paths.
ln -s "${fixture}/fastfetch/fastfetch" "${HOME}/.config/fastfetch"
ln -s "../../repo/rofi/rofi" "${HOME}/.config/rofi"
ln -s "${fixture}/alacritty/alacritty/alacritty.toml" "${HOME}/.config/alacritty/alacritty.toml"
ln -s "../../../repo/btop/btop/btop.conf" "${HOME}/.config/btop/btop.conf"
ln -s "${tmp}/missing-dotfiles/unrelated" "${HOME}/.config/other"

# shellcheck source=/dev/null
source "${fixture}/scripts/common.sh"
backup_stow_targets
[[ -d "${HOME}/.config/hypr" ]]
[[ "$(cat "${HOME}/.config/hypr/local.conf")" == keep ]]
[[ "$(cat "${BACKUP_DIR}/.config/hypr/config.lua")" == old ]]
[[ "$(cat "${BACKUP_DIR}/.config/waybar")" == "blocking file" ]]
[[ "$(cat "${BACKUP_DIR}/.oh-my-zsh/custom/themes/frisk.zsh-theme")" == mine ]]
[[ "$(cat "${HOME}/.oh-my-zsh/custom/themes/my-theme.zsh-theme")" == untouched ]]
[[ ! -e "${HOME}/.config/fastfetch" && ! -L "${HOME}/.config/fastfetch" ]]
[[ ! -e "${HOME}/.config/alacritty/alacritty.toml" && ! -L "${HOME}/.config/alacritty/alacritty.toml" ]]
[[ "$(readlink "${HOME}/.config/rofi")" == "../../repo/rofi/rofi" ]]
[[ "$(readlink "${HOME}/.config/btop/btop.conf")" == "../../../repo/btop/btop/btop.conf" ]]
[[ -L "${HOME}/.config/other" ]]
[[ "$(cat "${fixture}/fastfetch/fastfetch/config.jsonc")" == fastfetch ]]
first_backup="${BACKUP_DIR}"
printf 'later\n' > "${HOME}/.config/hypr/config.lua"
BACKUP_DIR=""
backup_stow_targets
[[ "${BACKUP_DIR}" != "${first_backup}" ]]
[[ "$(cat "${first_backup}/.config/hypr/config.lua")" == old ]]
[[ "$(cat "${BACKUP_DIR}/.config/hypr/config.lua")" == later ]]

mkdir -p "${tmp}/external"
printf 'outside\n' > "${tmp}/external/config.jsonc"
ln -s "${tmp}/external" "${HOME}/.config/waybar"
if (backup_stow_targets); then
  echo "Expected unmanaged directory symlink to be refused" >&2
  exit 1
fi
[[ -L "${HOME}/.config/waybar" ]]
[[ "$(cat "${tmp}/external/config.jsonc")" == outside ]]
rm -- "${HOME}/.config/waybar"

mkdir -p "${HOME}/.config/hypr/config.lua"
printf 'directory contents\n' > "${HOME}/.config/hypr/config.lua/local"
if (backup_stow_targets); then
  echo "Expected directory at file path to be refused" >&2
  exit 1
fi
[[ -f "${HOME}/.config/hypr/config.lua/local" ]]
rm -r -- "${HOME}/.config/hypr/config.lua"

mv -- "${HOME}/.config" "${tmp}/linked-config"
ln -s "${tmp}/linked-config" "${HOME}/.config"
printf 'linked\n' > "${tmp}/linked-config/hypr/config.lua"
if (backup_stow_targets); then
  echo "Expected symlinked ~/.config to be refused" >&2
  exit 1
fi
[[ "$(cat "${tmp}/linked-config/hypr/config.lua")" == linked ]]
rm -- "${HOME}/.config" "${tmp}/linked-config/hypr/config.lua"
mv -- "${tmp}/linked-config" "${HOME}/.config"

# shellcheck source=/dev/null
source "${fixture}/scripts/install_zsh.sh"
plugin="${HOME}/.oh-my-zsh/custom/plugins/example"
mkdir -p "${plugin}"
printf 'existing plugin\n' > "${plugin}/custom.zsh"
if (clone_or_update "${tmp}/nonexistent-repo" "${plugin}"); then
  echo "Expected non-Git plugin folder to be refused" >&2
  exit 1
fi
[[ "$(cat "${plugin}/custom.zsh")" == "existing plugin" ]]
if (clone_or_update "${tmp}/nonexistent-repo" "${plugin}-new"); then
  echo "Expected clone failure" >&2
  exit 1
fi
[[ "$(cat "${plugin}/custom.zsh")" == "existing plugin" ]]

if command -v stow >/dev/null 2>&1; then
  stow_packages
  [[ -L "${HOME}/.config/hypr/config.lua" ]]
  [[ "$(cat "${HOME}/.config/hypr/config.lua")" == new ]]
  [[ "$(cat "${HOME}/.config/fastfetch/config.jsonc")" == fastfetch ]]
  [[ "$(cat "${HOME}/.config/alacritty/alacritty.toml")" == alacritty ]]
  [[ "$(cat "${HOME}/.config/rofi/config.rasi")" == rofi ]]
  [[ "$(cat "${HOME}/.config/btop/btop.conf")" == btop ]]
  [[ "$(cat "${HOME}/.config/hypr/local.conf")" == keep ]]
  backup_stow_targets
  stow_packages
  unstow_packages
  [[ ! -e "${HOME}/.config/hypr/config.lua" && ! -L "${HOME}/.config/hypr/config.lua" ]]
  [[ ! -e "${HOME}/.config/fastfetch/config.jsonc" && ! -L "${HOME}/.config/fastfetch/config.jsonc" ]]
  [[ ! -e "${HOME}/.config/alacritty/alacritty.toml" && ! -L "${HOME}/.config/alacritty/alacritty.toml" ]]
  [[ ! -e "${HOME}/.config/rofi/config.rasi" && ! -L "${HOME}/.config/rofi/config.rasi" ]]
  [[ ! -e "${HOME}/.config/btop/btop.conf" && ! -L "${HOME}/.config/btop/btop.conf" ]]
  [[ "$(cat "${HOME}/.config/hypr/local.conf")" == keep ]]
  [[ "$(cat "${HOME}/.oh-my-zsh/custom/themes/my-theme.zsh-theme")" == untouched ]]
else
  echo "GNU Stow unavailable: skipping real Stow round trip."
fi
status=0
bash -c 'source "$1"; stow() { return 7; }; unstow_packages' _ "${fixture}/scripts/common.sh" || status=$?
[[ "${status}" == 7 ]]
echo "Installer regression tests passed."
