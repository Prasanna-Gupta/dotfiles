#!/usr/bin/env bash
# 09 — boot menu and boot splash: make their pictures and leave them for the system
#      service from modules/boot/auto, which builds them in once the wallpaper has settled.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
: "${PRASANNA_THEMING:=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)}"
out=/var/lib/prasanna/boot-pictures
if [[ ! -w "$out" ]]; then
    [[ ! -d /usr/share/plymouth/themes/evergreen ]] || echo "Boot screens are not automatic yet, run once: ~/dotfiles/install.sh boot-wallpaper"
    exit 0
fi
wp="$STATE_DIR/wallpaper"
[[ -f "$wp" ]] || { echo "No wallpaper yet — skipped"; exit 0; }
accent="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["accent"])' "$STATE_DIR/colors.json")"
make="$PRASANNA_THEMING/../boot/art/from_wallpaper.py"

id="$({ cat "$wp" "$make" "$PRASANNA_THEMING/lib/lock_image.py"; echo "$accent"; } | sha256sum | cut -d' ' -f1)"
[[ "$id" != "$(cat "$out/ready" 2>/dev/null || true)" ]] || { echo "Boot pictures unchanged"; exit 0; }
art="$(mktemp -d)"; trap 'rm -rf "$art"' EXIT
mkdir "$art/grub" "$art/plymouth"
python3 "$make" "$wp" "$accent" "$art/grub" "$art/plymouth"
# Each file is swapped in whole, and "ready" last: the service starts on that one
for f in "$art"/grub/*.png; do cp "$f" "$out/.new"; mv "$out/.new" "$out/$(basename "$f")"; done
echo "$id" >"$out/.new"; mv "$out/.new" "$out/ready"
echo "Boot pictures ready, built in after about a minute"
