#!/bin/bash
# usage: dl-galleries.sh <kp-galleries.tsv>   downloads every gallery of galleries.js into its album folder
here=$(dirname "$(readlink -f "$0")"); tmp=$(mktemp -d)
cut -f1,2 "$1" | uniq | while IFS=$'\t' read -r d p; do
  awk -F'\t' -v d="$d" -v p="$p" '$1==d && $2==p {print $3}' "$1" > "$tmp/list"
  out=/dataHDD/Pictures/kpop/${d%%-*}/$d
  "$here/dl.sh" "$tmp/list" "$out" "$p-T" < /dev/null
  echo "$out  $p: want $(wc -l < "$tmp/list") got $(find "$out" -name "$p-T[0-9]*" -size +0 | wc -l)"
done
rm -r "$tmp"
