#!/usr/bin/env bash
# Start the colour engine (kde-material-you-colors) now and at every login, wait for
# its first colour scheme, then run the theme hooks. Without it nothing follows the
# wallpaper: it writes the colours file that the hooks and the systemd watcher need.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
CMD=kde-material-you-colors
COLORS="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/MaterialYouDark.colors"
[[ "$DRY_RUN" == true ]] && { info "Would start $CMD and add it to autostart"; exit 0; }
have "$CMD" || { warn "$CMD not installed — colours will not follow the wallpaper"; exit 0; }

[[ -f "$HOME/.config/autostart/$CMD.desktop" ]] || "$CMD" --autostart >/dev/null
# A brand-new Plasma has no wallpaper saved until you pick one (Plasma saves it a moment later)
APPLETS="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
for _ in {1..5}; do grep -qs '^Image=.' "$APPLETS" && break; sleep 1; done
if ! grep -qs '^Image=.' "$APPLETS"; then
    info "No wallpaper picked yet — colours start when you set one and log in again, or run ./install.sh evergreen"
    exit 0
fi
if ! pgrep -u "$USER" -f "bin/$CMD" >/dev/null; then
    if ! qdbus6 org.kde.plasmashell >/dev/null 2>&1; then
        warn "Plasma is not running — colours are generated at your next login"
        exit 0
    fi
    setsid -f "$CMD" >/dev/null 2>&1 </dev/null
fi
for _ in {1..20}; do [[ -s "$COLORS" ]] && break; sleep 1; done
[[ -s "$COLORS" ]] || { warn "$CMD has not written any colours yet — run it in a terminal to see why"; exit 0; }
sleep 3     # it writes the file several times in a burst
# The watcher may be running the hooks already; they skip a second run, so wait for it
flock -w 30 "${XDG_STATE_HOME:-$HOME/.local/state}/prasanna/.lock" true || true
if "$HOME/.local/bin/prasanna-theme"; then
    log "Colours follow the wallpaper"
else
    warn "A theme hook failed — see: ./scripts/doctor.sh"
fi
