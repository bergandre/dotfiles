#!/bin/bash
# like / unlike the current spotify track, with a toast saying which way it went: the mac port of
# waybar/scripts/spotify-like.sh. The desktop client does the toggle (its alt+shift+b, sent by hammerspoon
# straight to spotify, no focus change); the web api is only asked for the result.
# token: the spotify mcp server's cache, client id and secret: ~/.claude.json (private-dotfiles claude/mcp/spotify.sh)

# work proxy etc: scripts started by skhd do not get the zsh environment
[ -f "$HOME/.config/sketchybar/env.local" ] && source "$HOME/.config/sketchybar/env.local"
export PATH="/opt/homebrew/bin:$PATH"

cache=~/.local/state/spotify-mcp/.cache
sep=$'\x1f'
spotify() { osascript -e "tell application id \"com.spotify.client\" to $1" 2>/dev/null; }

# asking a closed spotify anything would launch it
pgrep -xq Spotify || exit 1
IFS=$sep read -r id artist title art < <(
  spotify "return id of current track & \"$sep\" & artist of current track & \"$sep\" & name of current track & \"$sep\" & artwork url of current track"
)
id=${id##*:}
[ -z "$id" ] && exit 1

# the cached token lives an hour; past that get a fresh one (the cache itself stays the server's)
token=$(jq -r 'if .expires_at > now + 30 then .access_token else empty end' "$cache" 2>/dev/null)
if [ -z "$token" ]; then
  IFS=$sep read -r cid secret < <(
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
hs -q -c 'hs.eventtap.keyStroke({"alt", "shift"}, "b", 0, hs.application.get("com.spotify.client"))' > /dev/null 2>&1

# spotify needs a moment to save it: wait (max 2s) for the answer to change
after=$before
if [ -n "$before" ]; then
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    sleep 0.2
    after=$(liked)
    [ "$after" != "$before" ] && break
  done
fi

# nerd font glyphs: heart, heart outline
case $after in
  "$before") head=$'\xf3\xb0\x8b\x95  Like toggled' ;;
  *true*)    head=$'\xf3\xb0\x8b\x91  Liked' ;;
  *)         head=$'\xf3\xb0\x8b\x95  Unliked' ;;
esac

# cover: spotify gives a url (fetched once, kept with media-toast.sh's)
art_dir=${TMPDIR:-/tmp}/media-art
mkdir -p "$art_dir"
img=
if [ -n "$art" ]; then
  img=$art_dir/${art##*/}
  [ -f "$img" ] || curl -sf --max-time 2 -o "$img" "$art" || img=
fi

# same id as the media keys' toast: a new one replaces it instead of stacking
toast=${TMPDIR:-/tmp}/toast-spotify-like.json
jq -n --arg head "$head" --arg body "$title"$'\n'"$artist" --arg image "$img" \
  '{id: "media-music", head: $head, body: $body, image: $image}' > "$toast"
"${0%/*}/toast.sh" "$toast"
