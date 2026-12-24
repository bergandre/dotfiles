#!/bin/bash
# Turn picked photos into wallpapers of the exact monitor sizes.
#   wp.sh list    <srcdir> > crops.txt         one line per photo, with default crop positions
#   wp.sh preview <srcdir> crops.txt <work>    numbered sheets of the crop frames -> <work>/preview-*.jpg
#   wp.sh upscale <srcdir> crops.txt <work>    AI-upscale the photos that need it  -> <work>/up/
#   wp.sh render  <srcdir> crops.txt <work> <subdir>   -> <work>/out/<monitor folder>/<subdir>/
#   wp.sh check   <srcdir> crops.txt <work> <subdir> <file> <x> <y>   before/after row -> <work>/check-<name>.png
#
# crops.txt line:  <L|P> <pos> <pos4k> <flag> <file>
#   L = ultrawide + 4K, P = portrait. pos: 0 = keep the top/left edge, 1 = the bottom/right one.
#   pos4k: "-" = same as pos. flag: "scan" = printed page, remove the print dots first; else "-".
set -e
HERE=$(dirname "$(readlink -f "$0")")
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/wallpaper-upscale"
MAX_STRETCH=1.2   # stretching further than this looks soft, so the upscaler takes over
FONT=$(fc-match -f "%{file}" sans)   # the ImageMagick default can be anything, even cursive
UW="ultrawide/3440x1440 3440 1440"; K4="3840x2160 3840 2160"; PT="portrait/2560x1440 1440 2560"

size() { magick "$1[0]" -auto-orient -format '%w %h\n' info:; }
targets() { [ "$1" = L ] && printf '%s\n' "$UW" "$K4" || echo "$PT"; }
stem() { local b; b=$(basename "$1"); echo "${b%.*}"; }

# geom w h W H pos -> "cw ch x y": the largest crop with the target's shape
geom() {
  awk -v w="$1" -v h="$2" -v W="$3" -v H="$4" -v p="$5" 'BEGIN{
    if (w*H > h*W) { cw=int(h*W/H+.5); ch=h } else { cw=w; ch=int(w*H/W+.5) }
    printf "%d %d %d %d\n", cw, ch, (w-cw)*p+.5, (h-ch)*p+.5 }'
}

needs_up() { # kind flag file
  [ "$2" = scan ] && return 0
  local w h d W H cw rest
  read -r w h < <(size "$3")
  while read -r d W H; do
    read -r cw rest < <(geom "$w" "$h" "$W" "$H" 0)
    awk -v a="$W" -v b="$cw" -v m=$MAX_STRETCH 'BEGIN{exit !(a/b > m)}' && return 0
  done < <(targets "$1")
  return 1
}

upname() { [ "$1" = scan ] && echo "$(stem "$2").scan" || stem "$2"; }

each() { # callback: runs it as  cb kind pos pos4k flag file
  local k p p4 fl f
  while read -r k p p4 fl f <&3; do
    [ -z "$k" ] && continue
    [ -f "$SRC/$f" ] || { echo "MISSING $f" >&2; exit 1; }
    [ "$p4" = - ] && p4=$p
    "$1" "$k" "$p" "$p4" "$fl" "$f"
  done 3< "$LIST"
}

cmd=$1; SRC=${2%/}; LIST=$3; WORK=${4:+$(realpath -m "$4")}; SUB=$5   # preview changes directory, so the path must be absolute
case $cmd in
list)
  find "$SRC" -maxdepth 1 -type f -printf '%f\n' | sort -V | while read -r f; do
    read -r w h < <(size "$SRC/$f" 2>/dev/null) || { echo "not an image: $f" >&2; continue; }
    # faces are usually in the upper part of a landscape photo
    [ "$w" -gt "$h" ] && echo "L 0.25 - - $f" || echo "P 0.5 - - $f"
  done ;;

