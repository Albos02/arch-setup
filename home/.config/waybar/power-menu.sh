#!/usr/bin/env bash

entries="⏻ Shutdown\n Reboot\n󰒲 Suspend\n󰋊 Hibernate\n󰍃 Log Out\n󰌾 Lock"
if compgen -G '/sys/class/backlight/*/brightness' >/dev/null; then
  entries+="\n󰌵 Screen OFF"
fi

selected=$(echo -e "$entries" | wofi --dmenu --prompt "Power Menu" --width 250 --height 290 --cache-file /dev/null)

case "$selected" in
  "⏻ Shutdown")
    systemctl poweroff
    ;;
  " Reboot")
    systemctl reboot
    ;;
  "󰒲 Suspend")
    systemctl suspend
    ;;
  "󰋊 Hibernate")
    systemctl hibernate
    ;;
  "󰍃 Log Out")
    loginctl terminate-user "$USER"
    ;;
  "󰌾 Lock")
    swaylock --config "$HOME/.config/arch-setup/swaylock.conf"
    ;;
  "󰌵 Screen OFF")
    "$HOME/.local/bin/brightness-zero"
    ;;
esac
