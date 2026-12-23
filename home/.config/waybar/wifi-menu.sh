#!/usr/bin/env bash

script_dir=$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)
gate="$script_dir/ethernet-gate.sh"
eth_marker="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/waybar-ethernet-blocked"

active=$(nmcli -t -f ACTIVE,SSID device wifi list | awk -F: '$1=="yes" {print $2; exit}')

list=$(nmcli -t -f SSID,SIGNAL device wifi list | awk -F: '$1!="" && !seen[$1]++ {printf "%s  [%s%%]\n", $1, $2}')

if [ -e "$eth_marker" ]; then
  eth_entry="Ethernet: blocked (click to allow)"
else
  eth_entry="Ethernet: allowed (click to block)"
fi

entries="$list\nDisconnect\n$eth_entry"

selected=$(echo -e "$entries" | wofi --dmenu --prompt "Wi-Fi" --width 400 --height 400)

if [ -z "$selected" ]; then
  exit 1
fi

if [ "$selected" = "$eth_entry" ]; then
  if [ -e "$eth_marker" ]; then
    action=unblock
    verb="enabled"
  else
    action=block
    verb="disabled"
  fi

  if [ ! -x "$gate" ]; then
    notify-send -u critical "Wi-Fi" "Ethernet helper not found: $gate"
    exit 1
  fi

  if output=$("$gate" "$action" 2>&1); then
    if [ -n "$output" ]; then
      notify-send "Wi-Fi" "Ethernet $verb ($output)"
    else
      notify-send "Wi-Fi" "Ethernet $verb"
    fi
  else
    rc=$?
    case "$rc" in
      2) notify-send -u critical "Wi-Fi" "No wired Ethernet interface found" ;;
      126 | 127) notify-send -u critical "Wi-Fi" "Ethernet toggle cancelled" ;;
      *) notify-send -u critical "Wi-Fi" "Failed to change Ethernet state${output:+: $output}" ;;
    esac
    exit 1
  fi
  exit 0
fi

if [ "$selected" = "Disconnect" ]; then
  if nmcli connection down "$active" >/dev/null 2>&1; then
    notify-send "Wi-Fi" "Disconnected from $active"
  else
    notify-send -u critical "Wi-Fi" "Failed to disconnect"
  fi
  exit 0
fi

ssid="${selected%%  [*}"

if [ "$ssid" = "$active" ]; then
  notify-send "Wi-Fi" "Already connected to $ssid"
  exit 0
fi

if nmcli connection up "$ssid" >/dev/null 2>&1; then
  notify-send "Wi-Fi" "Connected to $ssid"
  exit 0
fi

password=$(echo "" | wofi --dmenu --password --prompt "Password for $ssid")
if [ -z "$password" ]; then
  exit 1
fi

if nmcli device wifi connect "$ssid" password "$password" >/dev/null 2>&1; then
  notify-send "Wi-Fi" "Connected to $ssid"
else
  notify-send -u critical "Wi-Fi" "Failed to connect to $ssid"
  exit 1
fi
