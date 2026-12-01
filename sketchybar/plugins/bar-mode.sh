#!/bin/bash
# which bar goes where: a screen under 2100 pt wide (the laptop) only has room for a minimal bar,
# a portrait one for a reduced bar (like DP-1 in waybar/config.jsonc)
# bar-mode.sh get        print full / portrait / minimal (no wide screen at all: portrait if there is one, else minimal), for sketchybarrc
# bar-mode.sh wide       the wide displays, as "2,3"
# bar-mode.sh narrow     the narrow displays (the laptop), one per line
# bar-mode.sh portrait   the portrait displays, one per line
# bar-mode.sh landscape  all but the portrait displays, as "1,2"
# no argument (display_change, space_change): reload the bar when screens came or went, or spaces moved to / off the laptop
# and new wallpapers when screens came or went (mac_stuff/random-wallpaper.sh picks them by display shape)
# to try the minimal bar by hand: echo minimal > $TMPDIR/sketchybar-bar-mode.force; sketchybar --reload (rm the file to go back)

export PATH="/opt/homebrew/bin:$PATH"
state=${TMPDIR:-/tmp}/sketchybar-bar-mode

displays=$(sketchybar --query displays)
# no answer while the bar is still loading: deciding on that would reload the bar forever
[ "$(jq 'length' <<< "$displays" 2>/dev/null)" -gt 0 ] 2>/dev/null || exit 0
wide=$(jq -r '[.[] | select(.frame.w >= 2100 and .frame.w >= .frame.h) | ."arrangement-id"] | join(",")' <<< "$displays")
narrow=$(jq -r '.[] | select(.frame.w < 2100 and .frame.w >= .frame.h) | ."arrangement-id"' <<< "$displays")
portrait=$(jq -r '.[] | select(.frame.h > .frame.w) | ."arrangement-id"' <<< "$displays")
landscape=$(jq -r '[.[] | select(.frame.w >= .frame.h) | ."arrangement-id"] | join(",")' <<< "$displays")
mode=full
[ -z "$wide" ] && mode=minimal
[ -z "$wide" ] && [ -n "$portrait" ] && mode=portrait
[ -f "$state.force" ] && mode=$(cat "$state.force")
# the spaces on the narrow and portrait displays: macos moves spaces between screens a moment after one comes or goes
spaces_on() {
  jq -r --arg n "$1" '($n | split("\n")) as $d | [.[] | select((.index | tostring) as $i | $d | index($i)) | .spaces[]] | join(" ")' <<< "$yabai_displays"
}
yabai_displays=$(yabai -m query --displays)
laptop_spaces=$(spaces_on "$narrow")
spaces=$(spaces_on "$narrow"$'\n'"$portrait")
[ -n "$narrow$portrait" ] && [ -z "$spaces" ] && exit 0
screens=$(jq -c '[.[] | [."arrangement-id", (.frame.w | floor)]]' <<< "$displays")
now="$mode $screens $spaces"

case $1 in
  get)    echo "$now" > "$state"; echo "$narrow" > "$state.narrow"; echo "$portrait" > "$state.portrait"; echo "$spaces" > "$state.spaces"
          echo "$laptop_spaces" > "$state.laptop-spaces"; echo "$screens" > "$state.screens"; echo "$mode" ;;
  wide)   echo "$wide" ;;
  narrow) echo "$narrow" ;;
  portrait)  echo "$portrait" ;;
  landscape) echo "$landscape" ;;
  *)      if [ "$(cat "$state.screens" 2>/dev/null)" != "$screens" ]; then
            echo "$screens" > "$state.screens"
            # a moment later: the spaces have to settle on their screens first
            (sleep 3; launchctl kickstart "gui/$(id -u)/com.user.random-wallpaper") > /dev/null 2>&1 &
          fi
          [ "$(cat "$state" 2>/dev/null)" = "$now" ] || sketchybar --reload ;;
esac