preview)
  mkdir -p "$WORK/prev"; rm -f "$WORK"/prev/* "$WORK"/preview-*.jpg
  n=0
  one() {
    local w h d W H p cw ch x y s
    n=$((n+1)); read -r w h < <(size "$SRC/$5")
    while read -r d W H; do
      p=$2; [ "$W" = 3840 ] && p=$3
      read -r cw ch x y < <(geom "$w" "$h" "$W" "$H" "$p")
      # bright = kept, dark = cut off
      magick "$SRC/$5[0]" -auto-orient \( +clone -fill black -colorize 65 \) \
        \( -clone 0 -crop "${cw}x${ch}+$x+$y" +repage \) -delete 0 -geometry "+$x+$y" -composite \
        -resize 480x480 -background '#111' -fill white -gravity south -splice 0x24 -font "$FONT" -pointsize 16 \
        -annotate +0+4 "$(stem "$5")  ${W}x$H  pos $p" "$WORK/prev/$(printf '%s-%03d-%s' "$1" $n "$W").png"
    done < <(targets "$1")
  }
  each one
  for k in L P; do
    ls "$WORK/prev" | grep "^$k-" | split -l 12 - "$WORK/prev/$k.part-" || true
    for g in "$WORK/prev/$k".part-*; do
      [ -s "$g" ] || continue
      # shellcheck disable=SC2046
      (cd "$WORK/prev" && magick montage $(cat "$g") -tile 4x -geometry +4+4 -background '#222' "../preview-$k-${g##*-}.jpg")
    done
  done
  ls "$WORK"/preview-*.jpg ;;

upscale)
  mkdir -p "$WORK/up" "$WORK/descreen"
  todo=()
  one() {
    needs_up "$1" "$4" "$SRC/$5" || return 0
    local u; u=$(upname "$4" "$5")
    [ -s "$WORK/up/$u.png" ] && return 0
    if [ "$4" = scan ]; then
      # blur the print dots away, then shrink: a printed page holds no detail finer than its dots
      magick "$SRC/$5[0]" -auto-orient -gaussian-blur 0x3 -filter Lanczos -resize 33.34% "$WORK/descreen/$u.png"
      todo+=("$WORK/descreen/$u.png")
    else todo+=("$SRC/$5"); fi
  }
  each one
  echo "to upscale: ${#todo[@]}"
  [ ${#todo[@]} -eq 0 ] ||
    "$DATA/venv/bin/python" "$HERE/up.py" "$DATA/4xNomos8kHAT-L_otf.safetensors" "$WORK/up" "${todo[@]}" ;;

render)
  [ -n "$SUB" ] || { echo "subdir missing, e.g. kpop/aespa/lemonade" >&2; exit 1; }
  one() {
    local src="$SRC/$5" note=plain w h d W H p cw ch x y dst
    local grain=()
    if needs_up "$1" "$4" "$src"; then
      src="$WORK/up/$(upname "$4" "$5").png"; note=upscaled
      [ -s "$src" ] || { echo "NOT UPSCALED YET $5" >&2; exit 1; }
      # film grain hides the plastic skin the model leaves
      grain=(\( +clone -fill gray50 -colorize 100 -attenuate 0.35 +noise Gaussian -colorspace Gray \) -compose Overlay -composite)
    fi
    read -r w h < <(size "$src")
    while read -r d W H; do
      p=$2; [ "$W" = 3840 ] && p=$3
      read -r cw ch x y < <(geom "$w" "$h" "$W" "$H" "$p")
      dst="$WORK/out/$d/$SUB/$(stem "$5").jpeg"; mkdir -p "$(dirname "$dst")"
      magick "$src[0]" -auto-orient -crop "${cw}x${ch}+$x+$y" +repage -filter Lanczos -resize "${W}x$H!" \
        "${grain[@]}" -quality 93 "$dst"
      echo "$note $d/$SUB/$(basename "$dst")"
    done < <(targets "$1")
  }
  each one ;;

check)
  F=$6; X=$7; Y=$8
  label() { magick "$1" -gravity north -background '#111' -fill white -font "$FONT" -pointsize 24 -splice 0x40 -annotate +0+7 "$2" "$1"; }
  one() {
    [ "$5" = "$F" ] || return 0
    local d W H w h cw ch x y t="$WORK/check.tmp"; mkdir -p "$t"
    read -r d W H < <(targets "$1")
    read -r w h < <(size "$SRC/$5"); read -r cw ch x y < <(geom "$w" "$h" "$W" "$H" "$2")
    local fin="$WORK/out/$d/$SUB/$(stem "$5").jpeg"
    magick "$SRC/$5[0]" -auto-orient -crop "${cw}x${ch}+$x+$y" +repage -filter Lanczos -resize "${W}x$H!" -crop "700x450+$X+$Y" +repage "$t/b.png"
    magick "$fin" -crop "700x450+$X+$Y" +repage "$t/a.png"
    magick "$fin" -fill none -stroke red -strokewidth 12 -draw "rectangle $X,$Y $((X+700)),$((Y+450))" \
      -resize 600x450 -background '#111' -gravity center -extent 600x450 "$t/w.png"
    label "$t/w.png" "$(stem "$5") ${W}x$H"; label "$t/b.png" "BEFORE: plain resize, 1:1"; label "$t/a.png" "AFTER, 1:1"
    magick "$t/w.png" "$t/b.png" "$t/a.png" -background '#111' +append -bordercolor '#111' -border 6 "$WORK/check-$(stem "$5").png"
    rm -r "$t"; echo "$WORK/check-$(stem "$5").png"
  }
  each one ;;

*) sed -n '2,12p' "$0"; exit 1 ;;
esac
