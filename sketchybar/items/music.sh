#!/bin/bash
# now playing (spotify): click toggles play/pause, scroll changes the volume

music=(
  script="$PLUGIN_DIR/music.sh"
  click_script="$HOME/repositories/dotfiles/mac_stuff/media-toast.sh music play-pause"
  label.max_chars=18
  update_freq=2
  drawing=off
)

music_info=(
  icon.drawing=off
  label.font="$FONT:Regular:12.0"
  padding_left=0
  drawing=off
)

sketchybar --add event spotify_change com.spotify.client.PlaybackStateChanged \
           --add item music left               \
           --set music "${music[@]}"           \
           --subscribe music spotify_change mouse.scrolled \
           --add item music.info left          \
           --set music.info "${music_info[@]}" \
           --add bracket left4 music music.info \
           --set left4 "${pill[@]}"
