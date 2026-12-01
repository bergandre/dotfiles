#!/bin/bash
# magic scratchpad: the mac stand-in for hyprland's special:magic (SUPER+S there, hyper+s here)
# one key shows / hides all of them on the current space; on the work mac that is just teams
# magic.sh | magic.sh recover (windows stuck out of sight after a yabai restart)

export PATH="/opt/homebrew/bin:$PATH"

[ "$1" = recover ] && exec yabai -m window --scratchpad recover

# label|app|grid rows:cols:x:y:w:h
pads="teams|Microsoft Teams|20:20:2:1:16:18"

# a pad takes the first window of its app; yabai floats a scratchpad window by itself
wins=$(yabai -m query --windows)
while IFS='|' read -r label app grid; do
  [ -n "$(jq -r --arg l "$label" '.[] | select(.scratchpad == $l) | .id' <<< "$wins")" ] && continue
  id=$(jq -r --arg a "$app" '[.[] | select(.app == $a and .scratchpad == "" and .subrole == "AXStandardWindow")][0].id // empty' <<< "$wins")
  [ -n "$id" ] && yabai -m window "$id" --scratchpad "$label"
done <<< "$pads"

# any of them on screen: hide those; none: bring them all here and lay them out
wins=$(yabai -m query --windows)
visible=$(jq -r '.[] | select(.scratchpad != "" and ."is-visible") | .scratchpad' <<< "$wins")
if [ -n "$visible" ]; then
  for label in $visible; do yabai -m window --toggle "$label"; done
  exit 0
fi

first=
while IFS='|' read -r label app grid; do
  id=$(jq -r --arg l "$label" '.[] | select(.scratchpad == $l) | .id' <<< "$wins")
  [ -z "$id" ] && continue
  yabai -m window --toggle "$label"
  yabai -m window "$id" --grid "$grid"
  [ -z "$first" ] && first=$id
done <<< "$pads"
[ -n "$first" ] && yabai -m window --focus "$first"
