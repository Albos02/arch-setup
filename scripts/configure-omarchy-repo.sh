#!/usr/bin/env bash
# Add Omarchy's stable package repository, used for apps such as omacalc.
set -euo pipefail

if pacman-conf --repo-list 2>/dev/null | grep -Fxq omarchy; then
  echo 'Omarchy package repository is already configured.'
  exit 0
fi

echo 'Adding the Omarchy stable package repository to /etc/pacman.conf...'
sudo tee -a /etc/pacman.conf >/dev/null <<'EOF'

# Added by arch-setup for Omarchy applications such as omacalc.
[omarchy]
SigLevel = Optional TrustAll
Server = https://pkgs.omarchy.org/stable/$arch
EOF
