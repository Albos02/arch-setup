#!/usr/bin/env bash
# Keep X11 apps usable from Hyprland's Xwayland and make `xauth` quiet.
# `xauth generate` prints "file ~/.Xauthority does not exist" when it has no
# file to read first, so create the file before adding the cookie.
set -euo pipefail

if ! command -v xauth >/dev/null; then
  echo 'Skipping X11 setup: install the core packages first (xorg-xauth).' >&2
  exit 0
fi

auth=${XAUTHORITY:-$HOME/.Xauthority}
shown=${auth/#$HOME/~}
if [[ ! -e $auth ]]; then
  install -m 600 /dev/null -- "$auth"
  echo "Created $shown"
fi
# Keep the cookie file private even if it already existed with other modes.
chmod 600 -- "$auth"

# Hyprland runs Xwayland (normally on :0) for X11 apps. Adding a cookie needs a
# reachable server, so stay non-fatal when run from a TTY or over SSH.
display=${DISPLAY:-:0}
if xauth -f "$auth" generate "$display" . trusted >/dev/null 2>&1; then
  echo "X11 display $display authorized for $(id -un)."
else
  echo "No reachable X server on $display yet; $shown is ready for when one starts."
fi
