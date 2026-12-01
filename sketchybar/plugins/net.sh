#!/bin/bash
# name of the connected network + current download / upload rate
# measured on the physical interface, so traffic through the vpn counts as well

state=${TMPDIR:-/tmp}/sketchybar-net

# first interface that is not a vpn tunnel, in the order macos prefers them
dev=$(scutil --nwi | awk '/^Network interfaces:/ { for (i = 3; i <= NF; i++) if ($i !~ /^utun/) { print $i; exit } }')
if [ -z "$dev" ]; then
  rm -f "$state"
  sketchybar --set net label=offline --set net.down drawing=off --set net.up drawing=off
  exit 0
fi

read -r odev ots orx otx onamets oname < "$state" 2>/dev/null
now=$(perl -MTime::HiRes=time -e 'printf "%.3f", time')
read -r rx tx < <(netstat -ibn -I "$dev" | awk '/<Link#/ { print $(NF-4), $(NF-1); exit }')

# the name is looked up again when the interface changes, on wifi / wake events, and once a minute
name=$oname namets=$onamets
if [ "$dev" != "$odev" ] || [ -z "$name" ] || [ "$SENDER" != routine ] || (( ${now%.*} - ${namets:-0} > 60 )); then
  wifi=$(networksetup -listallhardwareports | awk '/Wi-Fi/ { getline; print $2 }')
  if [ "$dev" = "$wifi" ]; then
    # macos hides the current ssid from scripts: the top of the preferred list is the last joined network
    name=$(networksetup -listpreferredwirelessnetworks "$dev" | sed -n '2s/^[[:space:]]*//p')
    : "${name:=wifi}"
  else
    name=$(ipconfig getoption "$dev" domain_name 2>/dev/null)
    : "${name:=ethernet}"
  fi
  namets=${now%.*}
fi
echo "$dev $now $rx $tx $namets $name" > "$state"

# bytes per second since the last run, as 0K / 340K / 1.2M / 120M
rate() {
  awk -v a="$1" -v b="$2" -v dt="$3" 'BEGIN {
    r = (dt > 0 && b >= a) ? (b - a) / dt : 0
    if (r >= 99.95e6) printf "%dM", r / 1e6
    else if (r >= 999.5e3) printf "%.1fM", r / 1e6
    else printf "%dK", r / 1e3
  }'
}
dt=0
[ "$dev" = "$odev" ] && dt=$(awk -v a="$ots" -v b="$now" 'BEGIN { print b - a }')

sketchybar --set net label="$name" \
           --set net.down drawing=on label="$(rate "$orx" "$rx" "$dt")" \
           --set net.up drawing=on label="$(rate "$otx" "$tx" "$dt")"
