#!/usr/bin/env bash
# Night forest look (./install.sh evergreen). Opt-in, never part of `all`.
#   top bar + left dock · launcher with wallpaper header · bundled wallpaper ·
#   the matching Breeze/Papirus stack from look.sh · custom logout screen
# Saves your current theme first. Undo with: ./scripts/theme-backup.sh restore
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
have kwriteconfig6 || { err "kwriteconfig6 not found — is this Plasma 6?"; exit 1; }
E="$DOTFILES/modules/evergreen"

step "Night forest"
run bash "$DOTFILES/scripts/theme-backup.sh" save
pkg_install "$DOTFILES/packages/evergreen.txt"

# Theming engine: re-run so matugen's config includes the launcher colours
bash "$DOTFILES/modules/theming/setup.sh"
bash "$DOTFILES/modules/kde/look.sh"

# Logout screen: install.sh kde only links the package, this selects it.
# Set the key alone: plasma-apply-lookandfeel would also reset colours and splash.
symlink "$DOTFILES/modules/kde/look-and-feel/com.prasanna.desktop" \
    "$HOME/.local/share/plasma/look-and-feel/com.prasanna.desktop"
kwrite kdeglobals KDE LookAndFeelPackage com.prasanna.desktop
# "Dark" in KDE's light/dark switch means this look, not Breeze Dark
kwrite kdeglobals KDE DefaultDarkLookAndFeel com.prasanna.desktop

# Launcher: command, app entry (the panel button uses it), Windows key and Meta+Space
symlink "$E/launcher.sh" "$HOME/.local/bin/prasanna-launcher"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
if [[ "$DRY_RUN" != true ]]; then
    mkdir -p "$APPS"
    # Plasma's PATH may not include ~/.local/bin, so write the full path
    sed "s|__HOME__|$HOME|g" "$E/prasanna-launcher.desktop.tmpl" >"$APPS/prasanna-launcher.desktop"
fi
kwrite kglobalshortcutsrc "services/prasanna-launcher.desktop" _launch $'Meta\tMeta+Space'
kwrite kglobalshortcutsrc plasmashell "activate application launcher" $'Alt+F1,Meta\tAlt+F1,Activate Application Launcher'
have kbuildsycoca6 && run kbuildsycoca6 >/dev/null 2>&1 || true
# The running session would write its old shortcuts back, so change them there as well
run /usr/bin/python3 "$E/keys.py" || warn "Windows key: run modules/evergreen/keys.py inside Plasma"

# Wallpaper. Its first Material You colour is the teal sky; ncolor=1 picks the forest green
# (theming hook 00 goes back to the main colour for any other wallpaper).
KMY="$HOME/.config/kde-material-you-colors/config.conf"
# Spec 2021 is the one matugen uses, so KDE, kitty and the launcher share surfaces.
# glass.sh sets the Konsole opacity to match kitty.
if [[ -f "$KMY" ]]; then
    for kv in "ncolor = 1" "spec_version = 2021" "konsole_opacity = 100" "konsole_opacity_dark = 100"; do
        key="${kv%% *}"
        if grep -q "^$key *=" "$KMY"; then
            run sed -i "s/^$key *=.*/$kv/" "$KMY"
        else
            run sed -i "/^\[CUSTOM\]/a $kv" "$KMY"
        fi
    done
else
    warn "No kde-material-you-colors config — run ./install.sh kde, then this again"
fi
if have plasma-apply-wallpaperimage; then
    run plasma-apply-wallpaperimage "$DOTFILES/wallpapers/night-forest.png"
else
    warn "Set the wallpaper yourself: wallpapers/night-forest.png"
fi

# One accent for KDE and the launcher: theming hook 08 sets it
kwrite kdeglobals General accentColorFromWallpaper false

# Lock and logout screens
bash "$E/screens.sh"

# Files icon in the dock: use the folder icon, which follows the folder colour
if [[ "$DRY_RUN" != true && -f /usr/share/applications/org.kde.dolphin.desktop ]]; then
    sed 's/^Icon=.*/Icon=folder/' /usr/share/applications/org.kde.dolphin.desktop >"$APPS/org.kde.dolphin.desktop"
    have kbuildsycoca6 && { kbuildsycoca6 >/dev/null 2>&1 || true; }
fi

# kitty is the terminal: Ctrl+Alt+T opens it instead of Konsole (after next login)
if have kitty; then
    kwrite kglobalshortcutsrc "services/org.kde.konsole.desktop" _launch none
    kwrite kglobalshortcutsrc "services/kitty.desktop" _launch "Ctrl+Alt+T"
fi

# Window buttons, application style and icons (after look.sh, which sets its own)
bash "$E/buttons.sh"
bash "$E/appstyle.sh" || true
bash "$E/icons.sh"

# Colours for the new wallpaper and icons
bash "$DOTFILES/modules/theming/daemon.sh"

# Bar + dock
# Dots first: a widget swapped into a brand-new bar ends up before the launcher button
bash "$E/pager.sh"
bash "$DOTFILES/modules/kde/panel.sh" "$E/panels.js"

# Dark frosted glass, last: it changes the bar, dock, app style and title bars set above
bash "$E/glass.sh"

log "Night forest applied. Log out and back in once for Meta+Space and window borders."
info "Undo everything: ./scripts/theme-backup.sh restore"
