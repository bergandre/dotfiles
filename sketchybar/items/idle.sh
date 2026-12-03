#!/bin/bash
# idle override toggle, like custom/idle-indicator on linux (first pill on the left)

idle=(
  script="$PLUGIN_DIR/idle.sh"
  click_script="$PLUGIN_DIR/idle.sh toggle"
  label.drawing=off
  update_freq=30
)

sketchybar --add item idle left      \
           --set idle "${idle[@]}"   \
           --add bracket left1 idle  \
           --set left1 "${pill[@]}"
