#!/usr/bin/env bash
# Network diagnostics, packet analysis and security testing tools.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install network / hacking tools (Nmap, Wireshark, Aircrack-ng, Hashcat)?' no; then
  install_from_list "$repo_root/packages/network-hacking.txt"
  echo 'Network / hacking tools installed.'
else
  echo 'Skipped: network / hacking tools'
fi
