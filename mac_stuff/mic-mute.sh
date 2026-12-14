#!/bin/bash
# global mic mute (hyper + m): input volume to 0 and back, so it works in teams and everything else
# teams' own mute button does not see it; the teams pill in sketchybar does

export PATH="/opt/homebrew/bin:$PATH"
level=${TMPDIR:-/tmp}/mic-level

vol=$(osascript -e 'input volume of (get volume settings)')
if [ "$vol" -gt 0 ]; then
  echo "$vol" > "$level"
  osascript -e 'set volume input volume 0'
  head="$(printf '\xf3\xb0\x8d\xad')  Mic"; body="muted"
else
  osascript -e "set volume input volume $(cat "$level" 2>/dev/null || echo 100)"
  head="$(printf '\xf3\xb0\x8d\xac')  Mic"; body="live"
fi

sketchybar --trigger mic_change
toast=${TMPDIR:-/tmp}/toast-mic.json
jq -n --arg head "$head" --arg body "$body" '{id: "mic", head: $head, body: $body}' > "$toast"
"${0%/*}/toast.sh" "$toast"
