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

# Launcher: command, app entry (the panel button uses it), Meta+Space
symlink "$E/launcher.sh" "$HOME/.local/bin/prasanna-launcher"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
if [[ "$DRY_RUN" != true ]]; then
    mkdir -p "$APPS"
    # Plasma's PATH may not include ~/.local/bin, so write the full path
    sed "s|__HOME__|$HOME|g" "$E/prasanna-launcher.desktop.tmpl" >"$APPS/prasanna-launcher.desktop"
fi
kwrite kglobalshortcutsrc "services/prasanna-launcher.desktop" _launch "Meta+Space"
have kbuildsycoca6 && run kbuildsycoca6 >/dev/null 2>&1 || true

# Wallpaper. Its first Material You colour is the teal sky; ncolor=1 picks the forest green.
KMY="$HOME/.config/kde-material-you-colors/config.conf"
if [[ -f "$KMY" ]]; then
    if grep -q '^ncolor' "$KMY"; then
        run sed -i 's/^ncolor *=.*/ncolor = 1/' "$KMY"
    else
        run sed -i '/^\[CUSTOM\]/a ncolor = 1' "$KMY"
    fi
else
    warn "No kde-material-you-colors config — run ./install.sh kde, then this again"
fi
if have plasma-apply-wallpaperimage; then
    run plasma-apply-wallpaperimage "$DOTFILES/wallpapers/night-forest.png"
else
    warn "Set the wallpaper yourself: wallpapers/night-forest.png"
fi

# Bar + dock
bash "$DOTFILES/modules/kde/panel.sh" "$E/panels.js"

log "Night forest applied. Log out and back in once for Meta+Space and window borders."
info "Undo everything: ./scripts/theme-backup.sh restore"
