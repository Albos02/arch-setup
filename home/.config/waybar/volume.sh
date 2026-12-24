#!/usr/bin/env bash
VOL=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -Po '\d+(?=%)' | head -1)
MUTED=$(pactl get-sink-mute @DEFAULT_SINK@ | grep -q 'yes' && echo true || echo false)
VOL=${VOL:-0}
DEFAULT_SINK=$(pactl get-default-sink 2>/dev/null)
OUTPUT=$(pactl -f json list sinks 2>/dev/null |
  jq -r --arg sink "$DEFAULT_SINK" '.[] | select(.name == $sink) | .description // .name' |
  head -1)
OUTPUT=${OUTPUT:-Unavailable}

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

jq -nc --arg text "$TEXT" --arg tooltip "$TOOLTIP"$'\n'"Output: $OUTPUT" \
  --argjson percentage "$VOL" --arg class "$CLASS" \
  '{text: $text, tooltip: $tooltip, percentage: $percentage, class: $class}'
