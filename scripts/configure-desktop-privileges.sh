#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

helper_source="$repo_root/system/libexec/arch-setup-led-control"
sudoers_source="$repo_root/system/sudoers.d/arch-setup-led-control"

bash -n "$helper_source"
sudo visudo -cf "$sudoers_source"

sudo install -D -o root -g root -m 0755 \
  "$helper_source" \
  /usr/local/libexec/arch-setup-led-control
sudo install -D -o root -g root -m 0440 \
  "$sudoers_source" \
  /etc/sudoers.d/arch-setup-led-control
sudo install -Dm644 \
  "$repo_root/system/polkit-1/rules.d/50-arch-setup-desktop.rules" \
  /etc/polkit-1/rules.d/50-arch-setup-desktop.rules

echo 'Installed no-prompt permissions for desktop quick controls and Lenovo LED control.'
