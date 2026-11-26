#!/bin/bash
# newsboat unread items, one at a time; left click opens + marks read, right marks read, middle opens newsboat

news=(
  script="$PLUGIN_DIR/news.sh"
  click_script="$PLUGIN_DIR/news-open.sh"
  icon="󰑫"
  label.max_chars=65
  label.scroll_duration=200
  update_freq=2
  drawing=off
)

sketchybar --add event news_change   \
           --add item news left      \
           --set news "${news[@]}"   \
           --subscribe news news_change \
           --add bracket left3 news  \
           --set left3 "${pill[@]}"
