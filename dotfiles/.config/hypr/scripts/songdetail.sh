#!/bin/bash
# Simple now-playing stub for hyprlock (avoids missing-file errors)
if command -v playerctl >/dev/null 2>&1; then
  status=$(playerctl status 2>/dev/null)
  if [ "$status" = "Playing" ] || [ "$status" = "Paused" ]; then
    playerctl metadata --format '{{artist}} - {{title}}' 2>/dev/null
  fi
fi
