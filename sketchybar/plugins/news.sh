#!/bin/bash
# newsboat unread items, one at a time, as "Source: title": the mac port of waybar/scripts/news.sh
# sketchybar scrolls a long title by itself (label.max_chars + scroll_texts): out to the left, back in from
# the right. A pass can only start on the bar's 1s tick after this script ran (it runs every 2s), and a new
# label does not stop a pass in flight. So this keeps track of the pass: an item gets $passes full passes
# and the next one is only set while the text is at rest.

export PATH="/opt/homebrew/bin:$PATH"
# work proxy etc: scripts started by sketchybar / skhd do not get the zsh environment
[ -f "$HOME/.config/sketchybar/env.local" ] && source "$HOME/.config/sketchybar/env.local"
export LC_ALL=en_US.UTF-8
NAME=${NAME:-news}
width=65   # same as label.max_chars in items/news.sh
base=200   # same as label.scroll_duration in items/news.sh: the speed, the real value is set per item below
passes=2   # how often a long title scrolls past before the next item
hold=8000  # ms to show an item that fits
db=${NEWS_DB:-$HOME/.local/share/newsboat/cache.db}
urls=${NEWS_URLS:-$HOME/.config/newsboat/urls}
tmp=${TMPDIR:-/tmp}
cache=$tmp/sketchybar-news.rows
cur=$tmp/sketchybar-news-url   # the shown item, read by news-open.sh
state=$tmp/sketchybar-news.state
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
# cache, per item: scroll_duration, ms one pass takes (0: it fits), source, url, alert, title
build() {
  sqlite3 -separator "$us" "file:$db?mode=ro" \
    "select i.feedurl, f.title, i.title, i.url from rss_item i join rss_feed f on f.rssurl = i.feedurl
     where i.unread = 1 and i.deleted = 0 order by i.pubDate desc" |
  awk -F "$us" -v OFS="$us" -v urls="$urls" -v width="$width" -v base="$base" '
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
      len = length(src) + 2 + length($3)
      dur = base; ms = 0
      if (len > width) {
        # a pass takes scroll_duration / 60 * r seconds: the whole text out, then the visible width back in
        # the speed is nudged so that is 2k - 1.5s: the text is back at rest half a second before a run of
        # this script, and the next pass starts a second after that run
        r = len / width + 1
        k = int((base / 60 * r + 1.5) / 2 + 0.5)
        dur = int(60 * (2 * k - 1.5) / r + 0.5)
        ms = (2 * k - 1.5) * 1000
      }
      print dur, ms, src, $4, (($1 in alert) ? 1 : 0), $3
    }' > "$cache.$$"
  mv -f "$cache.$$" "$cache"
}
if [ ! -f "$cache" ] || [ "$db" -nt "$cache" ] || [ "$urls" -nt "$cache" ]; then build; fi

if [ ! -s "$cache" ]; then
  rm -f "$cur" "$state"
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

# state: the shown item's url and row, passes it still gets, and when the pass in flight is over (epoch ms)
[ -f "$state" ] && IFS=$us read -r url idx left free_at < "$state"
idx=${idx:-1} left=${left:-0} free_at=${free_at:-0}
now=$(perl -MTime::HiRes=time -e 'printf "%d", time * 1000')
next_pass=$(( now + 1000 ))   # the bar's next tick: a pass starts there if none is in flight

# a click (news_change, sent by news-open.sh) or a reload: draw now, and leave the timing to the next run
redraw=
case "$SENDER" in news_change | forced) redraw=1 ;; esac

# mid pass (250ms of slack: the text is back at rest a good second before the tick)
[ -z "$redraw" ] && (( next_pass < free_at - 250 )) && exit 0

# the shown item stays while it has passes left; otherwise the one after it, or, when it is gone
# (read, or dropped as stale), the one that moved into its row
step=1
if [ -n "$redraw" ] || (( left > 0 )); then step=0; fi
row=$(awk -F "$us" -v OFS="$us" -v u="$url" -v i="$idx" -v step="$step" '
  { rows[NR] = $0; if ($4 == u) found = NR }
  END { n = found ? found + step : i; n = (n - 1) % NR + 1; print n, (n == found && !step), rows[n] }' "$cache")
IFS=$us read -r idx same dur ms src new_url alert title <<< "$row"

if [ "$same" != 1 ]; then
  left=$passes
  [ "$ms" -eq 0 ] && left=1
  echo "$new_url" > "$cur"
fi
if [ "$same" != 1 ] || [ -n "$redraw" ]; then
  source "$HOME/.config/sketchybar/colors.sh"
  color=$LABEL_COLOR
  [ "$alert" = 1 ] && color=$RED
  sketchybar --set "$NAME" drawing=on label="$src: $title" label.scroll_duration="$dur" label.color=$color icon.color=$color
fi

# this run is followed by a pass (or, for an item that fits, by its time on show)
if [ -z "$redraw" ]; then
  left=$(( left - 1 ))
  if [ "$ms" -eq 0 ]; then free_at=$(( now + hold )); else free_at=$(( next_pass + ms )); fi
fi
echo "$new_url$us$idx$us$left$us$free_at" > "$state"
