#!/bin/bash
# idle override: the mac port of waybar/scripts/idle-toggle.sh
# no arg shows the state, "toggle" flips it: a running "caffeinate -d" keeps the display awake

NAME=${NAME:-idle}

if [ "$1" = toggle ]; then
  if pgrep -qf "caffeinate -d -t 86400"; then
    pkill -f "caffeinate -d -t 86400"
  else
    # -t: gives up after a day, so a forgotten override does not keep the screen on forever
    nohup caffeinate -d -t 86400 > /dev/null 2>&1 &
  fi
  sleep 0.1
fi

source "$HOME/.config/sketchybar/colors.sh"
if pgrep -qf "caffeinate -d -t 86400"; then
  sketchybar --set "$NAME" icon="󰛊" icon.color=$ORANGE
else
  sketchybar --set "$NAME" icon="󰾪" icon.color=$ICON_COLOR
fi
