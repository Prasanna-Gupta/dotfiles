#!/usr/bin/env bash
# Replace current Plasma panels with a layout script.
#   panel.sh [layout.js]     default: panel.js, the minimal floating panel
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
LAYOUT="${1:-$DOTFILES/modules/kde/panel.js}"
step "Panel"
APPLETS="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
bak="$APPLETS.bak.$(date +%Y%m%d-%H%M%S)"
if [[ -f "$APPLETS" ]]; then
    run cp "$APPLETS" "$bak"
    log "Layout backed up → ${bak/#$HOME/\~}"
fi
run qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$LAYOUT")"
log "New panel created. Don't like it? Restore with:"
echo "    kquitapp6 plasmashell; cp '$bak' '$APPLETS'; kstart plasmashell"
