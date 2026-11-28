#!/usr/bin/env bash
# Web browsers.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install browsers (Firefox, Brave)?' no; then
  install_from_list "$repo_root/packages/browsers.txt"
  echo 'Browsers installed.'
else
  echo 'Skipped: browsers'
fi
