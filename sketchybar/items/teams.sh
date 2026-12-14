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

# mic (hyper + m mutes it) and speaker, red when muted; plugins/teams.sh sets the icons
mic=(
  icon.color=$GREY
  label.drawing=off
  padding_left=0
)
spk=(
  icon.color=$GREY
  label.drawing=off
  padding_left=0
)

sketchybar --add event mic_change                                     \
           --add item teams left                                      \
           --set teams "${teams[@]}"                                  \
           --subscribe teams system_woke mic_change volume_change     \
           --add item teams.afk left                                  \
           --set teams.afk "${afk[@]}"                                \
           --add item teams.mic left                                  \
           --set teams.mic "${mic[@]}"                                \
           --add item teams.spk left                                  \
           --set teams.spk "${spk[@]}"                                \
           --add bracket left5 teams teams.afk teams.mic teams.spk    \
           --set left5 "${pill[@]}"
