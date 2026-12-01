#!/bin/bash
# title of the focused window (yabai signals trigger window_focus, see .yabairc)

# no title on the laptop screen: no room for it there (the list is written by bar-mode.sh)
win=$(yabai -m query --windows --window 2>/dev/null)
title=$(jq -r '.title // empty' <<< "$win")
display=$(jq -r '.display // empty' <<< "$win")
grep -qx "$display" "${TMPDIR:-/tmp}/sketchybar-bar-mode.narrow" 2>/dev/null && title=
# no app name on a portrait screen: the title is enough there
app=on
[ -n "$display" ] && grep -qx "$display" "${TMPDIR:-/tmp}/sketchybar-bar-mode.portrait" 2>/dev/null && app=off
sketchybar --set front_app drawing=$app
if [ -n "$title" ]; then
  sketchybar --set "$NAME" label="$title" drawing=on
else
  sketchybar --set "$NAME" drawing=off
fi
