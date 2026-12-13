#!/usr/bin/env bash
# Office and document tools.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install office tools (LibreOffice, omawrite, omacalc, AsciiDoc)?' no; then
  install_from_list "$repo_root/packages/office.txt"
  echo 'Office tools installed.'
else
  echo 'Skipped: office tools'
fi
