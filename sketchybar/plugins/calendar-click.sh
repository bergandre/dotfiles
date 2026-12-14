#!/bin/bash
# click on the calendar item: open Calendar; right click: drop the shown event for today (it ended early)

tmp=${TMPDIR:-/tmp}
if [ "$BUTTON" = right ]; then
  [ -f "$tmp/calendar-shown" ] && cat "$tmp/calendar-shown" >> "$tmp/calendar-done"
  sketchybar --trigger calendar_change
else
  open -a Calendar
fi
