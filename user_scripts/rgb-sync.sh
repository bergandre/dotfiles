#!/bin/bash
# Paint all RGB devices one solid color: rgb-sync.sh [#hex | file with #hex]
# matugen calls it with the wallpaper's primary color (template openrgb-color)

COLOR_FILE="$HOME/.cache/matugen/openrgb-color"
IN="${1:-$COLOR_FILE}"
[ -f "$IN" ] && IN=$(<"$IN")

# matugen colors are pastel and look washed out on LEDs: keep the hue, max out
# saturation; a grey (monochrome scheme) becomes white instead of red
read -r H S < <(magick xc:"$IN" -colorspace HSL -format '%[fx:r*360] %[fx:g]' info:)
if awk "BEGIN { exit !($S < 0.1) }"; then
  C=FFFFFF
else
  C=$(magick xc:"hsl($H,100%,50%)" -depth 8 -format '%[hex:p{0,0}]' info:)
fi

# per device: openrgb args; zone sizes are set every run so a fresh machine needs no GUI
declare -A ARGS=(
  ["Kingston Fury DDR5 DRAM"]="-m static -c $C"
  ["Razer Naga Pro (Wireless)"]="-m direct -c $C"
  # ARGB headers 1-3 drive the three GPU areas (Inno3D cable)
  ["ASUS ROG STRIX B650E-F GAMING WIFI"]="-z 1 -sz 40 -z 2 -sz 40 -z 3 -sz 40 -m direct -c $C"
  # Static Color takes one color per fan slot (4 per channel), 20 LEDs per fan
  ["Lian Li Uni Hub - AL"]="-z 0 -sz 80 -z 1 -sz 80 -z 2 -sz 80 -z 3 -sz 80 -m Static_Color -c $C,$C,$C,$C"
  ["Razer Leviathan V2 X"]="-m direct -c $C"
  ["VSG Mintaka"]="-m Static -c $C"
)

# openrgb aborts the whole call on one unknown device (asleep mouse), so only pass present ones
PRESENT=$(openrgb --noautoconnect -l 2>/dev/null | sed -n 's/^[0-9]*: //p')
CMD=()
while IFS= read -r DEV; do
  [ -n "${ARGS[$DEV]}" ] || continue
  read -ra A <<< "${ARGS[$DEV]}"
  # _ stands for a space inside one arg (mode names like "Static Color")
  CMD+=(-d "$DEV" "${A[@]//_/ }")
done <<< "$PRESENT"

[ ${#CMD[@]} -gt 0 ] && openrgb --noautoconnect "${CMD[@]}"
