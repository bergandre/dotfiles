#!/bin/bash
# audio output, network, keyboard layout (right side is added right to left)

language=(
  script="$PLUGIN_DIR/language.sh"
  icon.drawing=off
)

network=(
  script="$PLUGIN_DIR/network.sh"
  click_script="open -na Ghostty --args -e btop"
  label.drawing=off
  update_freq=30
)

audio_out=(
  script="$PLUGIN_DIR/audio-out.sh"
  click_script="open 'x-apple.systempreferences:com.apple.Sound-Settings.extension'"
  icon="󰓃"
  update_freq=10
)

sketchybar --add event input_change AppleSelectedInputSourcesChangedNotification \
           --add item language right             \
           --set language "${language[@]}"       \
           --subscribe language input_change     \
                                                 \
           --add item network right              \
           --set network "${network[@]}"         \
           --subscribe network wifi_change system_woke \
                                                 \
           --add item audio_out right            \
           --set audio_out "${audio_out[@]}"     \
           --subscribe audio_out volume_change   \
                                                 \
           --add bracket right2 language network audio_out \
           --set right2 "${pill[@]}"
