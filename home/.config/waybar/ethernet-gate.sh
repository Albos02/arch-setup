#!/usr/bin/env bash
# Keep wired interfaces disconnected while Wi-Fi-only mode is active.
# The marker is session-runtime state, so Ethernet is restored after a reboot.

set -uo pipefail

MARKER="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/waybar-ethernet-blocked"

usage() {
  echo "usage: ${0##*/} block|unblock|status" >&2
  exit 64
}

case "${1:-}" in
  block | unblock | status) ;;
  *) usage ;;
esac

# Physical wired NICs: have a device symlink, are ARPHRD_ETHER, and are not wireless.
wired_ifaces() {
  local dir name
  for dir in /sys/class/net/*; do
    name=${dir##*/}
    [ "$name" = lo ] && continue
    [ -e "$dir/device" ] || continue
    [ -e "$dir/wireless" ] && continue
    [ -e "$dir/phy80211" ] && continue
    [ "$(cat "$dir/type" 2>/dev/null)" = "1" ] || continue
    printf '%s\n' "$name"
  done
}

do_block() {
  local ifaces=() iface failed=0
  mapfile -t ifaces < <(wired_ifaces)
  if [ "${#ifaces[@]}" -eq 0 ]; then
    echo "no wired Ethernet interface found" >&2
    return 2
  fi

  for iface in "${ifaces[@]}"; do
    # It is fine if the link was already disconnected.
    nmcli device disconnect "$iface" >/dev/null 2>&1 || true
    if ! nmcli device set "$iface" managed no; then
      echo "could not unmanage $iface" >&2
      failed=1
    fi
  done

  if [ "$failed" -eq 0 ]; then
    : >"$MARKER" || {
      echo "could not record Ethernet state in $MARKER" >&2
      return 1
    }
    printf '%s\n' "${ifaces[*]}"
    return 0
  fi
  return 1
}

do_unblock() {
  local ifaces=() iface failed=0
  mapfile -t ifaces < <(wired_ifaces)

  for iface in "${ifaces[@]}"; do
    if ! nmcli device set "$iface" managed yes; then
      echo "could not manage $iface" >&2
      failed=1
      continue
    fi
    # A disconnected cable or unavailable profile should not prevent re-enabling
    # NetworkManager management of this interface.
    nmcli device connect "$iface" >/dev/null 2>&1 || true
  done

  if [ "$failed" -eq 0 ]; then
    rm -f "$MARKER"
    printf '%s\n' "${ifaces[*]}"
  fi
  return "$failed"
}

do_status() {
  local ifaces=()
  mapfile -t ifaces < <(wired_ifaces)
  if [ -e "$MARKER" ]; then
    printf 'blocked: %s\n' "${ifaces[*]:-none}"
  else
    printf 'allowed: %s\n' "${ifaces[*]:-none}"
  fi
}

case "$1" in
  status) do_status ;;
  block) do_block ;;
  unblock) do_unblock ;;
esac
