#!/bin/bash
# teams presence + afk timer (left group)

teams=(
  script="$PLUGIN_DIR/teams.sh"
  click_script="open -a 'Microsoft Teams'"
  icon="$(printf '\xf3\xb0\x8a\xbb')" # nf-md-microsoft_teams
  update_freq=5
)

# time without input
afk=(
  icon="$(printf '\xf3\xb0\x92\xb2')" # nf-md-sleep
  icon.color=$GREY
  label.color=$GREY
  padding_left=0
)

sketchybar --add item teams left                \
           --set teams "${teams[@]}"            \
           --subscribe teams system_woke        \
           --add item teams.afk left            \
           --set teams.afk "${afk[@]}"          \
           --add bracket left5 teams teams.afk  \
           --set left5 "${pill[@]}"
