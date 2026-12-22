#!/usr/bin/env bash
# Night forest window frames (needs Klassy 6.7.4 or later): rounded corners, slim title bar and
# three round dots on the left. Red closes, yellow minimises, green maximises;
# the symbols only show under the pointer.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
[[ -e /usr/lib/qt6/plugins/org.kde.kdecoration3/org.kde.klassy.so ]] || {
    warn "Klassy not installed — keeping the current window buttons"; exit 0; }

K=klassy/klassyrc
kwrite $K Windeco ButtonShape SmallCircle
kwrite $K Windeco IconSize Small
kwrite $K Windeco ButtonIconStyle CairnDynamic
kwrite $K Windeco BoldButtonIcons Fine
kwrite $K Windeco WindowCornerRadius 12
kwrite $K Windeco BoldTitle false
kwrite $K Windeco DrawTitleBarSeparator false
kwrite $K TitleBarSpacing TitleAlignment AlignCenterFullWidth
kwrite $K TitleBarSpacing TitleBarTopMargin 5
kwrite $K TitleBarSpacing TitleBarBottomMargin 5
kwrite $K ButtonSizing ButtonSpacingLeft 8
for state in Active Inactive; do
    for part in Icon CloseIcon; do
        kwrite $K ButtonBehaviour "Show${part}Normally$state" false
        kwrite $K ButtonBehaviour "Show${part}OnHover$state" true
        kwrite $K ButtonBehaviour "Show${part}OnPress$state" true
    done
    for part in Background CloseBackground; do
        for when in Normally OnHover OnPress; do
            kwrite $K ButtonBehaviour "Show$part$when$state" true
        done
    done
    for part in Outline CloseOutline; do
        for when in Normally OnHover OnPress; do
            kwrite $K ButtonBehaviour "Show$part$when$state" false
        done
    done
    # [opacity, r, g, b] — dots fade in windows you are not using
    [[ $state == Active ]] && o=100 || o=45
    for dot in "Close 230,126,128" "Minimize 219,188,127" "Maximize 139,214,181"; do
        c="${dot#* }"
        kwrite $K ButtonColors "ButtonOverrideColors$state${dot%% *}" \
            "{\"BackgroundNormal\":[$o,$c],\"BackgroundHover\":[100,$c],\"BackgroundPress\":[70,$c],\"IconHover\":[15,21,18],\"IconPress\":[15,21,18]}"
    done
done
kwrite kwinrc org.kde.kdecoration2 ButtonsOnLeft XIA
kwrite kwinrc org.kde.kdecoration2 ButtonsOnRight ""
have qdbus6 && { run qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true; }
# Klassy only re-reads its own settings on this signal
have dbus-send && { run dbus-send --session --type=signal /KWin org.kde.KWin.reloadConfig || true; }
log "Window buttons: coloured dots"
