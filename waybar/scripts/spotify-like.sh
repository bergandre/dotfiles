#!/bin/bash
# like / unlike the current spotify track, with a toast saying which way it went
# the desktop client does the toggle (its alt+shift+b, sent to the window); the web api is
# only asked for the result. token: the spotify mcp server's cache, client id and secret:
# ~/.claude.json (see claude/skills/music/README.md)

cache=~/.local/state/spotify-mcp/.cache
meta() { playerctl -p spotify metadata --format "$1" 2>/dev/null; }
esc() { local s=${1//&/&amp;}; s=${s//</&lt;}; echo "${s//>/&gt;}"; }

# \x1f as separator: tab is IFS whitespace, so an empty artist would shift fields
IFS=$'\x1f' read -r id artist title art < <(
  meta $'{{mpris:trackid}}\x1f{{artist}}\x1f{{title}}\x1f{{mpris:artUrl}}'
)
id=${id##*/}
[ -z "$id" ] && exit 1

# the cached token lives an hour; past that get a fresh one (the cache itself stays the server's)
token=$(jq -r 'if .expires_at > now + 30 then .access_token else empty end' "$cache" 2>/dev/null)
if [ -z "$token" ]; then
  IFS=$'\x1f' read -r cid secret < <(
    jq -r '.mcpServers.spotify.env | .SPOTIFY_CLIENT_ID + "\u001f" + .SPOTIFY_CLIENT_SECRET' ~/.claude.json
  )
  token=$(curl -sf --max-time 3 -u "$cid:$secret" -d grant_type=refresh_token \
    -d "refresh_token=$(jq -r .refresh_token "$cache")" https://accounts.spotify.com/api/token | jq -r .access_token)
fi
# prints [true] or [false], nothing when the call fails
liked() {
  curl -sf --max-time 2 -H "Authorization: Bearer $token" \
    "https://api.spotify.com/v1/me/library/contains?uris=spotify:track:$id"
}

before=$(liked)
hyprctl -q dispatch 'hl.dsp.send_shortcut({ mods = "ALT SHIFT", key = "B", window = "class:Spotify" })'

# spotify needs a moment to save it: wait (max 2s) for the answer to change
after=$before
if [ -n "$before" ]; then
  for _ in {1..10}; do
    sleep 0.2
    after=$(liked)
    [ "$after" != "$before" ] && break
  done
fi

# nerd font glyphs: heart, heart outline
case $after in
  "$before") head=$'\U000f02d5  Like toggled' ;;
  *true*)    head=$'\U000f02d1  Liked'
             # the desktop pet cheers (custom event on hyprland's socket2, ignored when she is away)
             hyprctl -q dispatch 'hl.dsp.event("spotify-liked")' ;;
  *)         head=$'\U000f02d5  Unliked' ;;
esac

# cover: spotify gives a url (fetched once, kept in the runtime dir, shared with media-toast.sh)
case $art in
  http*)
    img=$XDG_RUNTIME_DIR/media-art/${art##*/}
    [ -f "$img" ] || { mkdir -p "${img%/*}"; curl -sf --max-time 2 -o "$img" "$art" || img=; } ;;
esac

# x-canonical-private-synchronous: a new toast replaces the previous one instead of stacking
notify-send -a media -h "string:x-canonical-private-synchronous:media-music" \
  ${img:+-i "$img"} "$head" "$(esc "$title")"$'\n'"$(esc "$artist")"
