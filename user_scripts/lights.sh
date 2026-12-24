#!/bin/bash
# Smart lights (Matter, via chip-tool):
#   lights.sh list                          every light: on/off, brightness ("all" = any on)
#   lights.sh item <name|all>               the same for one light
#   lights.sh item <name|all> [--on | --off | --toggle|-t] [--set-color|-c <#hex>] [--set-brightness|-sb <1-100>]
#   lights.sh follow                        lights take the wallpaper color, now and on every change
#   lights.sh normie                        plain warm white, wallpaper changes are ignored
#   lights.sh scene                         next of the scenes below (wallpaper changes are ignored)
# the PC LEDs (rgb-sync.sh) follow every mode and "all": on/off/toggle and color
# hooks: "color <#hex|file>" from matugen, "restore" at boot (lights-restore.service)

# name -> "node endpoint"; node ids are given at pairing (chip-tool pairing code <node> <code>)
declare -A LIGHTS=(
  [strip]="1 1"
  [living-small]="2 1"
  [living-large]="3 1"
  [bedroom]="4 1"
)
ORDER=(strip living-small living-large bedroom)

# scenes: "title|light=#hex light=#hex ..."; lights not named keep what they have, pc= is the PC LEDs.
# the strip can only take one color over Matter; a green + pink mix needs Govee's LAN API (not set up yet)
GREEN=00FF00
PINK=FF3399
SCENES=(
  "Green & pink|strip=$GREEN living-small=$PINK living-large=$GREEN bedroom=$PINK pc=$PINK"
)

WARM=370 # mireds, 2700K (normie)
COOL=153 # mireds, 6500K (black and white wallpapers)
# the same warm white on the PC; rgb-sync.sh's LED gamma turns it into about #FFB46E
WARM_HEX="#FFDAAE"
MODE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/lights-mode"
# exists while "all" is switched off, so a boot keeps the PC dark
OFF_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/lights-off"
COLOR_FILE="$HOME/.cache/matugen/lights-color"
# the wallpaper matugen took its colors from (random-wallpaper.sh writes it)
WALLPAPER_FILE="$HOME/.cache/matugen/wallpaper"
# chip-tool runs as a server (chip-tool.service) that keeps sessions to the lights open
SERVER=ws://127.0.0.1:9002

# one command at a time: a key press and the matugen hook can overlap
exec 9>"$XDG_RUNTIME_DIR/lights.lock"
flock 9

# ct <name> <cluster> <command> [args]: node and endpoint go last; prints chip-tool's json reply
# about 1 call in 20 dies with "I/O failure", so retry; safe, every command sent is absolute
ct() {
  local name=$1 i; shift
  for i in 1 2 3; do
    echo "$* ${LIGHTS[$name]}" | websocat -1 "$SERVER" 2>/dev/null && return
    sleep 0.3
  done
  echo "lights: no answer from chip-tool for $name" >&2
  return 1
}
# percent <name>: brightness 0-100 (Matter's level is 1-254); ? if the light doesn't answer
percent() {
  local P
  P=$(ct "$1" levelcontrol read current-level | jq -r '.results[0].value // empty | . * 100 / 254 | round' 2>/dev/null)
  echo "${P:-?}"
}
is_on() { ct "$1" onoff read on-off | jq -e '.results[0].value == true' >/dev/null; }
# the sync hint makes mako replace the last lights toast instead of stacking a new one
toast() { notify-send -a lights -t 1500 -h string:x-canonical-private-synchronous:lights "Lights" "$1"; }
# the last two 1s: apply to a light that is off as well, without turning it on
# white [mireds]: warm unless told otherwise
white() { for L in "${ORDER[@]}"; do ct "$L" colorcontrol move-to-color-temperature "${1:-$WARM}" 5 1 1 >/dev/null; done; }

