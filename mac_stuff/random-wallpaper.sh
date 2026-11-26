#!/bin/bash
# macOS wallpaper randomizer with matugen color generation
# Adapted from Hyprland version

ROOT_WP_DIR="$HOME/repositories/wallpapers"
ULTRAWIDE_DIR="$ROOT_WP_DIR/ultrawide/3440x1440"
QHD_DIR="$ROOT_WP_DIR/3840x2160"

# Ensure cargo bin is in PATH (for matugen)
export PATH="$HOME/.cargo/bin:$PATH"

# Pick a random wallpaper from a directory
pick_random() {
  local dir="$1"
  find "$dir" -type f ! -ipath '*/archive/*' ! -name '.DS_Store' \( \
    -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \
  \) 2>/dev/null | sort -R | head -n 1
}

# Set wallpaper on ALL spaces using Python script with private APIs
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON_VENV="$HOME/.local/share/wallpaper-venv/bin/python"
set_wallpaper() {
  local wp="$1"
  "$PYTHON_VENV" "$SCRIPT_DIR/set-wallpaper-all-spaces.py" "$wp"
}

# Main
WP=$(pick_random "$QHD_DIR")

if [ -z "$WP" ]; then
  WP=$(pick_random "$ULTRAWIDE_DIR")
fi

if [ -z "$WP" ]; then
  echo "No wallpapers found"
  exit 1
fi

echo "Setting wallpaper: $WP"
set_wallpaper "$WP"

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
