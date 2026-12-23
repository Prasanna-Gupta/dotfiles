#!/usr/bin/env bash
# Give the installed logout screen (modules/evergreen/screens.sh) the wallpaper's accent.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
dir="${XDG_DATA_HOME:-$HOME/.local/share}/prasanna/logout-shell/contents/logout"
[[ -f "$dir/Accent.qml" ]] || exit 0
accent="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("accent",""))' "$STATE_DIR/colors.json" 2>/dev/null || true)"
[[ "$accent" =~ ^#[0-9a-fA-F]{6}$ ]] || exit 0
sed -E "s/#[0-9a-fA-F]{6}/$accent/" "$dir/Accent.qml" >"$dir/Accent.qml.new"
mv -f "$dir/Accent.qml.new" "$dir/Accent.qml"
echo "Logout highlight: $accent"
