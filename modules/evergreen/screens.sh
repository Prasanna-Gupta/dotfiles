#!/usr/bin/env bash
# Night forest lock and logout screens. No sudo, nothing in the boot chain.
#   screens.sh        install
#   screens.sh undo   back to Plasma's own logout screen and the plain wallpaper
#
# Lock screen: Plasma's own layout with the wallpaper darkened (lib/lock_image.py),
# so a mistake here can never keep you from unlocking.
# Logout screen: Plasma 6.8 loads it from the shell package, not the look-and-feel
# one. We start that one program with PLASMA_DEFAULT_SHELL pointing at our own
# package; ~/.local/share/plasma/shells stays untouched, plasmashell never sees it,
# and Plasma falls back to its own screen if ours does not load.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
PKG="$DATA/prasanna/logout-shell"
SERVICE=org.kde.LogoutPrompt.service
MINE="$DATA/dbus-1/services/$SERVICE"
LOCK_GROUP="Greeter/Wallpaper/org.kde.image/General"

reload_bus() { run busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true; }

if [[ "${1:-}" == undo ]]; then
    step "Lock and logout screens: undo"
    run rm -f "$MINE"
    reload_bus
    for key in Image PreviewImage; do
        kwrite kscreenlockerrc "$LOCK_GROUP" "$key" "file://$DOTFILES/wallpapers/night-forest.png"
    done
    log "Plasma's own logout screen and the plain wallpaper are back"
    exit 0
fi

step "Lock and logout screens"

# ── Lock screen picture (theming hook 02 refreshes it on wallpaper change) ───
wp="$STATE/wallpaper"; [[ -f "$wp" ]] || wp="$DOTFILES/wallpapers/night-forest.png"
run mkdir -p "$STATE"
if run python3 "$DOTFILES/modules/theming/lib/lock_image.py" "$wp" "$STATE/lockscreen.jpg"; then
    for key in Image PreviewImage; do
        kwrite kscreenlockerrc "$LOCK_GROUP" "$key" "file://$STATE/lockscreen.jpg"
    done
    log "Lock screen follows your wallpaper"
else
    warn "Could not make the lock screen picture (is python-pillow installed?), left as it was"
fi

# ── Logout screen ────────────────────────────────────────────────────────────
greeter="$(sed -n 's/^Exec=//p' "/usr/share/dbus-1/services/$SERVICE" 2>/dev/null || true)"
if [[ -z "$greeter" ]]; then
    warn "This Plasma has no $SERVICE, so the logout screen stays as it is"
    exit 0
fi
if [[ -n "$(kreadconfig6 --file plasmashellrc --group Shell --key ShellPackage 2>/dev/null || true)" ]]; then
    warn "plasmashellrc sets ShellPackage, which wins over ours, so the logout screen stays as it is"
    exit 0
fi
# A copy, not a link: switching git branches must not take the logout screen away
if [[ "$DRY_RUN" != true ]]; then
    rm -rf "$PKG.new"
    mkdir -p "$(dirname "$PKG")" "$(dirname "$MINE")"
    cp -R "$DOTFILES/modules/evergreen/logout-shell" "$PKG.new"
    rm -rf "$PKG"
    mv "$PKG.new" "$PKG"
    bash "$DOTFILES/modules/theming/lib/logout_accent.sh"
    printf '# Written by modules/evergreen/screens.sh. Delete this file to get the stock logout screen back.\n[D-BUS Service]\nName=org.kde.LogoutPrompt\nExec=/usr/bin/env PLASMA_DEFAULT_SHELL=%s %s\n' \
        "$PKG" "$greeter" >"$MINE"
fi
reload_bus
log "Logout screen installed (undo: modules/evergreen/screens.sh undo)"
