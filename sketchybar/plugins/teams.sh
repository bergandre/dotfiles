#!/bin/bash
# teams presence, read from the newest teams log (there is no local api for it), and how long the mac has been idle
# green available, red busy / dnd / in a call, yellow away, red offline or teams not running

source "$HOME/.config/sketchybar/colors.sh"
logs="$HOME/Library/Group Containers/UBF8T346G9.com.microsoft.teams/Library/Application Support/Logs"

status=
if pgrep -xq MSTeams; then
  log=$(/bin/ls -t "$logs"/MSTeams_*.log 2>/dev/null | head -1)
  # PresenceUnknown shows up while teams is (re)connecting: the last real state is kept
  [ -n "$log" ] && status=$(tail -c 3000000 "$log" | grep -aoE 'availability: [A-Za-z]+' | grep -v PresenceUnknown | tail -1 | awk '{ print $2 }')
fi

case $status in
  Available)                 label=available; color=$GREEN ;;
  Busy)                      label=busy;      color=$RED ;;
  DoNotDisturb)              label=dnd;       color=$RED ;;
  OnThePhone|InACall)        label=call;      color=$RED ;;
  InAMeeting|InAConferenceCall) label=meeting; color=$RED ;;
  Presenting)                label=presenting; color=$RED ;;
  Away|AvailableIdle|BusyIdle) label=away;    color=$YELLOW ;;
  BeRightBack)               label=brb;       color=$YELLOW ;;
  *)                         label=offline;   color=$RED ;;
esac

# a call without a calendar event: "call 13m" (a meeting of an event is in the calendar pill, plugins/calendar.sh)
# call window: a teams window without " | " in its title ("Chat | ..." is the main one); calendar.sh writes
# calendar-joined when it is an event, and keeps teams-meeting, when the window showed up
tmp=${TMPDIR:-/tmp}
meeting=$(/opt/homebrew/bin/yabai -m query --windows 2>/dev/null \
  | /opt/homebrew/bin/jq -r '.[] | select(.app == "Microsoft Teams" and .role == "AXWindow" and .title != "" and (.title | contains(" | ") | not)) | .title' | head -1)
if [ -n "$meeting" ]; then
  [ -f "$tmp/teams-meeting" ] || date +%s > "$tmp/teams-meeting"
  if [ "$(cut -f4 "$tmp/calendar-joined" 2>/dev/null)" != "$meeting" ]; then
    mins=$(( ($(date +%s) - $(cat "$tmp/teams-meeting")) / 60 ))
    if (( mins >= 60 )); then
      label="call $(( mins / 60 ))h$(printf '%02d' $(( mins % 60 )))m"
    else
      label="call ${mins}m"
    fi
    color=$RED
  fi
fi

# afk: time since the last input
idle=$(ioreg -c IOHIDSystem | awk '/HIDIdleTime/ { print int($NF / 1e9); exit }')
if (( idle >= 3600 )); then
  afk="$(( idle / 3600 ))h$(( idle % 3600 / 60 ))m"
else
  afk="$(( idle / 60 ))m"
fi

# mic: input volume 0 is muted (mac_stuff/mic-mute.sh); speaker: system output muted
if [ "$(osascript -e 'input volume of (get volume settings)')" = 0 ]; then
  mic="$(printf '\xf3\xb0\x8d\xad')"; mic_color=$RED # nf-md-microphone_off
else
  mic="$(printf '\xf3\xb0\x8d\xac')"; mic_color=$GREY # nf-md-microphone
fi
if [ "$(osascript -e 'output muted of (get volume settings)')" = true ]; then
  spk="$(printf '\xf3\xb0\x96\x81')"; spk_color=$RED # nf-md-volume_off
else
  spk="$(printf '\xf3\xb0\x95\xbe')"; spk_color=$GREY # nf-md-volume_high
fi

sketchybar --set teams label="$label" label.color=$color icon.color=$color \
           --set teams.afk label="$afk"                                     \
           --set teams.mic icon="$mic" icon.color=$mic_color                \
           --set teams.spk icon="$spk" icon.color=$spk_color
