#!/bin/bash
TP=/sys/devices/platform/thinkpad_acpi/hotkey_tablet_mode
if [ -r "$TP" ]; then
  [ "$(cat "$TP")" = "1" ] && exit 0 || exit 1
fi

ANGLES=$(find /sys/bus/iio/devices/iio:device*/in_angl*_raw 2>/dev/null)
for f in $ANGLES; do
  label="$(echo "$f" | sed 's/_raw$/_label/')"
  [ -r "$label" ] && name="$(cat "$label")" || name=""
  [ "$name" = "hinge" ] && hinge=$(cat "$f" 2>/dev/null)
  [ "$name" = "screen" ] && screen=$(cat "$f" 2>/dev/null)
done
SCALE=$(cat /sys/bus/iio/devices/iio:device*/in_angl_scale 2>/dev/null || echo "1")
if [ -n "$hinge" ]; then
  deg=$(echo "$hinge * $SCALE" | bc 2>/dev/null | cut -d. -f1)
  [ -n "$deg" ] && [ "$deg" -gt 180 ] 2>/dev/null && exit 0
fi

exit 1
