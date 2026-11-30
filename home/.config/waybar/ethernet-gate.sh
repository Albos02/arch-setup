#!/usr/bin/env bash
# Enforce "Wi-Fi only" mode by cutting every wired (non-wireless) interface.
#
# Lowest practical level:
#   1. nftables drops all traffic in/out/forward on the wired interface(s)
#   2. NetworkManager is told to stop managing them (no auto-reconnect)
#   3. the link itself is set administratively down (L2 cut)
#
# State is runtime-only and lives in /run, so a reboot restores Ethernet.

set -uo pipefail

TABLE="waybar_eth_block"
MARKER="/run/waybar-ethernet-blocked"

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

nft_cleanup() {
  command -v nft >/dev/null 2>&1 || return 0
  nft list table inet "$TABLE" >/dev/null 2>&1 || return 0
  nft delete table inet "$TABLE" >/dev/null 2>&1 || true
}

# Best-effort packet filter backstop so traffic stays dead even if something
# brings the link back up (e.g. NetworkManager restarts).
nft_block() {
  local iface
  command -v nft >/dev/null 2>&1 || { echo "nft not found, skipping packet filter" >&2; return 0; }

  nft_cleanup
  if ! nft add table inet "$TABLE" ||
     ! nft "add chain inet $TABLE inbound   { type filter hook input priority 0; policy accept; }" ||
     ! nft "add chain inet $TABLE outbound  { type filter hook output priority 0; policy accept; }" ||
     ! nft "add chain inet $TABLE forwarded { type filter hook forward priority 0; policy accept; }"; then
    echo "failed to install nftables block" >&2
    return 1
  fi

  for iface in "$@"; do
    nft "add rule inet $TABLE inbound   iifname \"$iface\" drop" || return 1
    nft "add rule inet $TABLE outbound  oifname \"$iface\" drop" || return 1
    nft "add rule inet $TABLE forwarded iifname \"$iface\" drop" || return 1
    nft "add rule inet $TABLE forwarded oifname \"$iface\" drop" || return 1
  done
}

do_block() {
  local ifaces=() iface applied=0 failed=0

  mapfile -t ifaces < <(wired_ifaces)
  if [ "${#ifaces[@]}" -eq 0 ]; then
    echo "no wired Ethernet interface found" >&2
    return 2
  fi

  if nft_block "${ifaces[@]}"; then
    applied=1
  else
    failed=1
  fi

  for iface in "${ifaces[@]}"; do
    timeout 15 nmcli device disconnect "$iface" >/dev/null 2>&1 || true
    if timeout 10 nmcli device set "$iface" managed no >/dev/null 2>&1; then
      applied=1
    else
      failed=1
    fi
    if ip link set dev "$iface" down; then
      applied=1
    else
      failed=1
    fi
  done

  if [ "$applied" -eq 1 ]; then
    : >"$MARKER"
    chmod 644 "$MARKER"
    printf '%s\n' "${ifaces[*]}"
    [ "$failed" -eq 1 ] && echo "some steps failed; Ethernet is still cut" >&2
    return 0
  fi

  echo "failed to block Ethernet" >&2
  return 1
}

do_unblock() {
  local ifaces=() iface rc=0

  mapfile -t ifaces < <(wired_ifaces)

  nft_cleanup

  for iface in "${ifaces[@]}"; do
    ip link set dev "$iface" up || rc=1
    timeout 10 nmcli device set "$iface" managed yes >/dev/null 2>&1 || rc=1
    timeout 15 nmcli device connect "$iface" >/dev/null 2>&1 || true
  done

  rm -f "$MARKER"
  [ "$rc" -eq 0 ] && printf '%s\n' "${ifaces[*]}"
  return "$rc"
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

if [ "${1:-}" = "status" ]; then
  do_status
  exit 0
fi

# Re-exec with root if needed (prefers passwordless sudo, falls back to pkexec).
if [ "$(id -u)" -ne 0 ]; then
  self=$(readlink -f -- "$0")
  if sudo -n true 2>/dev/null; then
    exec sudo -n "$self" "$@"
  fi
  if command -v pkexec >/dev/null 2>&1; then
    exec pkexec "$self" "$@"
  fi
  echo "root privileges required (no passwordless sudo and no pkexec)" >&2
  exit 4
fi

case "${1:-}" in
  block) do_block ;;
  unblock) do_unblock ;;
esac
