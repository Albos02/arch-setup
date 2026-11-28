#!/usr/bin/env bash
# Game launchers.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install games (Heroic, Steam, Minecraft Launcher)?' no; then
  install_from_list "$repo_root/packages/games.txt"
  echo 'Game launchers installed.'
else
  echo 'Skipped: game launchers'
fi