color() {
  local IN=$1 H S
  [ -f "$IN" ] && IN=$(<"$IN")
  # hue and saturation as they are in the color (HSV saturation = how far from white,
  # which is what Matter's saturation means); a pale color stays pale, but at least 25 %
  # so it never reads as white. grey (monochrome scheme) -> cool white, like the wallpaper
  read -r H S < <(magick xc:"$IN" -colorspace HSB -format '%[fx:round(r*254)] %[fx:g]' info:)
  if awk "BEGIN { exit !($S < 0.05) }"; then
    white $COOL
  else
    S=$(awk "BEGIN { s = $S < 0.25 ? 0.25 : $S; print int(s * 254 + 0.5) }")
    for L in "${ORDER[@]}"; do ct "$L" colorcontrol move-to-hue-and-saturation "$H" "$S" 5 1 1 >/dev/null; done
  fi
}

# the strip's firmware ignores its on-level and drops to 1 % about a second after every switch-on;
# a level sent before that is overwritten, so wait it out and set full brightness again
# the drop sometimes comes later, so read it back and set again until it holds (up to 3 times)
lift_strip() {
  sleep 1.5
  for i in 1 2 3; do
    ct strip levelcontrol move-to-level 254 0 0 0 >/dev/null
    sleep 1
    ct strip levelcontrol read current-level | jq -e '.results[0].value == 254' >/dev/null && return
  done
}

# led: the wallpaper's color for LEDs, vivid and never the skin (led-color.py); matugen's as is
# if that fails
led() {
  "$HOME/.local/bin/led-color.py" "$(<"$WALLPAPER_FILE")" "$(<"$COLOR_FILE")" 2>/dev/null || cat "$COLOR_FILE"
}

# PC LEDs before the bulbs: they are local and fast, a slow bulb must not hold them up
pc() { "$HOME/.local/bin/rgb-sync.sh" "$1"; }

# pc_mode: PC LEDs in the color of the current mode (no mode file yet = follow)
pc_mode() {
  local M N P
  read -r M N 2>/dev/null < "$MODE_FILE"
  case $M in
    normie) pc "$WARM_HEX" ;;
    scene)
      for P in ${SCENES[$N]#*|}; do [ "${P%%=*}" = pc ] && pc "#${P#*=}" && return; done ;;
    *) pc "$(led)" ;;
  esac
}

# set_hex <name> <hex>: exactly that color (no pastel handling, picked by hand); also while off
set_hex() {
  local H S
  read -r H S < <(magick xc:"#${2#\#}" -colorspace HSB -format '%[fx:round(r*254)] %[fx:round(g*254)]' info:)
  ct "$1" colorcontrol move-to-hue-and-saturation "$H" "$S" 5 1 1 >/dev/null
}

# line <name>: "name  on/off  N %"
line() {
  local P=off
  is_on "$1" && P=on
  printf '%-14s %-4s %s %%\n' "$1" "$P" "$(percent "$1")"
}

usage() { sed -n '2,10s/^# //p' "$0"; exit 1; }

