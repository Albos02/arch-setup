#!/usr/bin/env bash
# Essential Hyprland desktop, shell, fonts, audio, networking and Flatpak support.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install core desktop and system tools?' yes; then
  install_from_list "$repo_root/packages/core.txt"
  sudo systemctl enable --now NetworkManager.service
  # A system service starts at boot, without waiting for a user or desktop login.
  sudo systemctl enable --now sshd.service
  sudo systemctl enable --now bluetooth.service
  "$repo_root/scripts/configure-login.sh"
  "$repo_root/scripts/configure-x11.sh"
  echo 'Core tools installed.'
else
  echo 'Skipped: core desktop and system tools'
fi
