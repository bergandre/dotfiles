#!/bin/bash
# Lock the screen. The idle override (waybar idle button) stops hypridle, so while
# locked start it again to let the screen turn off, and restore the override on unlock.
pidof hyprlock && exit

if systemctl --user is-active -q hypridle; then
  exec hyprlock
fi

systemctl --user start hypridle
hyprlock
systemctl --user stop hypridle
pkill -RTMIN+10 waybar
