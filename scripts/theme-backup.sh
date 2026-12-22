#!/usr/bin/env bash
# Save / restore everything the look modules change.
#   theme-backup.sh save            → ~/.local/state/prasanna/theme-backups/<date>
#   theme-backup.sh restore [dir]   newest backup unless you name one
#   theme-backup.sh list
set -euo pipefail
ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna/theme-backups"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
FILES=(kdeglobals kwinrc plasmarc kcminputrc kglobalshortcutsrc
       plasma-org.kde.plasma.desktop-appletsrc plasmashellrc
       gtk-3.0/settings.ini gtk-4.0/settings.ini
       kde-material-you-colors/config.conf)
GS=(gtk-theme icon-theme cursor-theme)

case "${1:-}" in
save)
    dir="$ROOT/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$dir"
    : >"$dir/.missing"
    for f in "${FILES[@]}"; do
        if [[ -f "$CFG/$f" ]]; then
            mkdir -p "$dir/$(dirname "$f")"
            cp -L "$CFG/$f" "$dir/$f"
        else
            echo "$f" >>"$dir/.missing"
        fi
    done
    if command -v gsettings >/dev/null; then
        for k in "${GS[@]}"; do
            v="$(gsettings get org.gnome.desktop.interface "$k" 2>/dev/null)" && echo "$k $v" >>"$dir/.gsettings"
        done
    fi
    echo "Theme saved → ${dir/#$HOME/\~}" ;;
restore)
    dir="${2:-$(find "$ROOT" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -1)}"
    [[ -n "$dir" && -f "$dir/.missing" ]] || { echo "No theme backup found in $ROOT"; exit 1; }
    # plasmashell writes its layout on exit, so stop it before copying
    command -v kquitapp6 >/dev/null && kquitapp6 plasmashell 2>/dev/null && sleep 2
    for f in "${FILES[@]}"; do
        if [[ -f "$dir/$f" ]]; then
            mkdir -p "$CFG/$(dirname "$f")"
            cp "$dir/$f" "$CFG/$f"
        fi
    done
    # files that did not exist before the change
    while IFS= read -r f; do rm -f "${CFG:?}/$f"; done <"$dir/.missing"
    if [[ -f "$dir/.gsettings" ]]; then
        while read -r k v; do gsettings set org.gnome.desktop.interface "$k" "$v" || true; done <"$dir/.gsettings"
    fi
    command -v qdbus6 >/dev/null && qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    command -v kstart >/dev/null && (kstart plasmashell >/dev/null 2>&1 &)
    echo "Restored ${dir/#$HOME/\~}. Log out and back in to finish." ;;
list) ls -1 "$ROOT" 2>/dev/null || echo "No backups yet" ;;
*) sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
