#!/bin/bash
# click on the news item: open the shown item and mark it read
# right click: just mark it read; middle click: newsboat in a terminal

export PATH="/opt/homebrew/bin:$PATH"
db=${NEWS_DB:-$HOME/.local/share/newsboat/cache.db}
url=$(cat "${TMPDIR:-/tmp}/sketchybar-news-url" 2>/dev/null) || exit 0

if [ "$BUTTON" = other ]; then
  open -na Ghostty --args -e newsboat
  exit 0
fi

if [ "$BUTTON" != right ]; then
  if [ -x "$HOME/.config/newsboat/open.sh" ]; then
    "$HOME/.config/newsboat/open.sh" "$url" > /dev/null 2>&1 &
  else
    open "$url"
  fi
fi

# written even while the TUI is open: .timeout waits out its write lock instead of failing
sqlite3 -cmd ".timeout 2000" "$db" "update rss_item set unread=0 where url='${url//\'/\'\'}'"
# show the next item right away instead of waiting for the tick
sketchybar --trigger news_change
