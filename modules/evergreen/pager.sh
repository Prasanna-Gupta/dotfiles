#!/usr/bin/env bash
# Swap the top bar's desktop blocks for small round dots (Kara), in place.
# Safe to run again. Without Kara the normal desktop switcher stays.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
[[ -d /usr/share/plasma/plasmoids/org.dhruv8sh.kara ]] || {
    warn "Kara not installed — keeping the normal desktop switcher"; exit 0; }
[[ "$DRY_RUN" == true ]] && { info "Would switch the top bar to dots"; exit 0; }
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$DOTFILES/modules/evergreen/pager.js")"
# Dot colour: hook 08 copies it from the wallpaper accent
[[ -x "$HOME/.local/bin/prasanna-theme" ]] && { "$HOME/.local/bin/prasanna-theme" 08 || true; }
log "Desktop switcher: dots"