case $1 in
  list)
    ANY=off OUT=
    for L in "${ORDER[@]}"; do
      OUT+=$(line "$L")$'\n'
      [[ $OUT == *" on "* ]] && ANY=on
    done
    printf '%-14s %s\n%s' all $ANY "$OUT"
    ;;
  item)
    NAME=$2
    [ "$NAME" = all ] || [ -n "${LIGHTS[$NAME]}" ] || { echo "unknown light: $NAME (lights.sh list)" >&2; exit 1; }
    shift 2
    POWER= HEX= LEVEL=
    while [ $# -gt 0 ]; do
      case $1 in
        --on) POWER=on ;;
        --off) POWER=off ;;
        --toggle|-t) POWER=toggle ;;
        --set-color|-c) HEX=${2#\#}; shift
          [[ $HEX =~ ^[0-9A-Fa-f]{6}$ ]] || { echo "--set-color takes #rrggbb" >&2; exit 1; } ;;
        --set-brightness|-sb) LEVEL=$2; shift
          [[ $LEVEL =~ ^[0-9]+$ ]] && (( LEVEL >= 1 && LEVEL <= 100 )) || { echo "--set-brightness takes 1-100" >&2; exit 1; } ;;
        *) usage ;;
      esac
      shift
    done

    if [ "$NAME" = all ]; then
      NAMES=("${ORDER[@]}")
    else
      NAMES=("$NAME")
    fi

    # no flags: print ("all" prints the list)
    if [ -z "$POWER$HEX$LEVEL" ]; then
      [ "$NAME" = all ] && exec "$0" list
      line "$NAME"
      exit
    fi

    # toggle: one light flips; all: any on -> all off
    if [ "$POWER" = toggle ]; then
      POWER=on
      for L in "${NAMES[@]}"; do is_on "$L" && POWER=off && break; done
    fi
    # the strip needs its brightness lifted only when it really goes from off to on
    LIFT=
    [ "$POWER" = on ] && [[ " ${NAMES[*]} " == *" strip "* ]] && ! is_on strip && LIFT=1

    # PC LEDs go with "all": dark when off, the mode's color (or the one given) when on
    if [ "$NAME" = all ]; then
      [ "$POWER" = off ] && { touch "$OFF_FILE"; pc off; }
      [ "$POWER" = on ] && rm -f "$OFF_FILE"
      if [ ! -e "$OFF_FILE" ]; then
        if [ -n "$HEX" ]; then pc "#$HEX"; elif [ "$POWER" = on ]; then pc_mode; fi
      fi
    fi

    [ -n "$HEX" ] && for L in "${NAMES[@]}"; do set_hex "$L" "$HEX"; done
    [ -n "$POWER" ] && for L in "${NAMES[@]}"; do ct "$L" onoff $POWER >/dev/null; done
    [ -n "$POWER" ] && toast "$NAME $POWER"
    [ -n "$LIFT" ] && lift_strip
    # after the lift, which would overwrite it
    [ -n "$LEVEL" ] && for L in "${NAMES[@]}"; do ct "$L" levelcontrol move-to-level $(( LEVEL * 254 / 100 )) 5 0 0 >/dev/null; done
    ;;
  scene)
    # mode file holds "scene N" while a scene is on; the key moves to the next one, wrapping around
    read -r M N 2>/dev/null < "$MODE_FILE"
    [ "$M" = scene ] && N=$(( (N + 1) % ${#SCENES[@]} )) || N=0
    echo "scene $N" > "$MODE_FILE"
    TITLE=${SCENES[$N]%%|*}
    toast "Scene: $TITLE"
    rm -f "$OFF_FILE"
    pc_mode
    for PAIR in ${SCENES[$N]#*|}; do
      L=${PAIR%%=*}
      [ "$L" = pc ] && continue
      set_hex "$L" "${PAIR#*=}"
      ct "$L" onoff on >/dev/null
    done
    [[ ${SCENES[$N]} == *strip=* ]] && lift_strip
    ;;
  follow)
    echo follow > "$MODE_FILE"
    toast "Follow wallpaper"
    [ -e "$OFF_FILE" ] || pc_mode
    color "$(led)"
    ;;
  normie)
    echo normie > "$MODE_FILE"
    toast "Normie"
    [ -e "$OFF_FILE" ] || pc_mode
    white
    ;;
  color)
    # only in follow mode (normie and scenes ignore the wallpaper); no mode file yet = follow
    [ -s "$MODE_FILE" ] && [ "$(<"$MODE_FILE")" != follow ] && exit
    C=${2:-$(led)}
    [ -e "$OFF_FILE" ] || pc "$C"
    color "$C"
    ;;
  restore)
    if [ -e "$OFF_FILE" ]; then pc off; else pc_mode; fi
    ;;
  *)
    usage
    ;;
esac
