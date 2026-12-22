#!/usr/bin/env bash
# App launcher: rofi with the current wallpaper as its header.
# Colours and header image are refreshed by the theme hooks (02 + 03).
set -euo pipefail
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna"
HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"

pkill -x rofi && exit 0          # second press closes it

args=(-show drun -theme "$HERE/rofi/launcher.rasi")
[[ -f "$STATE/launcher-colors.rasi" ]] && args+=(-theme-str "@import \"$STATE/launcher-colors.rasi\"")
[[ -f "$STATE/launcher-header.png" ]] && \
    args+=(-theme-str "inputbar { background-image: url(\"$STATE/launcher-header.png\", width); }")
exec rofi "${args[@]}" "$@"
