#!/bin/bash

window_state() {
  source "$HOME/.config/sketchybar/colors.sh"
  source "$HOME/.config/sketchybar/icons.sh"

  WINDOW=$(yabai -m query --windows --window)
  CURRENT=$(echo "$WINDOW" | jq '.["stack-index"]')

  args=()
  if [[ $CURRENT -gt 0 ]]; then
    LAST=$(yabai -m query --windows --window stack.last | jq '.["stack-index"]')
    args+=(--set $NAME icon=$YABAI_STACK icon.color=$RED label.drawing=on label=$(printf "[%s/%s]" "$CURRENT" "$LAST"))
    yabai -m config active_window_border_color $RED > /dev/null 2>&1 &

  else 
    args+=(--set $NAME label.drawing=off)
    case "$(echo "$WINDOW" | jq '.["is-floating"]')" in
      "false")
        if [ "$(echo "$WINDOW" | jq '.["has-fullscreen-zoom"]')" = "true" ]; then
          args+=(--set $NAME icon=$YABAI_FULLSCREEN_ZOOM icon.color=$GREEN)
          yabai -m config active_window_border_color $GREEN > /dev/null 2>&1 &
        elif [ "$(echo "$WINDOW" | jq '.["has-parent-zoom"]')" = "true" ]; then
          args+=(--set $NAME icon=$YABAI_PARENT_ZOOM icon.color=$BLUE)
          yabai -m config active_window_border_color $BLUE > /dev/null 2>&1 &
        else
          args+=(--set $NAME icon=$YABAI_GRID icon.color=$ORANGE)
          yabai -m config active_window_border_color $WHITE > /dev/null 2>&1 &
        fi
        ;;
      "true")
        args+=(--set $NAME icon=$YABAI_FLOAT icon.color=$MAGENTA)
        yabai -m config active_window_border_color $MAGENTA > /dev/null 2>&1 &
        ;;
    esac
  fi

  sketchybar -m "${args[@]}"
}

windows_on_spaces () {
  source "$HOME/.config/sketchybar/plugins/icon_map.sh" # gives __icon_map
  CURRENT_SPACES="$(yabai -m query --displays | jq -r '.[].spaces | @sh')"

  # only the spaces with windows on them (and the ones in view); on the laptop screen at most 3 app icons each
  narrow=" $(cat "${TMPDIR:-/tmp}/sketchybar-bar-mode.spaces" 2>/dev/null) "
  windows=$(yabai -m query --windows)
  used=" $(yabai -m query --spaces | jq -r '.[] | select((.windows | length) > 0 or ."is-visible") | .index' | tr '\n' ' ')"

  args=()
  while read -r line
  do
    for space in $line
    do
      on_laptop=
      case $narrow in *" $space "*) on_laptop=1 ;; esac
      case $used in
        *" $space "*) args+=(--set space.$space drawing=on) ;;
        *) args+=(--set space.$space drawing=off); continue ;;
      esac
      icon_strip=" "
      # a Ghostty window running claude or kiro (title of its focused split) gets that app's icon
      apps=$(jq -r --argjson s $space '.[] | select(.space == $s)
        | if .app == "Ghostty" and (.title | test("Claude Code")) then "Claude"
          elif .app == "Ghostty" and (.title | test("kiro"; "i")) then "Kiro"
          else .app end' <<< "$windows")
      [ -n "$on_laptop" ] && apps=$(head -n 3 <<< "$apps")
      if [ "$apps" != "" ]; then
        while IFS= read -r app; do
          __icon_map "$app"
          icon_strip+=" $icon_result"
        done <<< "$apps"
      fi
      # the laptop's spaces are packed: no spaces around the icons
      [ -n "$on_laptop" ] && icon_strip=${icon_strip//  / } && icon_strip=${icon_strip# }
      args+=(--set space.$space label="$icon_strip" label.drawing=on)
    done
  done <<< "$CURRENT_SPACES"

  sketchybar -m "${args[@]}"
}

# a title changed (claude's spinner does that twice a second): redraw the space icons only when
# the ghostty windows running claude or kiro are not the same ones as last time
title_change() {
  cache="${TMPDIR:-/tmp}/sketchybar-ai-windows"
  now=$(yabai -m query --windows | jq -c '[.[] | select(.app == "Ghostty")
    | select(.title | test("Claude Code|kiro"; "i")) | [.id, (.title | test("Claude Code"))]]')
  [ "$now" = "$(cat "$cache" 2>/dev/null)" ] && return
  echo "$now" > "$cache"
  windows_on_spaces
}

mouse_clicked() {
  yabai -m window --toggle float
  window_state
}

case "$SENDER" in
  "mouse.clicked") mouse_clicked
  ;;
  "forced") exit 0
  ;;
  "window_focus") window_state 
  ;;
  "windows_on_spaces") windows_on_spaces
  ;;
  "title_change") title_change
  ;;
  # an empty space shows while it is in view
  "space_change") windows_on_spaces
  ;;
esac
