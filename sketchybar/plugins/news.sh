#!/bin/bash
# newsboat unread items, one at a time, as "Source: title": the mac port of waybar/scripts/news.sh
# the item is picked by clock; sketchybar scrolls a long title by itself (label.max_chars + scroll_texts)
# runs every 2s (one tick), so the label is only touched when the item changes: a set restarts the scroll

export PATH="/opt/homebrew/bin:$PATH"
# work proxy etc: scripts started by sketchybar / skhd do not get the zsh environment
[ -f "$HOME/.config/sketchybar/env.local" ] && source "$HOME/.config/sketchybar/env.local"
export LC_ALL=en_US.UTF-8
NAME=${NAME:-news}
width=65   # same as label.max_chars in items/news.sh
short=4    # ticks to show an item that fits
db=${NEWS_DB:-$HOME/.local/share/newsboat/cache.db}
urls=${NEWS_URLS:-$HOME/.config/newsboat/urls}
tmp=${TMPDIR:-/tmp}
cache=$tmp/sketchybar-news.cache
cur=$tmp/sketchybar-news-url
stamp=$tmp/sketchybar-news-reload
us=$'\x1f'   # field separator: titles can contain tabs and pipes
now=$(date +%s)

# newsboat only reloads while the TUI is open, so fetch in the background every 15 min
# after the reload, items published over 2 days ago are marked read
last=$(cat "$stamp" 2>/dev/null)
if (( now - ${last:-0} > 900 )) && command -v newsboat > /dev/null; then
  echo "$now" > "$stamp"
  stale="update rss_item set unread = 0 where unread = 1 and pubDate < strftime('%s', 'now', '-2 days')"
  ( newsboat -x reload; sqlite3 -cmd ".timeout 2000" "$db" "$stale" ) > /dev/null 2>&1 &
fi
[ -f "$db" ] || { sketchybar --set "$NAME" drawing=off; exit 0; }

# rebuild the item list only when newsboat's db (or the feed names) changed
# cache: line 1 = total ticks, then per item: slot, source, url, alert, title
build() {
  sqlite3 -separator "$us" "file:$db?mode=ro" \
    "select i.feedurl, f.title, i.title, i.url from rss_item i join rss_feed f on f.rssurl = i.feedurl
     where i.unread = 1 and i.deleted = 0 order by i.pubDate desc" |
  awk -F "$us" -v OFS="$us" -v urls="$urls" -v width="$width" -v short="$short" '
    # feed display names: the "~Name" from the urls file, keyed by feed url
    # a feed tagged "alert" there gets its items shown in red
    BEGIN {
      while ((getline line < urls) > 0) {
        if (line ~ /^#/ || line == "") continue
        u = line; sub(/[ \t].*/, "", u)
        if (match(line, /"~[^"]+"/)) name[u] = substr(line, RSTART + 2, RLENGTH - 3)
        tags = line; sub(/^[^ \t]+/, "", tags); sub(/".*/, "", tags)
        if ((" " tags " ") ~ /[ \t]alert[ \t]/) alert[u] = 1
      }
    }
    {
      feedname = ($1 in name) ? name[$1] : $2
      # bar prefix from the display name: "YouTube: Kargoz" -> KargozYT, "Wowhead: Forever" -> Wowhead
      src = feedname
      if (src ~ /^YouTube: /) { sub(/^YouTube: /, "", src); src = src "YT" }
      else sub(/:.*/, "", src)
      over = length(src) + 2 + length($3) - width
      # a long title gets extra ticks to scroll through
      slot = over > 0 ? short + int(over / 3) + 1 : short
      total += slot
      rows[NR] = slot OFS src OFS $4 OFS (($1 in alert) ? 1 : 0) OFS $3
    }
    END { print total + 0; for (i = 1; i <= NR; i++) print rows[i] }' > "$cache.$$"
  mv -f "$cache.$$" "$cache"
}
if [ ! -f "$cache" ] || [ "$db" -nt "$cache" ] || [ "$urls" -nt "$cache" ]; then build; fi

total=$(head -n 1 "$cache")
if [ "${total:-0}" -eq 0 ]; then
  rm -f "$cur"
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

# walk the slots to find the item for "now"
row=$(awk -F "$us" -v t=$(( now / 2 % total )) 'NR > 1 { if (t < $1) { print; exit } t -= $1 }' "$cache")
IFS=$us read -r slot src url alert title <<< "$row"

# same item as last tick: leave the label alone (news_change, sent after a click, always redraws)
[ "$SENDER" != news_change ] && [ "$(cat "$cur" 2>/dev/null)" = "$url" ] && exit 0
echo "$url" > "$cur"

source "$HOME/.config/sketchybar/colors.sh"
color=$LABEL_COLOR
[ "$alert" = 1 ] && color=$RED
sketchybar --set "$NAME" drawing=on label="$src: $title" label.color=$color icon.color=$color
