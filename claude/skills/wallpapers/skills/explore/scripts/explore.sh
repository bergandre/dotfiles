#!/bin/bash
# Candidate pictures for a topic: search -> look at sheets -> download the chosen ones.
#   explore.sh search "<query>" [pages] [extra]  Wallhaven, SFW, most favourited first; prints TSV rows
#                                                extra: more API parameters, e.g. "ratios=portrait"
#   explore.sh sheets <candidates.tsv> <work>    numbered contact sheets -> <work>/sheet-*.jpg
#   explore.sh get <picks.txt> <candidates.tsv> <outdir>
#                                                picks line: <id> <style>; saves <outdir>/<style>-<n>.<ext>
# candidates.tsv: id, resolution, page url, image url, thumbnail url. Rows from other sites can be added by
# hand in the same format (any unique id without spaces; the thumbnail may be the image itself).
set -e
UA="Mozilla/5.0 (X11; Linux x86_64) Chrome/130 Safari/537.36"
FONT=$(fc-match -f '%{file}' sans)
case $1 in
search)
  for p in $(seq "${3:-1}"); do
    # at least 1920x1080: smaller ones look bad even upscaled
    curl -sfG https://wallhaven.cc/api/v1/search --data-urlencode "q=$2" \
      -d "purity=100&sorting=favorites&atleast=1920x1080&page=$p${4:+&$4}" |
      jq -r '.data[] | [.id, .resolution, .url, .path, .thumbs.original] | @tsv'
    sleep 1.5   # the API allows 45 requests a minute
  done ;;
sheets)
  mkdir -p "$3/thumbs"; work=$(realpath "$3"); rm -f "$work"/sheet-*.jpg "$work"/part-*
  cut -f1,5 "$2" | sort -u | while IFS=$'\t' read -r id url; do
    [ -s "$work/thumbs/$id" ] || printf '%s\0%s\0' "$url" "$work/thumbs/$id"
  done | xargs -0 -r -P 6 -n 2 sh -c 'curl -sfL --retry 3 -A "$0" -o "$2" "$1" || echo "FAIL $1"' "$UA"
  # keep the order of the file, drop repeats
  awk -F'\t' '!seen[$1]++{print $1}' "$2" | split -l 30 - "$work/part-"
  cd "$work/thumbs"
  for g in "$work"/part-*; do
    ids=(); while read -r id; do [ -s "$id" ] && ids+=("$id[0]"); done < "$g"   # [0]: first frame of animated files
    magick montage -font "$FONT" -pointsize 15 -label '%f' "${ids[@]}" -tile 6x -geometry 300x220+4+4 \
      -background '#222' -fill white "$work/sheet-${g##*-}.jpg"
  done
  rm "$work"/part-*; ls "$work"/sheet-*.jpg ;;
get)
  mkdir -p "$4"; declare -A n
  while read -r id style; do
    [ -z "$id" ] && continue
    row=$(awk -F'\t' -v i="$id" '$1==i{print; exit}' "$3")
    [ -n "$row" ] || { echo "UNKNOWN $id"; continue; }
    IFS=$'\t' read -r _ res page url _ <<< "$row"
    grep -qsF "$page" "$4/sources.tsv" && { echo "have $id"; continue; }
    # continue the numbering of a style that already has files
    i=$(( ${n[$style]:-$(find "$4" -name "$style-[0-9]*" | wc -l)} + 1 ))
    ext=${url##*.}; ext=${ext%%\?*}; f="$style-$i.${ext,,}"
    if curl -sfL --retry 3 -A "$UA" -o "$4/$f" "$url" && file -b --mime-type "$4/$f" | grep -q ^image/; then
      n[$style]=$i; printf '%s\t%s\t%s\n' "$f" "$res" "$page" >> "$4/sources.tsv"; echo "$f $res"
    else rm -f "$4/$f"; echo "FAIL $id $url"; fi
  done < "$2" ;;
*) sed -n '2,11p' "$0"; exit 1 ;;
esac
