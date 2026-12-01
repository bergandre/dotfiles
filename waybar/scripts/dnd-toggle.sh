#!/usr/bin/env bash
# AUTHOR AND IMPLEMENTER : CLAUDE
# Do not disturb: flips mako's do-not-disturb mode; what it hides lives in mako/config.
# Apps play their own notification sounds, so their audio streams get muted too.
# No arg prints state (and re-syncs the mute), "toggle" flips it.
set -euo pipefail

# application.name of the streams to mute while dnd is on
MUTED_APPS='["Beeper"]'

dnd_on() { makoctl mode | grep -qx do-not-disturb; }

# runs on every poll too: apps open a new stream after a restart, and pipewire may restore an old mute
sync_mute() {
  local want=$1
  pactl -f json list sink-inputs |
    jq -r --argjson apps "$MUTED_APPS" '.[] | select(.properties["application.name"] as $n | $apps | index($n)) | .index' |
    while read -r id; do pactl set-sink-input-mute "$id" "$want"; done
}

if [ "${1:-}" = toggle ]; then
  makoctl mode -t do-not-disturb >/dev/null
  if dnd_on; then sync_mute 1; else sync_mute 0; fi
  pkill -RTMIN+11 waybar || true
  exit 0
fi

if dnd_on; then
  sync_mute 1
  echo '{"text": "󰒲", "tooltip": "Do not disturb: Beeper muted", "class": "active"}'
else
  sync_mute 0
  echo '{"text": "󰒳", "tooltip": "Do not disturb off", "class": "inactive"}'
fi
