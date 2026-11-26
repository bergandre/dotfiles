#!/bin/bash
# what the default route goes through: vpn, wifi, ethernet or nothing

source "$HOME/.config/sketchybar/colors.sh"
dev=$(route -n get default 2>/dev/null | awk '/interface:/ { print $2 }')
wifi=$(networksetup -listallhardwareports | awk '/Wi-Fi/ { getline; print $2 }')

color=$ICON_COLOR
case $dev in
  "")     icon="󰤮"; color=$RED ;;
  utun*)  icon="󰖂" ;;
  "$wifi") icon="󰖩" ;;
  *)      icon="󰈀" ;;
esac

sketchybar --set "$NAME" icon="$icon" icon.color=$color
