#!/bin/bash
if /home/albos02/.config/waybar/tablet-mode.sh; then
  /home/albos02/.config/waybar/drag-slider.py brightness
else
  brightnessctl set +10%
fi
