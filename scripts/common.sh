#!/usr/bin/env bash
# Shared helpers for scripts/install-*.sh. Source this file; do not run it directly.
# Package lists contain one entry per line: "pacman <pkg>", "aur <pkg>",
# "omarchy <pkg>" or "flatpak <app-id>".
# Lines may have full-line or trailing comments beginning with "#".

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
aur=
flatpak_ready=0

die() {
  echo "Error: $*" >&2
  exit 1
}

# Ask before installing a category. "yes" shows [Y/n], "no" shows [y/N].
# Without a terminal, the shown default is used so scripts stay non-interactive.
confirm() {
  local question=$1 default=${2:-no} suffix=' [y/N]' answer
  if [[ ${ARCH_SETUP_CONFIRM_ANSWER:-} == yes ]]; then
    return 0
  elif [[ ${ARCH_SETUP_CONFIRM_ANSWER:-} == no ]]; then
    return 1
  fi
  if [[ $default == yes ]]; then
    suffix=' [Y/n]'
  fi
  if [[ ! -t 0 ]]; then
    echo "$question$suffix (no terminal; using default: $default)"
    if [[ $default == yes ]]; then
      return 0
    fi
    return 1
  fi
  while :; do
    answer=
    read -r -p "$question$suffix" answer || :
    case ${answer,,} in
      y|yes) return 0 ;;
      n|no) return 1 ;;
      '')
        if [[ $default == yes ]]; then
          return 0
        fi
        return 1 ;;
      *) echo 'Please answer y or n.' >&2 ;;
    esac
  done
}

# setup.sh performs one upgrade and exports this flag; standalone scripts do their own.
ensure_upgraded() {
  if [[ ${ARCH_SETUP_UPGRADED:-0} == 1 ]]; then
    return 0
  fi
  echo 'Upgrading the system (sudo pacman -Syu) before installing this category...'
  sudo pacman -Syu
  export ARCH_SETUP_UPGRADED=1
}

ensure_aur_helper() {
  if [[ -n $aur ]]; then
    return 0
  fi
  if command -v yay >/dev/null; then
    aur=yay
  elif command -v paru >/dev/null; then
    aur=paru
  else
    command -v git >/dev/null && command -v makepkg >/dev/null || \
      die 'git and base-devel are required to build an AUR helper; install the core category first.'
    echo 'Installing yay-bin from the Arch User Repository...'
    local build_dir
    build_dir=$(mktemp -d)
    git clone https://aur.archlinux.org/yay-bin.git "$build_dir/yay-bin"
    (cd "$build_dir/yay-bin" && makepkg -si)
    rm -rf -- "$build_dir"
    aur=yay
  fi
}

ensure_flatpak_remote() {
  if (( flatpak_ready )); then
    return 0
  fi
  command -v flatpak >/dev/null || die 'flatpak is required; install the core category first.'
  flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  flatpak_ready=1
}

install_from_list() {
  local file=$1 source name extra line
  local -a pacman_pkgs=() aur_pkgs=() omarchy_pkgs=() flatpak_apps=()
  [[ -f $file ]] || die "Missing package list: $file"
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%%#*}
    if [[ -z $line || $line != *[![:space:]]* ]]; then
      continue
    fi
    read -r source name extra <<< "$line"
    if [[ -z ${name:-} || -n ${extra:-} ]]; then
      die "Bad entry in ${file#$repo_root/}: $line"
    fi
    case $source in
      pacman) pacman_pkgs+=("$name") ;;
      aur) aur_pkgs+=("$name") ;;
      omarchy) omarchy_pkgs+=("$name") ;;
      flatpak) flatpak_apps+=("$name") ;;
      *) die "Unknown source '$source' in ${file#$repo_root/}: $line" ;;
    esac
  done < "$file"

  if ((${#omarchy_pkgs[@]})); then
    bash "$repo_root/scripts/configure-omarchy-repo.sh"
  fi
  ensure_upgraded
  if ((${#pacman_pkgs[@]})); then
    echo "Installing ${#pacman_pkgs[@]} Arch package(s)..."
    sudo pacman -S --needed -- "${pacman_pkgs[@]}"
  fi
  if ((${#omarchy_pkgs[@]})); then
    echo "Installing ${#omarchy_pkgs[@]} Omarchy package(s)..."
    sudo pacman -S --needed -- "${omarchy_pkgs[@]}"
  fi
  if ((${#aur_pkgs[@]})); then
    ensure_aur_helper
    for name in "${aur_pkgs[@]}"; do
      if [[ $name == yay-bin ]] && command -v yay >/dev/null; then
        echo 'yay is already installed; skipping yay-bin.'
        continue
      fi
      if ! pacman -Qq "$name" >/dev/null 2>&1; then
        "$aur" -S --needed -- "$name"
      fi
    done
  fi
  if ((${#flatpak_apps[@]})); then
    ensure_flatpak_remote
    for name in "${flatpak_apps[@]}"; do
      if ! flatpak info --user "$name" >/dev/null 2>&1; then
        flatpak install --user flathub "$name"
      fi
    done
  fi
}
