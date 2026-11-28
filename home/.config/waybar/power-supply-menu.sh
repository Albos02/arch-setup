#!/usr/bin/env bash

entries="Power Supply Info\nPower Supply History - Terminal\nPower Supply History - Browser"

selected=$(echo -e "$entries" | wofi --dmenu --prompt "Power Supply" --width 300 --height 160)

case "$selected" in
  "Power Supply Info")
    foot -e sh -c 'cat /sys/class/power_supply/*/uevent 2>/dev/null; echo; read -p "Press Enter to close..."'
    ;;
  "Power Supply History - Terminal")
    foot -e ~/.config/waybar/power-history
    ;;
  "Power Supply History - Browser")
    ~/.config/waybar/power-history --browser
    ;;
esac
