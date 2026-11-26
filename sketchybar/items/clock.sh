#!/bin/bash

clock=(
  script='sketchybar --set $NAME label="$(date "+%d/%m/%Y %H:%M")"'
  icon.drawing=off
  update_freq=10
)

sketchybar --add item clock right \
           --set clock "${clock[@]}"
