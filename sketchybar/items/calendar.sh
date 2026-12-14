#!/bin/bash
# work calendar + the teams meeting you are in (took the news pill's place; items/news.sh is kept)
# click opens Calendar, right click drops the shown event

calendar=(
  script="$PLUGIN_DIR/calendar.sh"
  click_script="$PLUGIN_DIR/calendar-click.sh"
  icon="$(printf '\xf3\xb0\x83\xad')" # nf-md-calendar
  label.max_chars=45
  update_freq=10
  drawing=off
)

sketchybar --add event calendar_change                    \
           --add item calendar left                       \
           --set calendar "${calendar[@]}"                \
           --subscribe calendar system_woke calendar_change \
           --add bracket left3 calendar                   \
           --set left3 "${pill[@]}"
