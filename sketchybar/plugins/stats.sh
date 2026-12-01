#!/bin/bash
# system stats for the memory, swap, cpu and disk items ($NAME says which one is asking)

source "$HOME/.config/sketchybar/colors.sh"
color=$LABEL_COLOR

case $NAME in
  memory)
    # used = active + wired + compressed pages, the same thing activity monitor calls "memory used"
    label=$(vm_stat | awk -v total="$(sysctl -n hw.memsize)" '
      /page size of/ { size = $8 }
      /Pages active/ { used += $3 }
      /Pages wired down/ { used += $4 }
      /Pages occupied by compressor/ { used += $5 }
      END { printf "%.1f/%dG", used * size / 2^30, total / 2^30 }') ;;
  swap)
    # vm.swapusage: total = 2048.00M  used = 1136.25M  free = 911.75M
    label=$(sysctl -n vm.swapusage | awk '{ printf "%.1fG", $6 / 1024 }') ;;
  cpu)
    # ps reports per-core percentages: summed and divided by the core count
    label=$(ps -A -o %cpu | awk -v n="$(sysctl -n hw.ncpu)" '{ s += $1 } END { printf "%d%%", s / n }') ;;
  disk)
    # free GiB and used % of the data volume; warning at 85%, critical at 95% like the linux bar
    read -r free used < <(df -g /System/Volumes/Data | awk 'END { print $4, $5 + 0 }')
    label="${free}G"
    (( used >= 85 )) && color=$ORANGE
    (( used >= 95 )) && color=$RED ;;
esac

sketchybar --set "$NAME" label="$label" label.color=$color icon.color=$color
