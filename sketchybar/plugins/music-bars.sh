#!/bin/bash
# the equalizer bars in the music pill: the mac take on the cava part of waybar/scripts/music.sh
# music.sh starts it while spotify plays; cava's frames (20 a second) become the music item's icon,
# and it stops on its own once music.sh has removed the playing flag
# audio-tap (mac_stuff/audio-tap.swift) is built on the first run, and again when the source changes

pidfile=/tmp/sketchybar-music-bars.pid
playing=/tmp/sketchybar-music-playing
tap=$HOME/.local/bin/audio-tap
src=$HOME/repositories/dotfiles/mac_stuff/audio-tap.swift

# one at a time (no flock on the mac): a running one keeps going
pid=$(cat "$pidfile" 2>/dev/null)
[ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && exit 0
echo $$ > "$pidfile"
# cava dies neither from a closed pipe nor from SIGTERM, it would keep the tap (and this script) going: stop both
trap 'rm -f "$pidfile"; pkill -xf "$tap"; pkill -9 -f "cava -p $HOME/.config/sketchybar/cava.conf"' EXIT

# the usage text in the plist is what macOS shows when it asks for "system audio recording"
if [ ! -x "$tap" ] || [ "$src" -nt "$tap" ]; then
  plist=$(mktemp)
  cat > "$plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>audio-tap</string>
<key>NSAudioCaptureUsageDescription</key><string>equalizer bars in the sketchybar music pill</string>
</dict></plist>
PLIST
  mkdir -p "${tap%/*}"
  swiftc -O -o "$tap" "$src" -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$plist"
  ok=$?
  rm -f "$plist"
  [ $ok -eq 0 ] || exit 1
fi

# UTF-8, so sed maps the digits to the bar characters
export LC_ALL=en_US.UTF-8
n=0
last=
while read -r wave; do
  [ $((n++ % 10)) -eq 0 ] && [ ! -e "$playing" ] && break
  [ "$wave" = "$last" ] && continue
  last=$wave
  sketchybar --set music icon="$wave"
done < <("$tap" 2> /dev/null | cava -p "$HOME/.config/sketchybar/cava.conf" | sed -l 's/;//g;y/01234567/▁▂▃▄▅▆▇█/')
