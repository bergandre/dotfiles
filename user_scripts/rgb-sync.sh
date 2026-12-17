#!/bin/bash
# Paint all RGB devices one solid color: rgb-sync.sh [#hex | file with #hex | off]
# lights.sh calls it, so the PC follows the room lights' mode (wallpaper, normie, scene, off)

COLOR_FILE="$HOME/.cache/matugen/lights-color"
IN="${1:-$COLOR_FILE}"
[ -f "$IN" ] && IN=$(<"$IN")

# same rule as lights.sh, so PC and room match: hue and HSV saturation as they are in the
# color, at least 25 %, full brightness; grey (monochrome scheme) -> white
[ "$IN" != off ] && read -r H S < <(magick xc:"$IN" -colorspace HSB -format '%[fx:r*360] %[fx:g*100]' info:)
if [ "$IN" = off ]; then
  C=000000
elif awk "BEGIN { exit !($S < 5) }"; then
  C=FFFFFF
else
  S=$(awk "BEGIN { print $S < 25 ? 25 : $S }")
  # LEDs are driven linearly, the eye isn't: the weak channels would show far too strong
  # (a little green turns red into orange), so they get the gamma curve a screen applies
  C=$(magick xc:"hsb($H,$S%,100%)" -fx 'u^2.2' -depth 8 -format '%[hex:p{0,0}]' info:)
fi

# per device: openrgb args; zone sizes are set every run so a fresh machine needs no GUI
declare -A ARGS=(
  # RAM stays dark: its colors are unreliable (see below); direct black leaves it lit,
  # static black at brightness 0 turns both sticks off
  ["Kingston Fury DDR5 DRAM"]="-m static -c 000000 -b 0"
  ["Razer Naga Pro (Wireless)"]="-m direct -c $C"
  # ARGB headers 1-3 drive the three GPU areas (Inno3D cable); the case is on the board too,
  # but only lights in the hardware static mode, direct leaves it dark
  ["ASUS ROG STRIX B650E-F GAMING WIFI"]="-z 1 -sz 40 -z 2 -sz 40 -z 3 -sz 40 -m static -c $C"
  # Static Color takes one color per fan slot (4 per channel), 20 LEDs per fan
  ["Lian Li Uni Hub - AL"]="-z 0 -sz 80 -z 1 -sz 80 -z 2 -sz 80 -z 3 -sz 80 -m Static_Color -c $C,$C,$C,$C"
  ["Razer Leviathan V2 X"]="-m direct -c $C"
  ["VSG Mintaka"]="-m Static -c $C"
)

# openrgb aborts the whole call on one unknown device (asleep mouse), so only pass present ones
# --nodetect: talk to the openrgb-server unit instead of detecting hardware again. a fresh
# detection pokes the whole RAM bus and resets the Kingston stick that is not being written
# at login the wallpaper hook comes before the server has finished detecting (~25 s), so wait
# up to a minute for the hub, the last of the built-in devices it registers
for i in {1..60}; do
  PRESENT=$(openrgb --nodetect -l 2>/dev/null | sed -n 's/^[0-9]*: //p')
  grep -qx "Lian Li Uni Hub - AL" <<< "$PRESENT" && break
  sleep 1
done
CMD=()
while IFS= read -r DEV; do
  [ -n "$DEV" ] && [ -n "${ARGS[$DEV]}" ] || continue
  read -ra A <<< "${ARGS[$DEV]}"
  # _ stands for a space inside one arg (mode names like "Static Color")
  CMD+=(-d "$DEV" "${A[@]//_/ }")
done <<< "$PRESENT"

# the server skips a mode it believes is already set, so when a write to the RAM did not take
# (at boot), every later "off" was dropped and the sticks stayed lit: switch to another mode
# first, so static/off is always really written
grep -qx "Kingston Fury DDR5 DRAM" <<< "$PRESENT" && openrgb --nodetect -d "Kingston Fury DDR5 DRAM" -m direct -c 000000
[ ${#CMD[@]} -gt 0 ] && openrgb --nodetect "${CMD[@]}"
