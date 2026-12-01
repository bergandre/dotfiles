#!/bin/bash
# Riga weather from open-meteo (no api key): the mac port of waybar/scripts/weather.sh
# the api response is cached and fetched at most every 10 min
# shows a toast when precipitation starts or stops; "details" (click) shows the full report as a toast
# colors: rain blue, wind grey/white/yellow/orange/red by strength, temps red/orange/yellow when warm, ice..blue..violet..magenta by cold (colors.sh)

export PATH="/opt/homebrew/bin:$PATH"
# work proxy etc: scripts started by sketchybar / skhd do not get the zsh environment
[ -f "$HOME/.config/sketchybar/env.local" ] && source "$HOME/.config/sketchybar/env.local"
NAME=weather
url='https://api.open-meteo.com/v1/forecast?latitude=56.95&longitude=24.11&timezone=Europe%2FRiga&wind_speed_unit=ms&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,wind_gusts_10m,relative_humidity_2m,is_day'
tmp=${TMPDIR:-/tmp}
cache=$tmp/sketchybar-weather.json
wet=$tmp/sketchybar-weather.wet
source "$HOME/.config/sketchybar/colors.sh"

# WMO weather codes -> nerd font glyph, short word
icon_of() {
  case $1 in
    0|1)        word=clear;    icon="󰖙"; (( day )) || icon="󰖔" ;;
    2)          word=cloudy;   icon="󰖕"; (( day )) || icon="󰼱" ;;
    3)          word=overcast; icon="󰖐" ;;
    45|48)      word=fog;      icon="󰖑" ;;
    51|53|55)   word=drizzle;  icon="󰖗" ;;
    56|57|66|67) word=sleet;   icon="󰙿" ;;
    61|63)      word=rain;     icon="󰖗" ;;
    65|80|81|82) word=showers; icon="󰖖" ;;
    71|73|75|77|85|86) word=snow; icon="󰖘" ;;
    95|96|99)   word=storm;    icon="󰙾" ;;
    *)          word="code $1"; icon="󰖐" ;;
  esac
}

# wind strength by Beaufort scale (m/s, rounded):
# weak 0-3 (calm..light breeze), normal 4-7 (gentle/moderate), mild 8-10 (fresh),
# strong 11-16 (strong breeze..near gale), extreme 17+ (gale and up)
wind_of() {
  if   (( $1 >= 17 )); then level=extreme; windc=$WIND_EXTREME
  elif (( $1 >= 11 )); then level=strong;  windc=$WIND_STRONG
  elif (( $1 >= 8 ));  then level=mild;    windc=$WIND_MILD
  elif (( $1 >= 4 ));  then level=normal;  windc=$WIND_NORMAL
  else                      level=weak;    windc=$WIND_WEAK
  fi
}

# temperature ranges (°C, rounded):
# hot 22+, warm 15..21, mild 5..14, chilly 0..4, frost -5..-1, cold -10..-6, bitter -15..-11, extreme -16 and below
temp_of() {
  if   (( $1 >= 22 ));  then tempc=$TEMP_HOT
  elif (( $1 >= 15 ));  then tempc=$TEMP_WARM
  elif (( $1 >= 5 ));   then tempc=$TEMP_MILD
  elif (( $1 >= 0 ));   then tempc=$TEMP_CHILLY
  elif (( $1 >= -5 ));  then tempc=$TEMP_FROST
  elif (( $1 >= -10 )); then tempc=$TEMP_COLD
  elif (( $1 >= -15 )); then tempc=$TEMP_BITTER
  else                       tempc=$TEMP_EXTREME
  fi
}

cap() { echo "$(echo "${1:0:1}" | tr '[:lower:]' '[:upper:]')${1:1}"; }

toast() {
  jq -n --arg head "$1" --arg body "$2" '{id: "weather", head: $head, body: $body, timeout: 5}' > "$tmp/toast-weather.json"
  "$HOME/repositories/dotfiles/mac_stuff/toast.sh" "$tmp/toast-weather.json"
}

# WMO codes 51+ are drizzle/rain/sleet/snow/showers/storm, below that is dry
# state file holds "wet|dry word" so "stopped" can name what stopped
notify_change() {
  local now was waswet wasword head
  now=dry; (( code >= 51 )) && now=wet
  [ -f "$wet" ] && read -r waswet wasword < "$wet"
  echo "$now $word" > "$wet"
  # no toast on the very first run (nothing to compare with)
  [[ -z $waswet || $waswet == "$now" ]] && return
  if [ "$now" = wet ]; then
    head="$(cap "$word") started"
  else
    head="$(cap "${wasword:-rain}") stopped"
  fi
  toast "$icon  $head" "Riga · now $word"$'\n'"${temp}°C · feels ${feels}°"$'\n'"󰖝 $wind m/s $level · gusts $gusts"
}

# refetch when stale; on failure keep showing the old data
if [ ! -f "$cache" ] || (( $(date +%s) - $(stat -f %m "$cache") > 600 )); then
  curl -sf --max-time 10 "$url" > "$cache.$$" && mv -f "$cache.$$" "$cache" && fetched=1 || rm -f "$cache.$$"
fi
[ -f "$cache" ] || exit 0

IFS=$'\t' read -r code day feels temp tempr wind gusts hum < <(
  jq -r '.current | [.weather_code, .is_day, (.apparent_temperature | round),
    .temperature_2m, (.temperature_2m | round), (.wind_speed_10m | round), (.wind_gusts_10m | round), .relative_humidity_2m] | @tsv' "$cache"
)
[ -z "$code" ] && exit 0

icon_of "$code"
wind_of "$wind"

if [ "$1" = details ]; then
  toast "$icon  Riga: $word" "${temp}°C, feels like ${feels}°"$'\n'"Wind $wind m/s ($level), gusts $gusts m/s"$'\n'"Humidity $hum%"
  exit 0
fi

[ -n "$fetched" ] && notify_change

# condition icon (the word is in the details toast) is blue while it rains/snows, wind takes its strength color
condc=$ICON_COLOR
(( code >= 51 )) && condc=$RAIN

# actual temp, then feels-like: both in the color of the actual temp's range, feels-like a bit dimmed (65% alpha)
# feels-like is dropped when it rounds to the same number
temp_of "$tempr"
dimc=0xa6${tempc#0xff}
showfeels=on; (( feels == tempr )) && showfeels=off

sketchybar --set "$NAME" icon="$icon" icon.color=$condc \
           --set "$NAME.temp" label="${tempr}°" label.color=$tempc icon.color=$tempc \
           --set "$NAME.feels" drawing=$showfeels label="${feels}°" label.color=$dimc icon.color=$dimc \
           --set "$NAME.wind" label="$wind m/s" label.color=$windc icon.color=$windc
