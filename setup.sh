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
      echo 'Package categories are asked one by one; Enter accepts the default shown.'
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

source "$root/scripts/common.sh"
unset ARCH_SETUP_CONFIRM_ANSWER
package_scripts=(
  install-core.sh
  install-browsers.sh
  install-development.sh
  install-office.sh
  install-graphics.sh
  install-media.sh
  install-games.sh
  install-utilities.sh
  install-network-hacking.sh
)
package_questions=(
  'Install core desktop and system tools?'
  'Install browsers (Firefox, Brave)?'
  'Install development tools (editors, runtimes, Android, Ollama)?'
  'Install office tools (LibreOffice, omawrite, omacalc, AsciiDoc)?'
  'Install graphics tools (Blender, Inkscape, Bambu Studio)?'
  'Install media apps (VLC, cliamp, OBS Studio)?'
  'Install games (Heroic, Steam, Minecraft Launcher)?'
  'Install extra utilities (shell tools, sharing, printing, VPN)?'
  'Install network / hacking tools (Nmap, Wireshark, Aircrack-ng, Hashcat)?'
)
package_defaults=(yes no no yes no no no no no)
declare -a install_category=()

select_package_categories() {
  local i
  echo 'Choose package categories. No installation will start until all choices are made.'
  for i in "${!package_scripts[@]}"; do
    if confirm "${package_questions[i]}" "${package_defaults[i]}"; then
      install_category[i]=yes
    else
      install_category[i]=no
    fi
  done
}

install_packages() {
  local i script selected=0
  for i in "${!package_scripts[@]}"; do
    script=${package_scripts[i]}
    [[ -f $root/scripts/$script ]] || { echo "Missing package script: $root/scripts/$script" >&2; exit 1; }
    [[ ${install_category[i]:-no} == yes ]] && selected=1
  done
  if [[ $selected == 0 && $gpu != nvidia ]]; then
    echo 'No package categories selected; skipping package installation.'
    return
  fi
  if [[ ${install_category[3]:-no} == yes ]]; then
    bash "$root/scripts/configure-omarchy-repo.sh"
  fi
  # One upgrade up front avoids partial upgrades; --needed skips installed packages.
  echo 'Upgrading the system before installing the selected package categories...'
  sudo pacman -Syu
  export ARCH_SETUP_UPGRADED=1
  if [[ $gpu == nvidia ]]; then
    # Only for Turing-generation or newer GPUs with the stock linux kernel.
    sudo pacman -S --needed -- intel-ucode nvidia-open nvidia-utils
  fi
  for i in "${!package_scripts[@]}"; do
    [[ ${install_category[i]:-no} == yes ]] || continue
    script=${package_scripts[i]}
    echo
    echo "==> $script"
    ARCH_SETUP_CONFIRM_ANSWER=yes "$root/scripts/$script"
  done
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

set_dark_mode() {
  if ! command -v gsettings >/dev/null; then
    echo 'gsettings is unavailable; dark defaults are still set in the config files.' >&2
    return 0
  fi
  local key value
  set_key() {
    key=$1 value=$2
    if [[ -n ${DBUS_SESSION_BUS_ADDRESS:-} ]]; then
      gsettings set org.gnome.desktop.interface "$key" "$value"
    elif command -v dbus-run-session >/dev/null; then
      # Works before a desktop session is running; writes to this user's dconf database.
      dbus-run-session -- gsettings set org.gnome.desktop.interface "$key" "$value"
    else
      return 1
    fi
  }
  if set_key color-scheme 'prefer-dark' && set_key gtk-theme 'Adwaita-dark'; then
    echo 'Dark mode enabled by default (GTK color-scheme and theme).'
  else
    echo 'Could not set dark mode via gsettings; use quick settings after login.' >&2
  fi
}

install_configs() {
  local name
  while IFS= read -r name || [[ -n $name ]]; do
    [[ -z $name || $name == \#* ]] && continue
    link_file "$root/home/$name" "$target_home/$name"
  done < "$root/managed-files.txt"
  # Waybar reads config; both paths lead to the SAME tracked jsonc file.
  link_file "$root/home/.config/waybar/config.jsonc" "$target_home/.config/waybar/config"
  # Screen detection must run at Hyprland startup, not during setup (which may run from a TTY).
  link_file "$root/home/.local/bin/primary-4k-monitor" "$target_home/.local/bin/primary-4k-monitor"
  # X11 apps use Hyprland's Xwayland; xauth needs ~/.Xauthority to exist first.
  "$root/scripts/configure-x11.sh"
  bash "$root/scripts/configure-desktop-privileges.sh"
  set_dark_mode
  if compgen -G '/sys/class/power_supply/BAT*' >/dev/null && [[ $target_home == "$(getent passwd albos02 | cut -d: -f6)" ]]; then
    if systemctl --user daemon-reload; then
      systemctl --user enable --now power-history.timer
    else
      echo 'User systemd not available; log in normally and rerun to enable battery history.' >&2
    fi
  fi
  # Syncthing ships a systemd user unit. Enabling it creates the autostart symlink
  # in ~/.config/systemd/user/default.target.wants/; --now starts this session too.
  if systemctl --user daemon-reload; then
    if systemctl --user cat lid-ignore.service >/dev/null 2>&1; then
      if systemctl --user enable --now lid-ignore.service; then
        echo 'Lid-close ignore enabled by default; use the quick-menu toggle to restore suspend behavior.'
      else
        echo 'Could not enable lid-close ignore; check the user systemd service.' >&2
      fi
    else
      echo 'Lid-ignore user service not found; run setup.sh --configs-only after syncing managed files.' >&2
    fi
    if systemctl --user cat syncthing.service >/dev/null 2>&1; then
      systemctl --user enable --now syncthing.service
      echo 'Syncthing enabled to auto-start with the user session.'
    else
      echo 'Syncthing user service not found; install the core apps first to enable autostart.' >&2
    fi
  else
    echo 'User systemd not available; log in normally and rerun to enable Syncthing.' >&2
  fi
  echo 'Configs ready. Log out and back in, or restart Hyprland/Waybar to reload them.'
  "$root/scripts/configure-login.sh"
}

if [[ $mode != configs ]]; then
  select_package_categories
  install_packages
fi
if [[ $mode != packages ]]; then install_configs; fi
