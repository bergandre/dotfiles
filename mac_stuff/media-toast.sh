#!/bin/bash
# media keys with a toast: the mac port of waybar/scripts/media-toast.sh, shown through hammerspoon
# media-toast.sh music next | media-toast.sh now position 5+
# music = spotify (applescript), now = whatever macos says is now playing (media-control)

export PATH="/opt/homebrew/bin:$PATH"
# work proxy etc: scripts started by sketchybar / skhd do not get the zsh environment
[ -f "$HOME/.config/sketchybar/env.local" ] && source "$HOME/.config/sketchybar/env.local"
target=$1; shift
art_dir=${TMPDIR:-/tmp}/media-art
sep=$'\x1f'

spotify() { osascript -e "tell application id \"com.spotify.client\" to $1" 2>/dev/null; }

# status, artist, title, cover (url for spotify, file for the rest), volume 0-100
meta() {
  if [ "$target" = music ]; then
    spotify "return (player state as text) & \"$sep\" & artist of current track & \"$sep\" & name of current track & \"$sep\" & artwork url of current track & \"$sep\" & sound volume"
  else
    media-control get | jq -r --arg s "$sep" '[(if .playing then "playing" else "paused" end), .artist // "", .title // "", "", ""] | join($s)'
  fi
}

run() {
  if [ "$target" = music ]; then
    case $1 in
      play-pause) spotify playpause ;;
      next)       spotify "next track" ;;
      previous)   spotify "previous track" ;;
      # volume 10+ / 10-; the extra 1: spotify lands one below whatever it is told
      volume)     spotify "set sound volume to (sound volume ${2: -1} ${2%[+-]} + 1)" ;;
    esac
  else
    case $1 in
      play-pause) media-control toggle-play-pause ;;
      next)       media-control next-track ;;
      previous)   media-control previous-track ;;
      # position 5+ / 5-: media-control only seeks to absolute seconds
      position)
        now=$(media-control get --now | jq -r '.elapsedTimeNow // .elapsedTime // empty')
        [ -z "$now" ] && return 1
        media-control seek "$(awk "BEGIN { t = $now ${2: -1} ${2%[+-]}; print (t < 0 ? 0 : t) }")" ;;
    esac
  fi
}

# macos has one now playing slot, owned by whoever started playing last
# while spotify holds it these keys would hit spotify instead of the browser: say so and leave it alone
app=
if [ "$target" != music ]; then
  app=$(media-control get | jq -r '.parentApplicationBundleIdentifier // .bundleIdentifier // empty')
  if [ "$app" = com.spotify.client ]; then
    toast=${TMPDIR:-/tmp}/toast-media-$target.json
    jq -n --arg id "media-$target" '{id: $id, head: "󰝛  Now Playing is Spotify", body: "these keys can not reach the browser\nuse hyper + arrows / space"}' > "$toast"
    "${0%/*}/toast.sh" "$toast"
    exit 0
  fi
  app=${app##*.}
fi

before=$(meta | cut -d "$sep" -f 1-3)
run "$@" || exit 1

# players report the new state a moment after the command: wait (max 1s) for status / track to change
case $1 in
  play-pause|next|previous)
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      [ "$(meta | cut -d "$sep" -f 1-3)" != "$before" ] && break
      sleep 0.1
    done ;;
esac

IFS=$sep read -r status artist title art vol < <(meta)

# nerd font glyphs: play, pause, next, previous, volume, rewind, fast-forward
value=null
case $1 in
  play-pause)
    if [ "$status" = playing ]; then head="󰐊  Playing"; else head="󰏤  Paused"; fi ;;
  next)     head="󰒭  Next" ;;
  previous) head="󰒮  Previous" ;;
  volume)   head="󰕾  Volume $vol%"; value=$vol ;;
  position)
    case $2 in
      *-) head="󰑟  Back ${2%-}s" ;;
      *)  head="󰈑  Forward ${2%+}s" ;;
    esac ;;
  *) head=$1 ;;
esac
# which app the key went to (firefox, chrome, ...)
[ -n "$app" ] && head="$head · $app"

# cover: spotify gives a url (fetched once), media-control gives the image itself as base64
mkdir -p "$art_dir"
img=
if [ -n "$art" ]; then
  img=$art_dir/${art##*/}
  [ -f "$img" ] || curl -sf --max-time 2 -o "$img" "$art" || img=
elif [ "$target" != music ]; then
  img=$art_dir/now
  media-control get | jq -r '.artworkData // empty' | base64 -d > "$img" 2>/dev/null
  [ -s "$img" ] || img=
fi

# a toast with the same id replaces the previous one instead of stacking
toast=${TMPDIR:-/tmp}/toast-media-$target.json
jq -n --arg id "media-$target" --arg head "$head" --arg body "$title"$'\n'"$artist" --arg image "$img" --argjson value "$value" \
  '{id: $id, head: $head, body: $body, image: $image} + (if $value == null then {} else {value: $value} end)' > "$toast"
"${0%/*}/toast.sh" "$toast"
