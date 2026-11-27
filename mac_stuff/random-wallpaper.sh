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

# Pick random unused wallpapers from a directory (one unless a count is given)
pick_random() {
  local dir="$1" count="${2:-1}"
  find "$dir" -type f ! -ipath '*/archive/*' ! -name '.DS_Store' \( \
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

# Main
# a different random wallpaper per space; the main display comes first and the
# wallpaper of the space it is showing right now gives the colors
WP=""
ASSIGN=()
while read -r UUID W H SPACES CURRENT; do
  DIR=$(dir_for "$W" "$H")
  [ -z "$(pick_random "$DIR")" ] && DIR="$ULTRAWIDE_DIR"
  [ -z "$(pick_random "$DIR")" ] && DIR="$QHD_DIR"
  echo "Setting wallpapers: $UUID ${W}x${H} $SPACES space(s) from $DIR"
  I=0
  while IFS= read -r SPACE_WP; do
    echo "  $SPACE_WP"
    ASSIGN+=("$UUID=$SPACE_WP")
    echo "$SPACE_WP" >> "$USED"
    [ -z "$WP" ] && [ "$I" -eq "$CURRENT" ] && WP="$SPACE_WP"
    I=$((I + 1))
  done < <(pick_random "$DIR" "$SPACES")
  # fewer wallpapers than spaces: they wrap around, so the current space may be past the list
  [ -z "$WP" ] && WP="${ASSIGN[0]#*=}"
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
