#!/bin/bash
if /home/albos02/.config/waybar/tablet-mode.sh; then
  /home/albos02/.config/waybar/drag-slider.py volume
else
  pactl set-sink-mute @DEFAULT_SINK@ toggle
fi
