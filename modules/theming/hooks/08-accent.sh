#!/usr/bin/env bash
# 08 — one green (or whatever the wallpaper gives) for KDE and the launcher.
#      KDE's own wallpaper accent uses a different algorithm, so when it is off
#      (modules/evergreen turns it off) KDE gets the accent matugen made.
#      The launcher then copies the selection colour KDE really uses.
set -euo pipefail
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
fi

bg="$(hex "$(get Colors:Selection BackgroundNormal)")"
fg="$(hex "$(get Colors:Selection ForegroundNormal)")"
rasi="$STATE_DIR/launcher-colors.rasi"
if [[ -f "$rasi" && "$bg" =~ ^#[0-9a-fA-F]{6}$ && "$fg" =~ ^#[0-9a-fA-F]{6}$ ]]; then
    sed -i -E "s/^( *accent:).*/\1 $bg;/; s/^( *on-accent:).*/\1 $fg;/" "$rasi"
    echo "Launcher highlight: $bg"
fi

# Active desktop dot in the top bar (modules/evergreen/pager.sh)
p="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["primary"])' "$STATE_DIR/colors.json" 2>/dev/null || true)"
if [[ "$p" =~ ^#[0-9a-fA-F]{6}$ ]] && grep -qs 'plugin=org.dhruv8sh.kara' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"; then
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
        panels().forEach(function (bar) {
            bar.widgets('org.dhruv8sh.kara').forEach(function (w) {
                w.currentConfigGroup = ['appearance'];
                w.writeConfig('altColor', '$p');
                w.reloadConfig();
            });
        });" >/dev/null && echo "Desktop dots: $p"
fi
