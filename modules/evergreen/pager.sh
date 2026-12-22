#!/usr/bin/env bash
# Swap the top bar's desktop blocks for small round dots, in place.
# The widget is in plasmoid/ and installs for this user only. Safe to run again.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
[[ "$DRY_RUN" == true ]] && { info "Would switch the top bar to dots"; exit 0; }
W="$DOTFILES/modules/evergreen/plasmoid"
kpackagetool6 -t Plasma/Applet -u "$W" >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i "$W"
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$DOTFILES/modules/evergreen/pager.js")"
log "Desktop switcher: dots"
