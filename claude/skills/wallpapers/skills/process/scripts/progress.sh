#!/bin/bash
# Live progress bar of the running upscale (up.py). Ctrl+C closes the bar, not the upscale.
find_job() { # the job's own command line holds the output folder and every photo of the run
  local p
  for p in $(pgrep -x python); do
    mapfile -d '' -t args < "/proc/$p/cmdline"
    [[ ${args[1]} == */up.py ]] && { pid=$p; return 0; }
  done 2>/dev/null
  return 1
}
hm() { printf '%d:%02d:%02d' $(($1/3600)) $(($1%3600/60)) $(($1%60)); }

find_job || { echo "no upscale is running"; exit 1; }
cd "/proc/$pid/cwd" || exit 1   # its paths can be relative
up=${args[3]}; photos=("${args[@]:4}"); n=${#photos[@]}
start=$(($(date +%s) - $(ps -o etimes= -p "$pid")))
# the time per photo depends on its size, so the estimate counts pixels, not photos
mapfile -t px < <(identify -format '%[fx:w*h]\n' "${photos[@]/%/[0]}" | awk '{printf "%d\n", $1}')
total=0; for i in "${px[@]}"; do total=$((total+i)); done

trap 'printf "\e[?25h\n"; exit' INT TERM
printf '\e[?25l'   # hide the cursor
while kill -0 "$pid" 2>/dev/null; do
  now=$(date +%s); done_n=0; done_px=0; last=$start; cur=
  for i in "${!photos[@]}"; do   # photos are done in order
    f=${photos[i]##*/}; f=${f%.*}
    [ -e "$up/$f.png" ] || { cur=$f; break; }
    done_n=$((done_n+1)); done_px=$((done_px+px[i])); last=$(stat -c %Y "$up/$f.png")
  done
  pct=$((done_px*100/total))
  eta="estimating…"
  if ((done_n)); then
    left=$(((last-start)*(total-done_px)/done_px - (now-last))); ((left<0)) && left=0
    eta="$(hm $left) left, ends $(date -d "@$((now+left))" +%H:%M)"
  fi
  # a line wider than the window would wrap and leave a copy behind on every update
  read -r _ cols < <(stty size </dev/tty 2>/dev/null); ((cols)) || cols=80
  text="$pct%  $done_n/$n  $eta"
  more="  | $cur $(hm $((now-last)))"; ((${#text}+${#more}+12 < cols)) && text+=$more
  size=$((cols-${#text}-2)); ((size>30)) && size=30; ((size<0)) && size=0
  fill=$((pct*size/100))
  printf -v a '%*s' "$fill" ''; printf -v b '%*s' $((size-fill)) ''
  line="${a// /█}${b// /░} $text"
  printf '\r\e[K%s' "${line:0:cols-1}"
  sleep 1
done
printf '\n\e[?25hupscaling is over: %d of %d photos\n' "$(for f in "${photos[@]##*/}"; do [ -e "$up/${f%.*}.png" ] && echo; done | wc -l)" "$n"
