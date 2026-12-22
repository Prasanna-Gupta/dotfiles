#!/usr/bin/env bash
# Application style: Darkly (buttons, menus, tabs, scroll bars), rounded.
# Solid here; glass.sh makes the frames see-through afterwards.
# Applied only if it loads without crashing; otherwise Breeze stays.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
P=/usr/lib/qt6/plugins/styles
so="$(find "$P" -maxdepth 1 -iname '*darkly*.so' 2>/dev/null | head -1)"
[[ -n "$so" ]] || { warn "Darkly not installed — keeping the current application style"; exit 0; }
[[ "$DRY_RUN" == true ]] && { info "Would switch the application style to Darkly"; exit 0; }

kwrite darklyrc Common CornerRadius 10
kwrite darklyrc Style TabBarDrawCenteredTabs true
for part in Menu DolphinSidebar DolphinView MenuBar ToolBar TabBar; do
    kwrite darklyrc Style "${part}Opacity" 100
done

# Invisible settings window: still running after 4 s (exit 124) means the style works
rc=0
QT_QPA_PLATFORM=offscreen QT_STYLE_OVERRIDE=Darkly timeout 4 kcmshell6 kcm_kwinoptions >/dev/null 2>&1 || rc=$?
if grep -q 'not found' <<<"$(ldd "$so")" || [[ $rc -ne 124 ]]; then
    err "Darkly does not run on this system (code $rc) — using Breeze"
    kwrite kdeglobals KDE widgetStyle Breeze
    exit 1
fi
kwrite kdeglobals KDE widgetStyle Darkly
# Tell running apps to reload the style
have dbus-send && { dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:2 int32:0 || true; }
log "Application style: Darkly"
