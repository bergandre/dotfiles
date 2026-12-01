#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title New Qutebrowser Window
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🌐
# @raycast.packageName Browser

QB=/Applications/qutebrowser.app/Contents/MacOS/qutebrowser

prev_app=$(osascript -e 'tell application "System Events" to get name of first process whose frontmost is true')
if pgrep -qf "$QB"; then
  # Already running: ask the existing instance for a new window (plain `open -na`
  # would add a tab to an existing window and jump to it).
  "$QB" ':open -w' >/dev/null 2>&1
else
  /usr/bin/open -a qutebrowser
fi
sleep 0.3
osascript -e "tell application \"$prev_app\" to activate"
