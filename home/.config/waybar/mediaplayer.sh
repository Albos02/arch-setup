#!/bin/bash

if ! command -v playerctl &> /dev/null; then
  echo '{"text": "", "class": "hidden"}'
  exit 0
fi

status=$(playerctl status 2>/dev/null)

if [ "$status" = "Playing" ] || [ "$status" = "Paused" ]; then
  player=$(playerctl metadata --format "{{playerName}}" 2>/dev/null)
  artist=$(playerctl metadata --format "{{artist}}" 2>/dev/null)
  title=$(playerctl metadata --format "{{title}}" 2>/dev/null)

  if [ ${#title} -gt 30 ]; then
    title="${title:0:27}..."
  fi

  if [ -n "$artist" ]; then
    text="$artist - $title"
  else
    text="$title"
  fi

  case "$player" in
    spotify*) icon="" ;;
    firefox*) icon="" ;;
    chromium*) icon="" ;;
    mpv*) icon="" ;;
    *) icon="" ;;
  esac

  if [ "$status" = "Paused" ]; then
    echo "{\"text\":\"$icon $text\",\"class\":\"paused\"}"
  else
    echo "{\"text\":\"$icon $text\",\"class\":\"playing\"}"
  fi
else
  echo '{"text": "", "class": "hidden"}'
fi
