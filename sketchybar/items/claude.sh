#!/bin/bash
# spaces where a claude code or kiro session waits for me, like custom/claude on linux (next to the spaces)
# fed by the hooks (claude/settings.json, kiro/hooks/claude-waiting.json) through the claude_waiting event

# laptop screen on its own: the middle is the notch, so it goes left of it with the spaces
position=center
[ "$BAR_MODE" = minimal ] && position=q

claude=(
  script="$PLUGIN_DIR/claude-waiting.sh"
  click_script="$PLUGIN_DIR/claude-waiting.sh focus"
  icon=󰚩
  drawing=off
  update_freq=5
  updates=on
)

sketchybar --add event claude_waiting                 \
           --add item claude $position                \
           --set claude "${claude[@]}"                \
           --subscribe claude claude_waiting front_app_switched window_focus space_change \
           --add bracket claude_pill claude           \
           --set claude_pill "${pill[@]}"
