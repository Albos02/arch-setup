#!/usr/bin/env bash
# Re-runnable post-install desktop setup. It does not partition disks or edit boot configs.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
target_home="$HOME"
mode=all
gpu=none
for arg in "$@"; do
  case $arg in
    --configs-only) mode=configs ;;
    --packages-only) mode=packages ;;
    --nvidia) gpu=nvidia ;;
    --help)
      echo 'Usage: ./setup.sh [--configs-only | --packages-only] [--nvidia]'
      exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done
if [[ $EUID -eq 0 || $(id -un) != albos02 ]]; then
  echo 'Run as albos02 without sudo (the script calls sudo when needed).' >&2
  exit 1
fi
if [[ $mode != configs ]] && ! command -v pacman >/dev/null; then
  echo 'This script needs an already installed Arch Linux system.' >&2
  exit 1
fi

read_list() {
  local file=$1 line
  LIST=()
  while IFS= read -r line || [[ -n $line ]]; do
    [[ -z $line || $line == \#* ]] && continue
    LIST+=("$line")
  done < "$file"
}

install_packages() {
  read_list "$root/packages/pacman.txt"
  # One full system upgrade avoids partial upgrades; --needed skips already installed packages.
  sudo pacman -Syu --needed -- "${LIST[@]}"
  if [[ $gpu == nvidia ]]; then
    # Only for Turing-generation or newer GPUs with the stock linux kernel.
    sudo pacman -S --needed -- intel-ucode nvidia-open nvidia-utils
  fi
  if command -v paru >/dev/null; then
    aur=paru
  elif command -v yay >/dev/null; then
    aur=yay
  else
    echo 'Installing paru-bin from the Arch User Repository...'
    build_dir=$(mktemp -d)
    git clone https://aur.archlinux.org/paru-bin.git "$build_dir/paru-bin"
    (cd "$build_dir/paru-bin" && makepkg -si)
    rm -rf -- "$build_dir"
    aur=paru
  fi
  read_list "$root/packages/aur.txt"
  for pkg in "${LIST[@]}"; do
    if ! pacman -Qq "$pkg" >/dev/null 2>&1; then
      "$aur" -S --needed -- "$pkg"
    fi
  done
  flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  read_list "$root/packages/flatpak.txt"
  for app in "${LIST[@]}"; do
    if ! flatpak info --user "$app" >/dev/null 2>&1; then
      flatpak install --user flathub "$app"
    fi
  done
  sudo systemctl enable --now NetworkManager.service
  sudo systemctl enable --now bluetooth.service
}

backup_dir=
link_file() {
  local src=$1 dest=$2 rel
  [[ -f $src ]] || { echo "Missing managed file: $src" >&2; exit 1; }
  if [[ -L $dest && $(readlink -- "$dest") == "$src" ]]; then
    return
  fi
  mkdir -p -- "$(dirname -- "$dest")"
  if [[ -e $dest || -L $dest ]]; then
    if [[ -z $backup_dir ]]; then
      mkdir -p -- "$target_home/.local/share/arch-setup/backups"
      backup_dir=$(mktemp -d "$target_home/.local/share/arch-setup/backups/run-XXXXXXXX")
      echo "Existing configs backed up to: $backup_dir"
    fi
    rel=${dest#"$target_home"/}
    mkdir -p -- "$backup_dir/$(dirname -- "$rel")"
    mv -- "$dest" "$backup_dir/$rel"
  fi
  ln -s -- "$src" "$dest"
  echo "Linked: ${dest#"$target_home"/}"
}

install_configs() {
  local name
  while IFS= read -r name || [[ -n $name ]]; do
    [[ -z $name || $name == \#* ]] && continue
    link_file "$root/home/$name" "$target_home/$name"
  done < "$root/managed-files.txt"
  # Waybar reads config; both paths lead to the SAME tracked jsonc file.
  link_file "$root/home/.config/waybar/config.jsonc" "$target_home/.config/waybar/config"
  if compgen -G '/sys/class/power_supply/BAT*' >/dev/null && [[ $target_home == "$(getent passwd albos02 | cut -d: -f6)" ]]; then
    if systemctl --user daemon-reload; then
      systemctl --user enable --now power-history.timer
    else
      echo 'User systemd not available; log in normally and rerun to enable battery history.' >&2
    fi
  fi
  echo 'Configs ready. Log out and back in, or restart Hyprland/Waybar to reload them.'
}

if [[ $mode != configs ]]; then install_packages; fi
if [[ $mode != packages ]]; then install_configs; fi
