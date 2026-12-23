#!/usr/bin/env bash
# 02 — copy the active wallpaper to a stable path (+ SDDM backgrounds if set up)
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
: "${PRASANNA_THEMING:=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)}"

SDDM_BG_DIR="/usr/share/sddm/themes/silent/backgrounds"

wp="$(/usr/bin/python3 "$PRASANNA_THEMING/lib/current_wallpaper.py")"
[[ -n "$wp" ]] || { echo "No wallpaper picked yet (Plasma default) — skipped"; exit 0; }

# KDE's own wallpapers are JPEG XL, which Pillow and the login screen cannot read
if [[ "${wp,,}" == *.jxl ]]; then
    command -v djxl >/dev/null || { echo "Cannot read $wp (install libjxl)"; exit 1; }
    djxl "$wp" "$STATE_DIR/wallpaper-converted.png" 2>/dev/null
    wp="$STATE_DIR/wallpaper-converted.png"
fi

cp -f "$wp" "$STATE_DIR/wallpaper"
echo "Wallpaper: $wp"

# Header image for the launcher (modules/evergreen)
python3 "$PRASANNA_THEMING/lib/launcher_header.py" "$wp" "$STATE_DIR/launcher-header.png" \
    || echo "Launcher header not updated (is python-pillow installed?)"

# Darkened copy for the lock and logout screens (modules/evergreen/screens.sh)
python3 "$PRASANNA_THEMING/lib/lock_image.py" "$wp" "$STATE_DIR/lockscreen.jpg" \
    || echo "Lock screen picture not updated (is python-pillow installed?)"

if [[ -d "$SDDM_BG_DIR" && -w "$SDDM_BG_DIR" ]]; then
    cp -f "$wp" "$SDDM_BG_DIR/current.jpg"
    echo "SDDM background updated"
fi

# The login screen shows the same darkened copy (modules/login)
login=/var/lib/prasanna/login
if [[ -w "$login" && -f "$STATE_DIR/lockscreen.jpg" ]]; then
    cp -f "$STATE_DIR/lockscreen.jpg" "$login/background.jpg.new"
    mv -f "$login/background.jpg.new" "$login/background.jpg"
    echo "Login screen background updated"
fi

# The boot screens need root and a new boot image, so only say so, once per wallpaper
boot="$STATE_DIR/boot-wallpaper"
if [[ -d /usr/share/plymouth/themes/evergreen ]]; then
    now="$(sha256sum <"$wp")"
    # No note yet means the boot look was installed with Night forest
    shown="$(cat "$boot" 2>/dev/null || sha256sum <"$PRASANNA_THEMING/../../wallpapers/night-forest.png")"
    if [[ "$now" != "$shown" && "$now" != "$(cat "$boot-told" 2>/dev/null || true)" ]]; then
        echo "$now" >"$boot-told"
        notify-send -a "Prasanna OS" "Boot screens still show your old wallpaper" \
            "To update them, run: ~/dotfiles/install.sh boot-wallpaper" 2>/dev/null || true
    fi
fi
