#!/bin/bash
# riga weather: condition icon, actual and feels-like temp in the temp's range color, then wind in its strength color
# click shows the details as a toast

weather=(
  label.drawing=off
  script="$PLUGIN_DIR/weather.sh"
  click_script="$PLUGIN_DIR/weather.sh details"
  update_freq=60
)

weather_temp=(
  icon="󰔏"
  padding_left=0
  click_script="$PLUGIN_DIR/weather.sh details"
)

# hidden by the plugin when it rounds to the same number as the actual temp
weather_feels=(
  icon="󰋦"
  padding_left=0
  click_script="$PLUGIN_DIR/weather.sh details"
)

weather_wind=(
  icon="󰖝"
  padding_left=0
  click_script="$PLUGIN_DIR/weather.sh details"
)

# right side is added right to left: wind first, so it sits after the temps and the condition
sketchybar --add item weather.wind right            \
           --set weather.wind "${weather_wind[@]}"   \
           --add item weather.feels right           \
           --set weather.feels "${weather_feels[@]}" \
           --add item weather.temp right            \
           --set weather.temp "${weather_temp[@]}"   \
           --add item weather right                 \
           --set weather "${weather[@]}"            \
           --add bracket right1 clock weather weather.temp weather.feels weather.wind \
           --set right1 "${pill[@]}"
