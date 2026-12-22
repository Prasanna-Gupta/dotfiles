#!/usr/bin/env bash
# OPTIONAL (./install.sh look): the "everything follows the wallpaper" stack.
# Not part of `all`. Changes application style, Plasma style, window
# decoration, icons, cursor and GTK theme. Your splash screen is never touched.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
have kwriteconfig6 || { err "kwriteconfig6 not found — is this Plasma 6?"; exit 1; }
step "Look (optional matching stack)"

# Keep Darkly if Night forest set it and it is still installed
if [[ "$(kreadconfig6 --file kdeglobals --group KDE --key widgetStyle 2>/dev/null || true)" != Darkly ]] \
    || ! compgen -G '/usr/lib/qt6/plugins/styles/*arkly*.so' >/dev/null; then
    kwrite kdeglobals KDE widgetStyle Breeze
fi
kwrite kdeglobals Icons Theme Papirus-Dark
have plasma-apply-desktoptheme && run plasma-apply-desktoptheme default || true
have plasma-apply-cursortheme && run plasma-apply-cursortheme Bibata-Modern-Ice || true

# GTK apps: Breeze GTK reads KDE colours through kde-gtk-config
kwrite gtk-3.0/settings.ini Settings gtk-theme-name Breeze
kwrite gtk-4.0/settings.ini Settings gtk-theme-name Breeze
have gsettings && run gsettings set org.gnome.desktop.interface gtk-theme Breeze || true
have gsettings && run gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark || true

# GTK 4 / libadwaita ignore the theme name; an old theme's gtk.css would win.
# Anything replaced here is in the theme backup (scripts/theme-backup.sh).
GTK4="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0"
if [[ "$DRY_RUN" != true ]]; then
    mkdir -p "$GTK4"
    if ! grep -qs 'prasanna-os:generated' "$GTK4/gtk.css"; then
        for f in gtk.css gtk-dark.css; do
            [[ -e "$GTK4/$f" || -L "$GTK4/$f" ]] && mv "$GTK4/$f" "$GTK4/$f.bak.$(date +%Y%m%d-%H%M%S)"
        done
    fi
    cp "$DOTFILES/modules/kde/gtk4.css" "$GTK4/gtk.css"
fi

# ── Window decorations: borderless, three buttons on the right ───────────────
deco_lib=org.kde.breeze; deco_theme=Breeze
if [[ -e /usr/lib/qt6/plugins/org.kde.kdecoration3/org.kde.klassy.so ]]; then
    deco_lib=org.kde.klassy; deco_theme=Klassy
fi
kwrite kwinrc org.kde.kdecoration2 library "$deco_lib"
kwrite kwinrc org.kde.kdecoration2 theme "$deco_theme"
kwrite kwinrc org.kde.kdecoration2 BorderSize None
kwrite kwinrc org.kde.kdecoration2 BorderSizeAuto false
kwrite kwinrc org.kde.kdecoration2 ButtonsOnLeft ""
kwrite kwinrc org.kde.kdecoration2 ButtonsOnRight IAX
log "Window decoration: $deco_theme"

# ── Flatpak apps: same GTK theme, icons, cursor and fonts as native apps ─────
if have flatpak; then
    run flatpak override --user \
        --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro \
        --filesystem=xdg-config/fontconfig:ro \
        --filesystem=/usr/share/icons:ro --filesystem=xdg-data/icons:ro \
        --env=XCURSOR_THEME=Bibata-Modern-Ice --env=XCURSOR_SIZE=24 \
        --unset-env=GTK_THEME --env=ICON_THEME=Papirus-Dark \
        --env=XCURSOR_PATH=/run/host/user-share/icons:/run/host/share/icons:/usr/share/icons
    log "Flatpak apps share your theme, icons, cursor and fonts"
fi

have qdbus6 && run qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
log "Matching look applied"
