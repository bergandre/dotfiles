#!/bin/bash
# current keyboard layout, short like on the linux bar: us / ru / lv

layout=$(defaults read "$HOME/Library/Preferences/com.apple.HIToolbox.plist" AppleSelectedInputSources |
  sed -n 's/.*"KeyboardLayout Name" = "\{0,1\}\([^";]*\)"\{0,1\};/\1/p' | head -n 1)

case $layout in
  U.S.|ABC|US*) layout=us ;;
  Russian*)     layout=ru ;;
  Latvian*)     layout=lv ;;
esac

sketchybar --set "$NAME" label="$layout"
