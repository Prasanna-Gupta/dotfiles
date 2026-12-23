#!/usr/bin/env bash
# Give the installed logout screen (modules/evergreen/screens.sh) and its restart
# buttons (modules/boot) the wallpaper's colours.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
dir="${XDG_DATA_HOME:-$HOME/.local/share}/prasanna/logout-shell/contents/logout"
[[ -f "$dir/Accent.qml" && -f "$STATE_DIR/colors.json" ]] || exit 0
read -r lit onlit base text muted < <(python3 -c '
import json, sys
c = json.load(open(sys.argv[1]))
print(c["accent"], c.get("on_accent", "#ffffff"), c["surface"], c["on_surface"], c["on_surface_variant"])' "$STATE_DIR/colors.json")
hex='#[0-9a-fA-F]{6}'
for c in "$lit" "$onlit" "$base" "$text" "$muted"; do [[ "$c" =~ ^$hex$ ]] || { echo "Bad colour: '$c'"; exit 1; }; done
sed -E "s/(lit: \")$hex/\1$lit/; s/(onLit: \")$hex/\1$onlit/; s/(base: \")$hex/\1$base/; s/(text: \")$hex/\1$text/; s/(muted: \")$hex/\1$muted/" \
    "$dir/Accent.qml" >"$dir/Accent.qml.new"
mv -f "$dir/Accent.qml.new" "$dir/Accent.qml"
cp -f "$dir/Accent.qml" "$STATE_DIR/Accent.qml"
for i in "$dir"/icons/*.svg; do sed -i -E "s/stroke=\"$hex\"/stroke=\"$text\"/" "$i"; done
echo "Logout screen: $lit"
