#!/usr/bin/env bash

active=$(nmcli -t -f ACTIVE,SSID device wifi list | awk -F: '$1=="yes" {print $2; exit}')

list=$(nmcli -t -f SSID,SIGNAL device wifi list | awk -F: '$1!="" && !seen[$1]++ {printf "%s  [%s%%]\n", $1, $2}')

entries="$list\nDisconnect"

selected=$(echo -e "$entries" | wofi --dmenu --prompt "Wi-Fi" --width 400 --height 400)

if [ -z "$selected" ]; then
  exit 1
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
