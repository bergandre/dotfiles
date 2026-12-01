#!/bin/bash

# Color Palette
export BLACK=0xff181926
export WHITE=0xffcad3f5
export RED=0xffed8796
export GREEN=0xffa6da95
export BLUE=0xff8aadf4
export YELLOW=0xffeed49f
export ORANGE=0xfff5a97f
export MAGENTA=0xffc6a0f6
export GREY=0xff939ab7
export TRANSPARENT=0x00000000

# General bar colors
export BAR_COLOR=0xa024273a
export ICON_COLOR=$WHITE # Color of all icons
export LABEL_COLOR=$WHITE # Color of all labels
export BACKGROUND_1=0x903c3e4f
export BACKGROUND_2=0x90494d64

export POPUP_BACKGROUND_COLOR=0xff24273a
export POPUP_BORDER_COLOR=$WHITE

export SHADOW_COLOR=$BLACK

# weather: rain, and wind by strength (see plugins/weather.sh)
export RAIN=0xff8aadf4
export WIND_WEAK=$GREY
export WIND_NORMAL=$WHITE
export WIND_MILD=$YELLOW
export WIND_STRONG=$ORANGE
export WIND_EXTREME=$RED

# weather: temperature by range, red/orange/yellow above 5°, below that from pale ice to magenta
export TEMP_HOT=$RED
export TEMP_WARM=$ORANGE
export TEMP_MILD=$YELLOW
export TEMP_CHILLY=0xffc6e9ec
export TEMP_FROST=0xff81dada
export TEMP_COLD=0xff88a7f2
export TEMP_BITTER=0xffbb9af4
export TEMP_EXTREME=0xffed97e6

# colors from the wallpaper (matugen, see mac_stuff/random-wallpaper.sh) replace the ones above
[ -f "$HOME/.config/sketchybar/matugen-colors.sh" ] && source "$HOME/.config/sketchybar/matugen-colors.sh"
