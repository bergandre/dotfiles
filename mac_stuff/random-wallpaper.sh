#!/bin/bash
# macOS wallpaper randomizer with matugen color generation
# Adapted from Hyprland version

ROOT_WP_DIR="$HOME/repositories/wallpapers"
ULTRAWIDE_DIR="$ROOT_WP_DIR/ultrawide"
PORTRAIT_DIR="$ROOT_WP_DIR/portrait/2560x1440"
QHD_DIR="$ROOT_WP_DIR/3840x2160"

# Ensure cargo bin is in PATH (for matugen)
export PATH="$HOME/.cargo/bin:$PATH"

# Wallpapers already handed out this run, so two displays never share one
USED=$(mktemp)
trap 'rm -f "$USED"' EXIT

# Folders switched off on this machine (wallpaper-match.py off <folder>), as find arguments
SKIP=()
load_skip() {
  while read -r name; do SKIP+=( ! -path "*/$name/*" ); done < <("$PYTHON_VENV" "$MATCH" skipped)
}

# Pick random unused wallpapers from a directory (one unless a count is given)
pick_random() {
  local dir="$1" count="${2:-1}"
  find "$dir" -type f "${SKIP[@]}" ! -name '.DS_Store' \( \
    -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \
  \) 2>/dev/null | grep -vxF -f "$USED" | sort -R | head -n "$count"
}

# Wallpaper directory matching a display's shape: 21:9 and wider, portrait, or the rest
dir_for() {
  local w="$1" h="$2"
  if [ "$h" -gt "$w" ]; then
    echo "$PORTRAIT_DIR"
  elif [ $((w * 9)) -ge $((h * 21)) ]; then
    echo "$ULTRAWIDE_DIR"
  else
    echo "$QHD_DIR"
  fi
}

# Set wallpaper on ALL spaces using Python script with private APIs
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON_VENV="$HOME/.local/share/wallpaper-venv/bin/python"
set_wallpaper() {
  "$PYTHON_VENV" "$SCRIPT_DIR/set-wallpaper-all-spaces.py" "$@"
}
MATCH="$SCRIPT_DIR/../user_scripts/wallpaper-match.py"

# random-wallpaper.sh off kpop | on kpop   switch a folder off or on (this machine only), then pick a new set
# random-wallpaper.sh folders             what is on and off
case $1 in
  on|off) "$PYTHON_VENV" "$MATCH" "$@" || exit 1 ;;
  folders) exec "$PYTHON_VENV" "$MATCH" folders ;;
esac
load_skip

# Wallpapers that share their main colors (ultrawide, ultrawide, portrait, 4k),
# picked around one random wallpaper by the linux script
SET=$(mktemp)
trap 'rm -f "$USED" "$SET"' EXIT
"$PYTHON_VENV" "$MATCH" > "$SET"

# The next wallpaper of the set that lives in a directory, random when the set has none left
pick_matching() {
  local wp
  wp=$(grep -F "$1/" "$SET" | grep -vxF -f "$USED" | head -n 1)
  [ -n "$wp" ] && echo "$wp" || pick_random "$1"
}

# Main
# one wallpaper of the set per display, shared by all its spaces; the main display
# comes first and its wallpaper gives the colors
WP=""
ASSIGN=()
while read -r UUID W H SPACES CURRENT; do
  DIR=$(dir_for "$W" "$H")
  [ -z "$(pick_random "$DIR")" ] && DIR="$ULTRAWIDE_DIR"
  [ -z "$(pick_random "$DIR")" ] && DIR="$QHD_DIR"
  DISPLAY_WP=$(pick_matching "$DIR")
  echo "Setting wallpaper: $UUID ${W}x${H} $SPACES space(s) from $DIR"
  echo "  $DISPLAY_WP"
  ASSIGN+=("$UUID=$DISPLAY_WP")
  echo "$DISPLAY_WP" >> "$USED"
  [ -z "$WP" ] && WP="$DISPLAY_WP"
done < <(set_wallpaper --displays)

if [ -z "$WP" ]; then
  echo "No wallpapers found"
  exit 1
fi

set_wallpaper "${ASSIGN[@]}"

# Generate terminal colors with matugen
SCHEME="scheme-tonal-spot"

# Check saturation if ImageMagick is available - use monochrome for grayscale images
if command -v magick &>/dev/null; then
  SATURATION=$(magick "$WP" -colorspace HSL -channel G -separate +channel -format '%[fx:mean]' info:)
  if awk "BEGIN { exit !($SATURATION < 0.08) }"; then
    SCHEME="scheme-monochrome"
  fi
fi

matugen -c ~/.config/matugen/config-mac.toml image "$WP" -m dark -t "$SCHEME" --prefer saturation

# Signal apps to reload colors
pkill -SIGUSR2 ghostty 2>/dev/null
pkill -SIGUSR1 -x nvim 2>/dev/null

echo "Done!"
