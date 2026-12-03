#!/bin/bash
# idle override, the mac take on waybar/scripts/idle-toggle.sh: a loop presses f13 every 3 min so the mac never goes idle
# no arg paints the state (green on, red off), "toggle" flips it, "loop" is the loop itself

source "$HOME/.config/sketchybar/colors.sh"
pidfile=/tmp/sketchybar-idle.pid

if [ "$1" = loop ]; then
  while :; do
    osascript -e 'tell application "System Events" to key code 105' # f13
    sleep 180
  done
fi

pid=$(cat "$pidfile" 2>/dev/null)
[ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || pid=

if [ "$1" = toggle ]; then
  if [ -n "$pid" ]; then
    pkill -P "$pid" # the sleep it is waiting on
    kill "$pid"
    rm -f "$pidfile"
    pid=
  else
    nohup "$0" loop > /dev/null 2>&1 &
    pid=$!
    echo $pid > "$pidfile"
  fi
fi

if [ -n "$pid" ]; then
  icon=$(printf '\xf3\xb0\x9b\x8a') # nf-md-coffee
  color=$GREEN
else
  icon=$(printf '\xf3\xb0\xbe\xaa') # nf-md-coffee_off
  color=$RED
fi

sketchybar --set "${NAME:-idle}" icon="$icon" icon.color=$color
