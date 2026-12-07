#!/bin/bash
# now playing from spotify: the mac port of waybar/scripts/music.sh
# "artist-title" (sketchybar scrolls it), position/length and volume; greyed out when paused
# while playing the icon is the equalizer from cava (music-bars.sh)

NAME=${NAME:-music}
sep=$'\x1f'

spotify() { osascript -e "tell application id \"com.spotify.client\" to $1" 2>/dev/null; }

# asking a closed spotify anything would launch it
if ! pgrep -xq Spotify; then
  rm -f /tmp/sketchybar-music-playing
  sketchybar --set "$NAME" drawing=off --set "$NAME.info" drawing=off
  exit 0
fi

# scroll on the item: volume, 5 per notch like the linux bar
if [ "$SENDER" = mouse.scrolled ]; then
  step=5; [ "${SCROLL_DELTA:-0}" -lt 0 ] && step=-5
  spotify "set sound volume to (sound volume + $step + 1)"
fi

IFS=$sep read -r status artist title pos len vol < <(
  spotify "return (player state as text) & \"$sep\" & artist of current track & \"$sep\" & name of current track & \"$sep\" & ((player position) div 1) & \"$sep\" & ((duration of current track) div 1000) & \"$sep\" & sound volume"
)
if [ -z "$status" ] || [ "$status" = stopped ]; then
  rm -f /tmp/sketchybar-music-playing
  sketchybar --set "$NAME" drawing=off --set "$NAME.info" drawing=off
  exit 0
fi

mmss() { printf '%d:%02d' $(( $1 / 60 )) $(( $1 % 60 )); }

source "$HOME/.config/sketchybar/colors.sh"
# playing: the icon is the equalizer, drawn by music-bars.sh (cava) until the playing flag goes
if [ "$status" = playing ]; then
  color=$LABEL_COLOR
  touch /tmp/sketchybar-music-playing
  nohup "$HOME/.config/sketchybar/plugins/music-bars.sh" > /dev/null 2>&1 &
else
  icon="󰏤"; color=$GREY
  rm -f /tmp/sketchybar-music-playing
fi

# the title is only set when it changes: a set restarts the scroll
name="$artist-$title"
args=(--set "$NAME" drawing=on ${icon:+icon="$icon"} icon.color=$color label.color=$color)
[ "$(sketchybar --query "$NAME" | jq -r '.label.value')" != "$name" ] && args+=(label="$name")
args+=(--set "$NAME.info" drawing=on label="$(mmss "$pos")/$(mmss "$len")  󰕾 $vol%" label.color=$color)
sketchybar "${args[@]}"
