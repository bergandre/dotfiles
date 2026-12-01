#!/bin/bash
# cisco secure client state: green connected, red disconnected, orange in between (connecting, reconnecting..)
# the cli takes ~3 s to answer, hence its own item instead of a line in net.sh

source "$HOME/.config/sketchybar/colors.sh"
state=$(/opt/cisco/secureclient/bin/vpn state 2>/dev/null | awk '/state:/ { s = $NF } END { print s }')

case $state in
  Connected)       color=$GREEN ;;
  Disconnected|"") color=$RED  ;;
  *)               color=$ORANGE ;;
esac

sketchybar --set "$NAME" icon.color=$color
