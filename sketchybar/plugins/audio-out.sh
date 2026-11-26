#!/bin/bash
# short label of the default audio output (hyper + del/home/end switch it) + its volume

export PATH="/opt/homebrew/bin:$PATH"
name=$(SwitchAudioSource -c -t output)

case $name in
  Arctis*)    label=Arctis ;;
  AW3423DWF)  label=Monitor ;;
  MacBook*)   label=Speakers ;;
  *)          label=$name ;;
esac

# volume_change passes the new level in $INFO; a monitor over displayport has no volume at all
vol=${INFO:-$(osascript -e 'output volume of (get volume settings)')}
if [ "$(osascript -e 'output muted of (get volume settings)')" = true ]; then
  label="$label muted"
elif [ -n "$vol" ] && [ "$vol" != "missing value" ]; then
  label="$label $vol%"
fi

sketchybar --set "$NAME" label="$label"
