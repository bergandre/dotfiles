#!/bin/bash
# yabai state icon, app name (the window class on linux) and window title

yabai=(
  script="$PLUGIN_DIR/yabai.sh"
  icon.font="$SF_FONT:Bold:16.0"
  label.drawing=off
  icon.width=30
  icon=$YABAI_GRID
  icon.color=$ORANGE
  associated_display=active
)

front_app=(
  # $INFO is only there on an app switch: on a reload ask yabai
  script='sketchybar --set $NAME label="${INFO:-$(yabai -m query --windows --window | jq -r .app)}"'
  icon.drawing=off
  padding_left=0
  label.color=$WHITE
  label.font="$FONT:Bold:12.0"
  associated_display=active
)

window_title=(
  script="$PLUGIN_DIR/window_title.sh"
  icon.drawing=off
  label.font="$FONT:Regular:12.0"
  label.max_chars=50
  associated_display=active
)

sketchybar --add event window_focus            \
           --add event windows_on_spaces       \
           --add event title_change            \
           --add item yabai left               \
           --set yabai "${yabai[@]}"           \
           --subscribe yabai window_focus      \
                             windows_on_spaces \
                             title_change      \
                             space_change      \
                             mouse.clicked     \
                                               \
           --add item front_app left           \
           --set front_app "${front_app[@]}"   \
           --subscribe front_app front_app_switched \
                                               \
           --add item window_title left        \
           --set window_title "${window_title[@]}" \
           --subscribe window_title window_focus title_change front_app_switched \
                                               \
           --add bracket left2 yabai front_app window_title \
           --set left2 "${pill[@]}"

# laptop screen on its own (sketchybarrc): no room for the title
[ "$BAR_MODE" = minimal ] && sketchybar --remove window_title
