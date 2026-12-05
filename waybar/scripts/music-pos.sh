#!/bin/bash
# where the spotify track sits in the playlist it plays from: writes "trackid pos/total" to $out
# music.sh starts this in the background on every track change: mpris knows no playlist, so the
# web api is asked for it (token as in spotify-like.sh)
# playlist order, not shuffle order; empty for albums, liked songs and tracks not in the playlist

id=$1
out=$XDG_RUNTIME_DIR/music-pos
cache=~/.local/state/spotify-mcp/.cache

# every bar runs its own music.sh, so this starts once per monitor: one at a time (two calls at
# once and spotify fails one of them), and the later ones find the answer already there
exec 9> "$out.lock"
flock 9
read -r done _ 2>/dev/null < "$out"
[ "$done" = "$id" ] && exit

# the cached token lives an hour; past that get a fresh one (the cache itself stays the server's)
token=$(jq -r 'if .expires_at > now + 30 then .access_token else empty end' "$cache" 2>/dev/null)
if [ -z "$token" ]; then
  IFS=$'\x1f' read -r cid secret < <(
    jq -r '.mcpServers.spotify.env | .SPOTIFY_CLIENT_ID + "\u001f" + .SPOTIFY_CLIENT_SECRET' ~/.claude.json
  )
  token=$(curl -sf --max-time 3 -u "$cid:$secret" -d grant_type=refresh_token \
    -d "refresh_token=$(jq -r .refresh_token "$cache")" https://accounts.spotify.com/api/token | jq -r .access_token)
fi
api() { curl -sf --max-time 3 -H "Authorization: Bearer $token" "https://api.spotify.com/v1/$1"; }

# the api is a moment behind the client after a playlist switch
sleep 1
# a failed call leaves the file alone; a bare id means "asked, no position"
state=$(api me/player) || { sleep 1; state=$(api me/player); } || exit
ctx=$(jq -r '.context.uri // empty' <<< "$state")
[[ $ctx == spotify:playlist:* ]] || { echo "$id" > "$out"; exit; }
list=$XDG_RUNTIME_DIR/music-playlist-${ctx##*:}

# the playlist's track uris, one per line (line number = position), 100 per request
fetch() {
  local url="playlists/${ctx##*:}/items?limit=100&fields=next,items(item(uri))" page
  : > "$list.$$"
  while [ -n "$url" ]; do
    page=$(api "$url") || { rm -f "$list.$$"; return 1; }
    jq -r '.items[] | .item.uri // ""' <<< "$page" >> "$list.$$"
    url=$(jq -r '.next // empty' <<< "$page")
    url=${url#https://api.spotify.com/v1/}
  done
  mv -f "$list.$$" "$list"
}
pos() { n=$(grep -nxF -m1 "spotify:track:$id" "$list" 2>/dev/null); n=${n%%:*}; [ -n "$n" ]; }

# the list is kept per playlist and only fetched again when the track is not in it
pos || { fetch && pos; }

# skipped on meanwhile: the newer run writes the file
now=$(playerctl -p spotify metadata mpris:trackid 2>/dev/null)
[ "${now##*/}" = "$id" ] || exit
if [ -n "$n" ]; then echo "$id $n/$(wc -l < "$list")" > "$out"; else echo "$id" > "$out"; fi
