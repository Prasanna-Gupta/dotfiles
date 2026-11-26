#!/usr/bin/env bash
# 07 — CLI apps follow the wallpaper too: btop, yazi, lazygit, fzf, fastfetch.
#      Reads colors.json (rendered by 03) and writes each app's theme file.
#      Files you wrote yourself (no prasanna-os:generated marker) are left alone.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
: "${PRASANNA_THEMING:=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)}"
[[ -f "$STATE_DIR/colors.json" ]] || { echo "colors.json missing — hook 03 must run first"; exit 1; }
python3 -I "$PRASANNA_THEMING/lib/apps_theme.py" "$STATE_DIR/colors.json" "$STATE_DIR"
