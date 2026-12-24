#!/usr/bin/env bash
# Media playback and music apps.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install media apps (VLC, cliamp, OBS Studio)?' no; then
  install_from_list "$repo_root/packages/media.txt"
  echo 'Media apps installed.'
else
  echo 'Skipped: media apps'
fi
