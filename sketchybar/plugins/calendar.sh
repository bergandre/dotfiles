#!/bin/bash
# work calendar through icalBuddy (sketchybar needs the calendar permission), all-day events left out
# in a teams meeting of a calendar event (a teams window without " | " in its title, "Chat | ..." is the main one): red,
#   "Team Veles Refinement 33m/1h55m" (time in it / scheduled), yellow once past the end
#   a call without an event shows in the teams pill instead (plugins/teams.sh), this one keeps showing the calendar
# else now:  "Team Veles Refinement · till 17:55", +1 when another one overlaps
# else next: "ART Info Session in 25m" (yellow from 5m before), "... at 14:30" when over an hour away; nothing left: hidden
# a meeting left before its end is done and drops off; right click (calendar-click.sh) drops the shown event

source "$HOME/.config/sketchybar/colors.sh"
work=92D8FAB1-C44E-4CB3-8D61-65FB4A8AD5D3 # the exchange "Calendar" (icalBuddy calendars)
tmp=${TMPDIR:-/tmp}
started=$tmp/teams-meeting     # when the meeting window showed up: a sketchybar restart mid-call does not reset it
joined=$tmp/calendar-joined    # the event of that window: end, date, start, title
done_list=$tmp/calendar-done   # left early or dismissed: date, start, title
shown=$tmp/calendar-shown      # the shown event, for calendar-click.sh
today=$(date +%F)
now=$(( 10#$(date +%H) * 60 + 10#$(date +%M) ))

dur() { if (( $1 >= 60 )); then echo "$(( $1 / 60 ))h$(printf '%02d' $(( $1 % 60 )))m"; else echo "$1m"; fi; }
hm() { printf '%02d:%02d' $(( $1 / 60 )) $(( $1 % 60 )); }

# today's events: start and end in minutes since midnight, then the title
all=$(/opt/homebrew/bin/icalBuddy -ea -nc -b '' -ic "$work" -iep 'title,datetime' -tf '%H:%M' -ps '|\t|' -po 'datetime,title' eventsToday 2>/dev/null \
  | grep -E '^[0-9]{2}:[0-9]{2} - [0-9]{2}:[0-9]{2}	' \
  | awk -F'\t' '{ split(substr($1, 1, 5), f, ":"); split(substr($1, 9, 5), t, ":"); print f[1] * 60 + f[2] "\t" t[1] * 60 + t[2] "\t" $2 }')

meeting=$(/opt/homebrew/bin/yabai -m query --windows 2>/dev/null \
  | /opt/homebrew/bin/jq -r '.[] | select(.app == "Microsoft Teams" and .role == "AXWindow" and .title != "" and (.title | contains(" | ") | not)) | .title' | head -1)
if [ -n "$meeting" ]; then
  [ -f "$started" ] || date +%s > "$started"
  mins=$(( ($(date +%s) - $(cat "$started")) / 60 ))
  # the event of that name that started last, from 15m before its start (joining early)
  event=$(printf '%s\n' "$all" | awk -F'\t' -v t="$meeting" -v n="$now" '$3 == t && $1 - 15 <= n' | sort -n | tail -1)
  if [ -n "$event" ]; then
    IFS=$'\t' read -r from to title <<< "$event"
    printf '%s\t%s\t%s\t%s\n' "$to" "$today" "$from" "$title" > "$joined"
    # back in after leaving: not done after all
    grep -vxF "$(printf '%s\t%s\t%s' "$today" "$from" "$title")" "$done_list" > "$done_list.$$" 2>/dev/null
    mv -f "$done_list.$$" "$done_list"
    color=$RED
    (( now >= to )) && color=$YELLOW
    rm -f "$shown"
    sketchybar --set "$NAME" drawing=on label="$title $(dur $mins)/$(dur $(( to - from )))" label.color=$color icon.color=$color
    exit 0
  fi
  # a call without an event (teams pill): no joined event, the calendar as usual below
  rm -f "$joined"
else
  rm -f "$started"
fi

# left the meeting before its end: done for today
if [ -f "$joined" ]; then
  IFS=$'\t' read -r to d from title < "$joined"
  [ "$d" = "$today" ] && (( now < to )) && printf '%s\t%s\t%s\n' "$d" "$from" "$title" >> "$done_list"
  rm -f "$joined"
fi

rows=$(printf '%s\n' "$all" | awk -F'\t' -v d="$today" -v done="$done_list" '
  BEGIN { while ((getline l < done) > 0) { split(l, p, "\t"); if (p[1] == d) gone[p[2] "\t" p[3]] = 1 } }
  NF == 3 && !(($1 "\t" $3) in gone)')

# going on now: the latest started one
cur=$(printf '%s\n' "$rows" | awk -F'\t' -v n="$now" '$1 <= n && n < $2' | sort -n | tail -1)
if [ -n "$cur" ]; then
  others=$(( $(printf '%s\n' "$rows" | awk -F'\t' -v n="$now" '$1 <= n && n < $2' | wc -l) - 1 ))
  IFS=$'\t' read -r from to title <<< "$cur"
  label="$title · till $(hm $to)"
  (( others > 0 )) && label="$label +$others"
  printf '%s\t%s\t%s\n' "$today" "$from" "$title" > "$shown"
  sketchybar --set "$NAME" drawing=on label="$label" label.color=$LABEL_COLOR icon.color=$LABEL_COLOR
  exit 0
fi

# next one today
next=$(printf '%s\n' "$rows" | awk -F'\t' -v n="$now" '$1 > n' | sort -n | head -1)
if [ -z "$next" ]; then
  rm -f "$shown"
  sketchybar --set "$NAME" drawing=off
  exit 0
fi
IFS=$'\t' read -r from to title <<< "$next"
in=$(( from - now ))
if (( in > 60 )); then
  label="$title at $(hm $from)"
else
  label="$title in ${in}m"
fi
color=$LABEL_COLOR
(( in <= 5 )) && color=$YELLOW
printf '%s\t%s\t%s\n' "$today" "$from" "$title" > "$shown"
sketchybar --set "$NAME" drawing=on label="$label" label.color=$color icon.color=$color
