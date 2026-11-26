#!/bin/bash
# show a toast through hammerspoon: toast.sh /path/to/toast.json (see hammerspoon/toast.lua)
# never blocks the caller: a stuck hammerspoon would otherwise pile up one hung script per key press

export PATH="/opt/homebrew/bin:$PATH"

hs -q -c "toast.file('$1')" > /dev/null 2>&1 &
pid=$!
( sleep 3; kill $pid 2>/dev/null ) > /dev/null 2>&1 &
