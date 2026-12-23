#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

sudo install -Dm644 \
  "$repo_root/system/polkit-1/rules.d/50-arch-setup-desktop.rules" \
  /etc/polkit-1/rules.d/50-arch-setup-desktop.rules

echo 'Installed no-prompt permissions for desktop quick controls.'
