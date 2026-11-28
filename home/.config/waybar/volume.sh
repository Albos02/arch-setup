#!/bin/bash
VOL=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -Po '\d+(?=%)' | head -1)
MUTED=$(pactl get-sink-mute @DEFAULT_SINK@ | grep -q 'yes' && echo true || echo false)

if [ "$MUTED" = "true" ]; then
  TEXT=" ${VOL}%"
  TOOLTIP="Volume: ${VOL}% (muted)"
  CLASS="muted"
else
  if [ "$VOL" -lt 33 ]; then
    ICON=""
  elif [ "$VOL" -lt 66 ]; then
    ICON=""
  else
    ICON=""
  fi
  TEXT="${ICON} ${VOL}%"
  TOOLTIP="Volume: ${VOL}%"
  CLASS=""
fi

echo "{\"text\": \"${TEXT}\", \"tooltip\": \"${TOOLTIP}\", \"percentage\": ${VOL}, \"class\": \"${CLASS}\"}"
