#!/usr/bin/env bash
# AUTHOR AND IMPLEMENTER : CLAUDE
# Waybar pomotui module: adds the "ending" class for the last 5 minutes of a running timer.
# Overtime ("break +13:05") comes from pomotui itself and passes through unchanged.
set -euo pipefail

~/.local/bin/pomotui waybar | jq -c '
  (.text | capture("^running (?<m>[0-9]+):(?<s>[0-9]+)$") // null) as $t
  | if $t and ($t.m | tonumber) * 60 + ($t.s | tonumber) <= 300 then .class += ["ending"] else . end'
