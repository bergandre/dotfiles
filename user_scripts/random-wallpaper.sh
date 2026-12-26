#!/bin/bash
# Author : me

# random-wallpaper.sh off kpop | on kpop   switch a folder off or on (this machine only), then pick a new set
# random-wallpaper.sh folders             what is on and off
case $1 in
  on|off) "$HOME/.local/bin/wallpaper-match.py" "$@" || exit 1 ;;
  folders) exec "$HOME/.local/bin/wallpaper-match.py" folders ;;
esac

PORTRAIT_MONITOR=( "DP-1")
ULTRAWIDE_MONITORS=( "DP-2" "DP-3" )
## Y2K vibes
TELEVISION_MONITOR=("HDMI-A-1")
## terminal colors come from the first connected monitor in this list
COLOR_PRIORITY=( "DP-3" "DP-2" "HDMI-A-1" "DP-1" )
declare -A MON_WP

# on login hyprpaper may not be up yet, wait up to 10s for its socket
HYPRPAPER_SOCK="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.hyprpaper.sock"
for i in {1..20}; do
  [ -S "$HYPRPAPER_SOCK" ] && break
  sleep 0.5
done

# only talk to connected monitors, hyprpaper errors with "Invalid monitor" otherwise
ACTIVE_MONITORS=$(hyprctl monitors -j | jq -r '.[].name')
set_wp() { grep -qx "$1" <<< "$ACTIVE_MONITORS" && hyprctl hyprpaper wallpaper "$1,$2"; }

# the set is always complete (2 ultrawide, portrait, 4k), also for monitors that are off right now;
# it is saved so a monitor connected later gets its wallpaper from the same set (--reapply)
SET_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/random-wallpaper-set"
if [ "$1" != "--reapply" ] || [ ! -s "$SET_FILE" ]; then
  # wallpapers that share their main colors, picked around one random wallpaper
  SET=$("$HOME/.local/bin/wallpaper-match.py") || exit 1
  echo "$SET" > "$SET_FILE"
fi
mapfile -t SET < "$SET_FILE"

MON_WP[${ULTRAWIDE_MONITORS[0]}]="${SET[0]}"
MON_WP[${ULTRAWIDE_MONITORS[1]}]="${SET[1]}"
MON_WP[$PORTRAIT_MONITOR]="${SET[2]}"
MON_WP[$TELEVISION_MONITOR]="${SET[3]}"

for MON in "${!MON_WP[@]}"; do
  echo "$MON ${MON_WP[$MON]}"
  set_wp "$MON" "${MON_WP[$MON]}"
done

# same set as before, so the colors are already right
[ "$1" = "--reapply" ] && exit

for MON in "${COLOR_PRIORITY[@]}";
do
  if grep -qx "$MON" <<< "$ACTIVE_MONITORS"; then
    # grayscale wallpapers have no source color, matugen would fall back to google blue
    SATURATION=$(magick "${MON_WP[$MON]}" -colorspace HSL -channel G -separate +channel -format '%[fx:mean]' info:)
    SCHEME="scheme-tonal-spot"
    if awk "BEGIN { exit !($SATURATION < 0.08) }"; then
      SCHEME="scheme-monochrome"
    fi
    # lights.sh picks the LED color from the same picture (led-color.py)
    echo "${MON_WP[$MON]}" > "$HOME/.cache/matugen/wallpaper"
    matugen image "${MON_WP[$MON]}" -m dark --prefer saturation -t "$SCHEME"
    pkill -SIGUSR2 ghostty
    pkill -SIGUSR1 -x nvim
    break
  fi
done
