#!/bin/bash
# demo mode (hyper + d): plain black on every display and space for meetings, press again for the wallpapers
# the set random-wallpaper.sh handed out is kept in ~/.cache, so they come back as they were
# while it is on, random-wallpaper.sh (timer, screens coming and going) keeps everything black too

flag=~/.cache/demo-wallpaper
set_file=~/.cache/random-wallpaper-set
black="/System/Library/Desktop Pictures/Solid Colors/Black.png"
set_wallpaper() { "$HOME/.local/share/wallpaper-venv/bin/python" "${0%/*}/set-wallpaper-all-spaces.py" "$@"; }

if [ -e "$flag" ]; then
  rm -f "$flag"
  args=()
  while read -r line; do args+=("$line"); done < "$set_file"
  # no saved set (wiped cache): a fresh one
  if [ ${#args[@]} -eq 0 ]; then "${0%/*}/random-wallpaper.sh"; else set_wallpaper "${args[@]}"; fi
  body="wallpapers are back"
else
  mkdir -p "${flag%/*}"
  touch "$flag"
  set_wallpaper "$black"
  body="black wallpapers until hyper + d"
fi

toast=${TMPDIR:-/tmp}/toast-demo.json
jq -n --arg body "$body" '{id: "demo", head: "󰈉  Demo mode", body: $body}' > "$toast"
"${0%/*}/toast.sh" "$toast"
