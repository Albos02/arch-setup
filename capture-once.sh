#!/usr/bin/env bash
# Bootstrap this repository from the current machine. Never overwrite repo edits.
# Newly authored repo scripts need no corresponding source file in $HOME.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ $(id -un) != albos02 || $EUID -eq 0 ]]; then
  echo 'Run as albos02, without sudo.' >&2
  exit 1
fi
while IFS= read -r name || [[ -n $name ]]; do
  [[ -z $name || $name == \#* ]] && continue
  source_file="$HOME/$name"
  dest="$root/home/$name"
  if [[ -e $dest || -L $dest ]]; then
    echo "Already captured: $name"
  elif [[ -f $source_file && ! -L $source_file ]]; then
    mkdir -p -- "$(dirname -- "$dest")"
    cp -p -- "$source_file" "$dest"
    echo "Captured: $name"
  else
    echo "Missing or linked source: $source_file" >&2
    exit 1
  fi
done < "$root/managed-files.txt"
echo 'Capture complete. Review home/ before sharing it.'
