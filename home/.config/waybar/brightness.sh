#!/bin/bash
VAL=$(brightnessctl get)
MAX=$(brightnessctl max)
PERCENT=$((VAL * 100 / MAX))

if [ "$PERCENT" -lt 25 ]; then
  ICON="󰃞"
elif [ "$PERCENT" -lt 50 ]; then
  ICON="󰃝"
elif [ "$PERCENT" -lt 75 ]; then
  ICON="󰃟"
else
  ICON="󰃠"
fi

TEXT="${ICON} ${PERCENT}%"
TOOLTIP="Brightness: ${PERCENT}%"

echo "{\"text\": \"${TEXT}\", \"tooltip\": \"${TOOLTIP}\", \"percentage\": ${PERCENT}}"
