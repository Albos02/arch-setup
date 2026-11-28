#!/usr/bin/env bash
# Shell utilities, file sharing, printing, VPN and hardware helpers.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install extra utilities (shell tools, sharing, printing, VPN)?' no; then
  install_from_list "$repo_root/packages/utilities.txt"
  echo 'Extra utilities installed.'
else
  echo 'Skipped: extra utilities'
fi
