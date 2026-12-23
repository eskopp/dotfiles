#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACKUP_ROOT="${HOME}/.dotfiles-backup"
BACKUP_DIR=""

CONFIG_PACKAGES=(alacritty btop dunst fastfetch hypr imv nano rofi shell waybar yazi)
HOME_PACKAGES=(bash tmux zsh)
LOCAL_PACKAGES=(local-bin)

info() {
  printf '\033[1;34m[INFO]\033[0m %s\n' "$*"
}

warn() {
  printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2
}

die() {
  printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2
  exit 1
}

require_arch() {
  [[ -f /etc/arch-release ]] || die "This install script only supports Arch Linux."
}

require_sudo() {
  sudo -v
}

ensure_base_dirs() {
  mkdir -p \
    "${HOME}/.config" \
    "${HOME}/.config/wallpapers" \
    "${HOME}/.local/bin" \
    "${HOME}/Pictures/Screenshots"
}

install_pacman_packages() {
  local packages=("$@")
  (( ${#packages[@]} > 0 )) || return 0
  info "Installing packages: ${packages[*]}"
  sudo pacman -S --noconfirm --needed "${packages[@]}"
}

start_sudo_keepalive() {
  sudo -v
  (
    while true; do
      sudo -n true
      sleep 60
    done
  ) >/dev/null 2>&1 &
  SUDO_KEEPALIVE_PID=$!
  export SUDO_KEEPALIVE_PID
}

stop_sudo_keepalive() {
  if [[ -n "${SUDO_KEEPALIVE_PID:-}" ]]; then
    kill "${SUDO_KEEPALIVE_PID}" >/dev/null 2>&1 || true
  fi
}

mark_repo_binaries_executable() {
  local bin_dir="${REPO_DIR}/local-bin/bin"
  local file

  [[ -d "${bin_dir}" ]] || return 0

  while IFS= read -r -d '' file; do
    chmod +x "${file}"
  done < <(find "${bin_dir}" -maxdepth 1 -type f -print0)
}

is_repo_managed_symlink() {
  local target="$1"
  local resolved=""

  [[ -L "${target}" ]] || return 1
  resolved="$(readlink -f "${target}" 2>/dev/null || true)"
  [[ -n "${resolved}" ]] || return 1

  case "${resolved}" in
    "${REPO_DIR}"|"${REPO_DIR}"/*)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

prepare_repo_managed_symlink() {
  local target="$1"
  local raw

  is_repo_managed_symlink "${target}" || return 1
  raw="$(readlink -- "${target}")" || die "Unable to read symlink: ${target}"
  # GNU Stow does not recognize absolute symlinks as its own.
  if [[ "${raw}" == /* ]]; then
    rm -- "${target}" || die "Unable to remove absolute repo symlink: ${target}"
    info "Removed absolute repo-managed symlink: ${target}"
  fi
  return 0
}

backup_target_if_needed() {
  local target="$1"
  local rel backup_path
  [[ -e "${target}" || -L "${target}" ]] || return 0
  prepare_repo_managed_symlink "${target}" && return 0

  if [[ -d "${target}" && ! -L "${target}" ]]; then
    die "Refusing to move an existing directory: ${target}"
  fi

  if [[ -z "${BACKUP_DIR}" ]]; then
    mkdir -p "${BACKUP_ROOT}"
    BACKUP_DIR="$(mktemp -d "${BACKUP_ROOT}/$(date +%Y%m%d-%H%M%S)-XXXXXX")"
  fi

  rel="${target#"${HOME}"/}"
  backup_path="${BACKUP_DIR}/${rel}"
  mkdir -p "$(dirname "${backup_path}")"
  [[ ! -e "${backup_path}" && ! -L "${backup_path}" ]] || die "Backup already exists: ${backup_path}"
  mv -- "${target}" "${backup_path}"
  info "Backed up conflicting target: ${target} -> ${backup_path}"
}

backup_stow_entry() {
  local target="$1"
  local remaining="$2"
  local component

  while [[ "${remaining}" == */* ]]; do
    component="${remaining%%/*}"
    remaining="${remaining#*/}"
    target="${target}/${component}"

    if [[ -L "${target}" ]]; then
      prepare_repo_managed_symlink "${target}" && return 0
      if [[ -e "${target}" ]]; then
        die "Refusing to traverse an unmanaged directory symlink: ${target}"
      fi
      backup_target_if_needed "${target}"
      return 0
    fi

    [[ -e "${target}" ]] || return 0
    if [[ ! -d "${target}" ]]; then
      backup_target_if_needed "${target}"
      return 0
    fi
  done

  backup_target_if_needed "${target}/${remaining}"
}

backup_stow_group() {
  local target="$1"
  shift
  local pkg file relative
  local -a files=()

  for pkg in "$@"; do
    [[ -d "${REPO_DIR}/${pkg}" ]] || continue
    mapfile -d '' -t files < <(git -C "${REPO_DIR}" ls-files -z -- "${pkg}/")
    wait "$!" || die "Unable to list tracked files for ${pkg}"

    for file in "${files[@]}"; do
      [[ -f "${REPO_DIR}/${file}" || -L "${REPO_DIR}/${file}" ]] || continue
      relative="${file#"${pkg}"/}"
      case "${relative}" in
        .gitignore|*/.gitignore|.gitmodules|*/.gitmodules|.stow-local-ignore|README*|LICENSE*|COPYING*)
          continue
          ;;
      esac
      backup_stow_entry "${target}" "${relative}"
    done
  done
}

backup_stow_targets() {
  local root
  for root in "${HOME}/.config" "${HOME}/.local"; do
    [[ ! -L "${root}" ]] || die "Refusing to work through a symlinked folder: ${root}"
  done

  backup_stow_group "${HOME}/.config" "${CONFIG_PACKAGES[@]}"
  backup_stow_group "${HOME}" "${HOME_PACKAGES[@]}"
  backup_stow_group "${HOME}/.local" "${LOCAL_PACKAGES[@]}"
}

stow_group() {
  local action="$1"
  local target="$2"
  shift 2
  local pkg
  local -a packages=()

  for pkg in "$@"; do
    [[ -d "${REPO_DIR}/${pkg}" ]] && packages+=("${pkg}")
  done

  (( ${#packages[@]} > 0 )) || return 0

  if [[ "${action}" == "restow" ]]; then
    info "Applying stow packages to ${target}: ${packages[*]}"
    stow --no-folding --restow --dir "${REPO_DIR}" --target "${target}" "${packages[@]}"
  else
    [[ -d "${target}" ]] || return 0
    info "Removing stow packages from ${target}: ${packages[*]}"
    stow --no-folding --delete --dir "${REPO_DIR}" --target "${target}" "${packages[@]}"
  fi
}

stow_packages() {
  stow_group restow "${HOME}/.config" "${CONFIG_PACKAGES[@]}"
  stow_group restow "${HOME}" "${HOME_PACKAGES[@]}"
  stow_group restow "${HOME}/.local" "${LOCAL_PACKAGES[@]}"
}

unstow_packages() {
  stow_group delete "${HOME}/.config" "${CONFIG_PACKAGES[@]}"
  stow_group delete "${HOME}" "${HOME_PACKAGES[@]}"
  stow_group delete "${HOME}/.local" "${LOCAL_PACKAGES[@]}"
}
