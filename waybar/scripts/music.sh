#!/bin/bash
# now playing via playerctl, replaces the built-in mpris module (it segfaults waybar)
# runs forever: cava (cava.conf) prints a frame of bars 20 times a second, each one is a line
# for waybar; the text is re-read every 10th frame (--follow doesn't emit on position changes)

# UTF-8 locale so sed maps to the bar characters and ${s:i:n} slices characters, not bytes
export LC_ALL=C.UTF-8

esc() { local s=${1//&/&amp;}; s=${s//</&lt;}; echo "${s//>/&gt;}"; }

# sets $status and $line (the waybar json, bars not in it yet); empty text hides the pill
refresh() {
  status=
  line='{"text":""}'
  # \x1f as separator: tab is IFS whitespace, so an empty artist would shift fields
  # music-ctl.sh picks spotify or soundcloud, whichever is playing / played last
  p=$(~/.config/waybar/scripts/music-ctl.sh) || return
  IFS=$'\x1f' read -r status artist title pos len vol player < <(
    playerctl -p "$p" metadata --format \
      $'{{lc(status)}}\x1f{{artist}}\x1f{{title}}\x1f{{duration(position)}}\x1f{{duration(mpris:length)}}\x1f{{volume}}\x1f{{playerName}}' 2>/dev/null
  )
  [ -z "$status" ] && return
  [ "$p" = soundcloud_desktop ] && v=$(~/.config/waybar/scripts/music-ctl.sh volume) && vol=$v

  # marquee: long "artist-title" scrolls through a fixed-width window, 2 chars per second
  width=18
  name="$artist-$title"
  if [ ${#name} -gt $width ]; then
    loop="$name   ·   "
    i=$(( $(date +%s%N) / 500000000 % ${#loop} ))
    name="$loop$loop"
    name=${name:i:width}
  fi

  vol=$(awk "BEGIN { printf \"%d\", $vol * 100 + 0.5 }")
  time="$pos/$len"

  # playing: the text starts where the bars go; paused: flat grey bars
  case "$status" in
    playing) text=" $(esc "$name")  $time  󰕾 $vol%" ;;
    paused)  text="<span color='grey'>▁▁▁▁▁▁ $(esc "$name")  $time  󰕾 $vol%</span>" ;;
    *)       status=; return ;;
  esac

  line=$(jq -cn --arg text "$text" --arg class "$status" --arg tooltip "$(esc "$artist - $title ($player)")" \
    '{text: $text, class: $class, tooltip: $tooltip}')
}

# cava through < <(...), not a pipe into the loop: a reload kills only this shell, and a loop in a
# pipe's subshell would live on (cava and sed do stop then, their reader is gone)
n=0
while read -r wave; do
  (( n++ % 10 )) || refresh
  # bars in front of the text without a jq call per frame: jq -c always starts with {"text":"
  [ "$status" = playing ] && out="{\"text\":\"$wave${line#'{"text":"'}" || out=$line
  [ "$out" = "$last" ] && continue
  last=$out
  echo "$out"
done < <(cava -p ~/.config/waybar/cava.conf | sed -u 's/;//g;y/01234567/▁▂▃▄▅▆▇█/')
