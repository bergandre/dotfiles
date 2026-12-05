#!/usr/bin/env bash
# AUTHOR AND IMPLEMENTER : CLAUDE
# Workspaces with a Claude Code session that waits for me.
# "hook" is called by the hooks in claude/settings.json and keeps one state file per session,
# "focus" jumps to the first waiting terminal, no arg prints the module.
set -euo pipefail

dir=$XDG_RUNTIME_DIR/claude-waiting
mkdir -p "$dir"

# rings the bell in the session's terminal: ghostty asks for attention, Hyprland marks the
# window urgent and waybar colours its workspace button until the window gets focus.
# Hooks have no /dev/tty, so the terminal is taken from the first parent that has one.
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

if [ "${1:-}" = hook ]; then
  input=$(cat)
  sid=$(jq -r .session_id <<<"$input")
  case $(jq -r .hook_event_name <<<"$input") in
    UserPromptSubmit)
      # ghostty is one process for all its windows, so a pid cannot tell them apart;
      # the first prompt is typed by hand, which makes the focused window the right one
      [ -e "$dir/$sid.win" ] || hyprctl activewindow -j | jq -r .address > "$dir/$sid.win"
      rm -f "$dir/$sid.wait"
      ;;
    Notification)
      # only real questions count; idle_prompt is just the "still waiting" reminder a minute after Stop
      case $(jq -r .notification_type <<<"$input") in
        permission_prompt|elicitation_dialog) ;;
        *) exit 0 ;;
      esac
      jq -r '"ask\t\(.cwd)"' <<<"$input" > "$dir/$sid.wait"
      bell
      ;;
    Stop)
      # finished while I was looking at it: nothing to report
      if [ "$(hyprctl activewindow -j | jq -r .address)" = "$(cat "$dir/$sid.win" 2>/dev/null)" ]; then
        rm -f "$dir/$sid.wait"
      else
        jq -r '"done\t\(.cwd)"' <<<"$input" > "$dir/$sid.wait"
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
  pkill -RTMIN+12 waybar || true
  exit 0
fi

clients=$(hyprctl clients -j)
active=$(hyprctl activewindow -j | jq -r .address)

# one line per waiting session: workspace, state, window address, directory
waiting=""
for f in "$dir"/*.wait; do
  [ -e "$f" ] || continue
  IFS=$'\t' read -r state cwd < "$f"
  addr=$(cat "${f%.wait}.win" 2>/dev/null || true)
  ws=$(jq -r --arg a "$addr" '.[] | select(.address == $a) | .workspace.name' <<<"$clients")
  # the terminal was closed without a SessionEnd
  if [ -z "$ws" ]; then rm -f "$f" "${f%.wait}.win"; continue; fi
  # a finished session only counts until I have looked at its window; a blocked one until answered
  if [ "$state" = done ] && [ "$addr" = "$active" ]; then rm -f "$f"; continue; fi
  waiting+="$ws"$'\t'"$state"$'\t'"$addr"$'\t'"$cwd"$'\n'
done
# "ask" sorts before "done", so a blocked session wins its workspace and comes first for focus
waiting=$(sort -t$'\t' -k1,1n -k2,2 <<<"$waiting" | sed '/^$/d')

if [ "${1:-}" = focus ]; then
  addr=$(sort -t$'\t' -k2,2 -s <<<"$waiting" | head -n1 | cut -f3)
  [ -n "$addr" ] && hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
  exit 0
fi

if [ -z "$waiting" ]; then
  echo '{"text": ""}'
  exit 0
fi

text=""
tooltip=""
class=done
seen=" "
while IFS=$'\t' read -r ws state addr cwd; do
  if [ "$state" = ask ]; then why="needs an answer"; else why="finished"; fi
  cwd_esc=$(sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<<"${cwd/#$HOME/\~}")
  tooltip+="$ws  $cwd_esc  ($why)"$'\n'
  [[ "$seen" == *" $ws "* ]] && continue
  seen+="$ws "
  # Pango markup: blocked on a question is bold, just finished is dimmed
  if [ "$state" = ask ]; then text+=" <b>$ws</b>"; class=ask; else text+=" <span fgalpha='60%'>$ws</span>"; fi
done <<<"$waiting"

jq -cn --arg text "󰚩$text" --arg tooltip "${tooltip%$'\n'}" --arg class "$class" \
  '{text: $text, tooltip: $tooltip, class: $class}'
