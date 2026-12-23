#!/usr/bin/env bash
# 08 — one green (or whatever the wallpaper gives) for KDE and the launcher.
#      KDE's own wallpaper accent uses a different algorithm, so when it is off
#      (modules/evergreen turns it off) KDE gets the accent matugen made.
#      The launcher then copies the selection colour KDE really uses.
set -euo pipefail
gtk_failed=false
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
command -v kreadconfig6 >/dev/null || { echo "Not KDE — skipped"; exit 0; }
get() { kreadconfig6 --file kdeglobals --group "$1" --key "$2" 2>/dev/null || true; }
hex() {
    if [[ "$1" =~ ^([0-9]+),([0-9]+),([0-9]+) ]]; then
        printf '#%02x%02x%02x\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
    else
        echo "$1"
    fi
}

accent="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("accent",""))' "$STATE_DIR/colors.json" 2>/dev/null || true)"
if [[ "$(get General accentColorFromWallpaper)" == false && "$accent" =~ ^#[0-9a-fA-F]{6}$ ]] \
    && command -v plasma-apply-colorscheme >/dev/null; then
    # Saved as well, or the next colour-scheme reload would bring the old accent back
    kwriteconfig6 --file kdeglobals --group General --key AccentColor \
        "$((16#${accent:1:2})),$((16#${accent:3:2})),$((16#${accent:5:2}))"
    plasma-apply-colorscheme --accent-color "$accent" >/dev/null
    echo "KDE accent: $accent"
    # KDE writes the GTK apps' colours when it is told that AccentColor changed. The save
    # above is silent, so tell it, or those apps keep the previous wallpaper's accent.
    # The signal carries the group and the key name, as bytes.
    key=AccentColor
    mapfile -t bytes < <(printf %s "$key" | od -An -v -tu1 -w1 | tr -d ' ')
    busctl --user emit /kdeglobals org.kde.kconfig.notify ConfigChanged 'a{saay}' \
        1 General 1 "${#bytes[@]}" "${bytes[@]}" || echo "Could not tell KDE about the new accent"
    gtk="$HOME/.config/gtk-3.0/colors.css"
    if [[ -f "$gtk" ]]; then
        for _ in {1..10}; do grep -qi "$accent" "$gtk" && break; sleep 0.5; done
        grep -qi "$accent" "$gtk" || { echo "GTK apps still have the old accent ($gtk)"; gtk_failed=true; }
    fi
fi

bg="$(hex "$(get Colors:Selection BackgroundNormal)")"
fg="$(hex "$(get Colors:Selection ForegroundNormal)")"
rasi="$STATE_DIR/launcher-colors.rasi"
if [[ -f "$rasi" && "$bg" =~ ^#[0-9a-fA-F]{6}$ && "$fg" =~ ^#[0-9a-fA-F]{6}$ ]]; then
    sed -i -E "s/^( *accent:).*/\1 $bg;/; s/^( *on-accent:).*/\1 $fg;/" "$rasi"
    echo "Launcher highlight: $bg"
fi

bash "$(dirname "$(readlink -f "$0")")/../lib/logout_accent.sh"
if $gtk_failed; then exit 1; fi
