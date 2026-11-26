#!/bin/bash
# riga weather: condition + feels-like, then wind in its strength color; click shows the details as a toast

weather=(
  script="$PLUGIN_DIR/weather.sh"
  click_script="$PLUGIN_DIR/weather.sh details"
  update_freq=60
)

weather_wind=(
  icon="󰖝"
  padding_left=0
  click_script="$PLUGIN_DIR/weather.sh details"
)

# right side is added right to left: wind first, so it sits after the condition
sketchybar --add item weather.wind right          \
           --set weather.wind "${weather_wind[@]}" \
           --add item weather right               \
           --set weather "${weather[@]}"          \
           --add bracket right1 clock weather weather.wind \
           --set right1 "${pill[@]}"
