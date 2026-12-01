#!/bin/bash
# cpu, memory + swap, free disk space (right side is added right to left); click opens btop

disk=(
  script="$PLUGIN_DIR/stats.sh"
  icon="󰋊"
  update_freq=60
)

cpu=(
  script="$PLUGIN_DIR/stats.sh"
  click_script="open -na Ghostty --args -e btop"
  icon="󰻠"
  update_freq=5
)

memory=(
  script="$PLUGIN_DIR/stats.sh"
  click_script="open -na Ghostty --args -e btop"
  icon="󰍛"
  update_freq=5
)

# used swap, in the memory pill
swap=(
  script="$PLUGIN_DIR/stats.sh"
  click_script="open -na Ghostty --args -e btop"
  icon="󰓡"
  update_freq=5
)

sketchybar --add item disk right            \
           --set disk "${disk[@]}"          \
           --add bracket right3 disk        \
           --set right3 "${pill[@]}"        \
                                            \
           --add item swap right            \
           --set swap "${swap[@]}"          \
           --add item memory right          \
           --set memory "${memory[@]}"      \
           --add bracket right5 memory swap \
           --set right5 "${pill[@]}"        \
                                            \
           --add item cpu right             \
           --set cpu "${cpu[@]}"            \
           --add bracket right4 cpu         \
           --set right4 "${pill[@]}"
