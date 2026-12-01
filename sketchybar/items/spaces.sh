#!/bin/bash

# 21-30: with the laptop open as a third screen the numbering runs past 20
SPACE_ICONS=("1" "2" "3" "4" "5" "6" "7" "8" "9" "10" "11" "12" "13" "14" "15" "16" "17" "18" "19" "20" "21" "22" "23" "24" "25" "26" "27" "28" "29" "30")

# Destroy space on right click, focus space on left click.
# New space by left clicking separator (>)

# spaces of the laptop screen (list from plugins/bar-mode.sh): left of the notch instead of the middle of the screen,
# packed tighter and only the ones in use (plugins/yabai.sh), or they do not fit
# spaces of a portrait screen: packed the same way, but in the middle
narrow_spaces=" $(cat "${TMPDIR:-/tmp}/sketchybar-bar-mode.spaces" 2>/dev/null) "
laptop_spaces=" $(cat "${TMPDIR:-/tmp}/sketchybar-bar-mode.laptop-spaces" 2>/dev/null) "

sid=0
spaces=()
for i in "${!SPACE_ICONS[@]}"
do
  sid=$(($i+1))
  position=center
  packed=
  case $narrow_spaces in *" $sid "*) packed=1 ;; esac
  case $laptop_spaces in *" $sid "*) position=q ;; esac

  space=(
    associated_space=$sid
    icon=${SPACE_ICONS[i]}
    icon.padding_left=6
    icon.padding_right=10
    padding_left=2
    padding_right=2
    label.padding_right=20
    icon.highlight_color=$RED
    label.font="sketchybar-app-font:Regular:16.0"
    label.background.height=26
    label.background.drawing=on
    label.background.color=$BACKGROUND_2
    label.background.corner_radius=8
    label.drawing=off
    script="$PLUGIN_DIR/space.sh"
  )

  [ -n "$packed" ] && space+=(icon.font="$FONT:Bold:12.0" icon.padding_left=3 icon.padding_right=3 padding_left=0 padding_right=0 label.padding_left=2 label.padding_right=4 label.font="sketchybar-app-font:Regular:12.0")

  sketchybar --add space space.$sid $position \
             --set space.$sid "${space[@]}" \
             --subscribe space.$sid mouse.clicked
done

# items left of the notch are laid out right to left: turn the laptop's spaces around so they read 1 2 3
reversed=
for sid in $laptop_spaces; do reversed="space.$sid $reversed"; done
[ -n "$reversed" ] && sketchybar --reorder $reversed

spaces=(
  background.color=$BACKGROUND_1
  background.border_color=$BACKGROUND_2
  background.border_width=2
  background.drawing=on
)

separator=(
  icon=􀆊
  icon.font="$SF_FONT:Heavy:16.0"
  padding_left=15
  padding_right=15
  label.drawing=off
  associated_display=active
  click_script='yabai -m space --create && sketchybar --trigger space_change'
  icon.color=$WHITE
)

sketchybar --add bracket spaces '/space\..*/' \
           --set spaces "${spaces[@]}"        \
                                              \
           --add item separator center          \
           --set separator "${separator[@]}"

# laptop screen on its own: the middle is the notch; portrait screen on its own: no room
[ "$BAR_MODE" != full ] && sketchybar --remove separator
