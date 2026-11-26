#!/bin/bash
# title of the focused window (yabai signals trigger window_focus, see .yabairc)

title=$(yabai -m query --windows --window 2>/dev/null | jq -r '.title // empty')
if [ -n "$title" ]; then
  sketchybar --set "$NAME" label="$title" drawing=on
else
  sketchybar --set "$NAME" drawing=off
fi
