#!/usr/bin/env bash
# Editors, language runtimes, Android tools and local AI.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

if confirm 'Install development tools (editors, runtimes, Android, Ollama)?' no; then
  install_from_list "$repo_root/packages/development.txt"
  echo 'Development tools installed.'
else
  echo 'Skipped: development tools'
fi
