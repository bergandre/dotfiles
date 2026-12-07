#!/bin/bash
# spaces with a claude code or kiro session that waits for me: the mac port of waybar/scripts/claude-waiting.sh
# "hook" is called by the hooks (claude/settings.json, kiro/hooks/claude-waiting.json) and keeps one state
# file per session, "focus" jumps to the first waiting terminal, no arg paints the item
# kiro has no hook for its permission prompt, so its sessions only ever show up as finished

dir=/tmp/claude-waiting
mkdir -p "$dir"
NAME=${NAME:-claude}

focused() { yabai -m query --windows --window 2>/dev/null | jq -r '.id // empty'; }

# rings the bell in the session's terminal: ghostty asks for attention (the dock icon bounces)
# hooks have no /dev/tty, so the terminal is taken from the first parent that has one
bell() {
  local p=$PPID t
  while [ "${p:-0}" -gt 1 ]; do
    t=$(ps -o tty= -p "$p" | tr -d ' ')
    case $t in
      ""|\?*) p=$(ps -o ppid= -p "$p" | tr -d ' ') ;;
      *) printf '\a' > "/dev/$t"; return ;;
    esac
  done
}

if [ "$1" = hook ]; then
  input=$(cat)
  sid=$(jq -r .session_id <<< "$input")
  [ -n "$sid" ] && [ "$sid" != null ] || exit 0
  case $(jq -r .hook_event_name <<< "$input") in
    UserPromptSubmit)
      # ghostty is one process for all its windows, so a pid cannot tell them apart;
      # the first prompt is typed by hand, which makes the focused window the right one
      [ -e "$dir/$sid.win" ] || focused > "$dir/$sid.win"
      rm -f "$dir/$sid.wait"
      ;;
    Notification)
      # only real questions count; idle_prompt is just the "still waiting" reminder a minute after Stop
      case $(jq -r .notification_type <<< "$input") in
        permission_prompt|elicitation_dialog) ;;
        *) exit 0 ;;
      esac
      jq -r '"ask\t\(.cwd)"' <<< "$input" > "$dir/$sid.wait"
      bell
      ;;
    Stop)
      # finished while I was looking at it: nothing to report
      if [ "$(focused)" = "$(cat "$dir/$sid.win" 2>/dev/null)" ]; then
        rm -f "$dir/$sid.wait"
      else
        jq -r '"done\t\(.cwd)"' <<< "$input" > "$dir/$sid.wait"
        bell
      fi
      ;;
    PostToolUse)
      # a tool ran, so the permission prompt was answered
      grep -q '^ask' "$dir/$sid.wait" 2>/dev/null || exit 0
      rm -f "$dir/$sid.wait"
      ;;
    SessionEnd)
      rm -f "$dir/$sid.win" "$dir/$sid.wait"
      ;;
  esac
  # nothing on stdout: kiro hands a hook's output to the agent
  sketchybar --trigger claude_waiting > /dev/null 2>&1
  exit 0
fi

windows=$(yabai -m query --windows 2>/dev/null)
active=$(jq -r '.[] | select(."has-focus") | .id' <<< "$windows")

# one line per waiting session: space, state, window id
waiting=""
for f in "$dir"/*.wait; do
  [ -e "$f" ] || continue
  IFS=$'\t' read -r state cwd < "$f"
  win=$(cat "${f%.wait}.win" 2>/dev/null)
  space=$(jq -r --arg w "$win" '.[] | select((.id | tostring) == $w) | .space' <<< "$windows")
  # the terminal was closed without a SessionEnd
  if [ -z "$space" ]; then rm -f "$f" "${f%.wait}.win"; continue; fi
  # a finished session only counts until I have looked at its window; a blocked one until answered
  if [ "$state" = done ] && [ "$win" = "$active" ]; then rm -f "$f"; continue; fi
  waiting+="$space"$'\t'"$state"$'\t'"$win"$'\n'
done
# "ask" sorts before "done", so a blocked session comes first for focus
waiting=$(sort -t$'\t' -k1,1n -k2,2 <<< "$waiting" | sed '/^$/d')

if [ "$1" = focus ]; then
  win=$(sort -t$'\t' -k2,2 -s <<< "$waiting" | head -n 1 | cut -f3)
  [ -n "$win" ] && yabai -m window --focus "$win"
  exit 0
fi

if [ -z "$waiting" ]; then
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

# one label for all: orange when one of them needs an answer, grey when they are only finished
source "$HOME/.config/sketchybar/colors.sh"
color=$GREY
label=""
while IFS=$'\t' read -r space state win; do
  [ "$state" = ask ] && color=$ORANGE
  case " $label " in *" $space "*) continue ;; esac
  label="${label:+$label }$space"
done <<< "$waiting"

sketchybar --set "$NAME" drawing=on label="$label" icon.color=$color label.color=$color
