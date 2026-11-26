#!/bin/bash
# idle override: click keeps the display awake (caffeinate), click again lets it sleep

idle=(
  script="$PLUGIN_DIR/idle-toggle.sh"
  click_script="$PLUGIN_DIR/idle-toggle.sh toggle"
  label.drawing=off
  update_freq=30
)

sketchybar --add item idle left    \
           --set idle "${idle[@]}" \
           --add bracket left1 idle \
           --set left1 "${pill[@]}"
