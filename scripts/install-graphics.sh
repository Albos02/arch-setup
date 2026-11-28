#!/usr/bin/env bash
# Graphics, design and 3D tools.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install graphics tools (Blender, Inkscape, Bambu Studio)?' no; then
  install_from_list "$repo_root/packages/graphics.txt"
  echo 'Graphics tools installed.'
else
  echo 'Skipped: graphics tools'
fi
