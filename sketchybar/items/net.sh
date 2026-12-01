#!/bin/bash
# cisco vpn state, network name, download and upload rate (right side is added right to left)

net=(
  script="$PLUGIN_DIR/net.sh"
  icon.drawing=off
  label.max_chars=16
  update_freq=2
)

# colored by the vpn state
vpn=(
  script="$PLUGIN_DIR/vpn.sh"
  click_script="open -a 'Cisco Secure Client'"
  icon="󰖂"
  icon.color=$GREY
  label.drawing=off
  padding_right=0
  update_freq=15
)

# fixed width, so the pill does not jitter as the numbers change
rate=(
  label.width=40
  label.align=right
  icon.padding_right=0
  padding_left=0
)

sketchybar --add item net.up right                   \
           --set net.up "${rate[@]}" icon="↑"        \
           --add item net.down right                 \
           --set net.down "${rate[@]}" icon="↓"      \
           --add item net right                      \
           --set net "${net[@]}"                     \
           --subscribe net wifi_change system_woke   \
           --add item net.vpn right                  \
           --set net.vpn "${vpn[@]}"                 \
           --subscribe net.vpn wifi_change system_woke \
           --add bracket right6 net.vpn net net.down net.up \
           --set right6 "${pill[@]}"
