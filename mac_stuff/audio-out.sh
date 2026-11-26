#!/bin/bash
# switch the default audio output: the mac port of user_scripts/audio-out.sh
# audio-out.sh arctis | monitor | speakers

export PATH="/opt/homebrew/bin:$PATH"

case $1 in
  arctis)   name="Arctis Nova Pro Wireless" ;;
  monitor)  name="AW3423DWF" ;;
  speakers) name="MacBook Pro Speakers" ;;
  *) echo "usage: audio-out.sh arctis|monitor|speakers"; exit 1 ;;
esac

if SwitchAudioSource -t output -s "$name" > /dev/null; then
  body="→ $name"
else
  body="$name is not connected"
fi

toast=${TMPDIR:-/tmp}/toast-audio.json
jq -n --arg body "$body" '{id: "audio", head: "󰓃  Audio", body: $body}' > "$toast"
"${0%/*}/toast.sh" "$toast"
