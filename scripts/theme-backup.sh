#!/usr/bin/env bash
# Save / restore everything the look modules change.
#   theme-backup.sh save            → ~/.local/state/prasanna/theme-backups/<date>
#   theme-backup.sh restore [dir]   newest backup unless you name one
#   theme-backup.sh list
set -euo pipefail
ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna/theme-backups"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
FILES=(kdeglobals kwinrc plasmarc kcminputrc kglobalshortcutsrc
       plasma-org.kde.plasma.desktop-appletsrc plasmashellrc
       gtk-3.0/settings.ini gtk-4.0/settings.ini
       gtk-4.0/gtk.css gtk-4.0/gtk-dark.css kscreenlockerrc
       klassy/klassyrc klassy/windecopresetsrc darklyrc
       kde-material-you-colors/config.conf kitty/theme.conf kitty/glass.conf konsolerc ksplashrc
       # "data:" = under ~/.local/share, kept in the backup's data/ folder
       data:flatpak/overrides/global data:applications/org.kde.dolphin.desktop
       data:dbus-1/services/org.kde.LogoutPrompt.service
       data:konsole/MaterialYou.colorscheme data:konsole/MaterialYouAlt.colorscheme
       "data:konsole/Profile 1.profile")
GS=(gtk-theme icon-theme cursor-theme)

live() { case "$1" in data:*) echo "$DATA/${1#data:}" ;; *) echo "${CFG:?}/$1" ;; esac; }
kept() { case "$1" in data:*) echo "$dir/data/${1#data:}" ;; *) echo "$dir/$1" ;; esac; }

case "${1:-}" in
save)
    dir="$ROOT/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$dir"
    : >"$dir/.missing"
    for f in "${FILES[@]}"; do
        if [[ -f "$(live "$f")" ]]; then
            mkdir -p "$(dirname "$(kept "$f")")"
            cp -L "$(live "$f")" "$(kept "$f")"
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
        if [[ -f "$(kept "$f")" ]]; then
            mkdir -p "$(dirname "$(live "$f")")"
            cp "$(kept "$f")" "$(live "$f")"
        fi
    done
    # files that did not exist before the change
    while IFS= read -r f; do rm -f "$(live "$f")"; done <"$dir/.missing"
    if [[ -f "$dir/.gsettings" ]]; then
        while read -r k v; do gsettings set org.gnome.desktop.interface "$k" "$v" || true; done <"$dir/.gsettings"
    fi
    command -v qdbus6 >/dev/null && qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    command -v kstart >/dev/null && (kstart plasmashell >/dev/null 2>&1 &)
    echo "Restored ${dir/#$HOME/\~}. Log out and back in to finish." ;;
list) ls -1 "$ROOT" 2>/dev/null || echo "No backups yet" ;;
*) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
