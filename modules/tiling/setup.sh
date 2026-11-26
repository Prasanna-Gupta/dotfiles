#!/usr/bin/env bash
# Keyboard-driven tiling inside Plasma via the Krohnkite KWin script.
# Toggle it off any time in System Settings → Window Management → KWin Scripts.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
step "Tiling (Krohnkite)"

found=""
for d in "$HOME/.local/share/kwin/scripts/krohnkite" /usr/share/kwin/scripts/krohnkite; do
    [[ -d "$d" ]] && found="$d" && break
done
if [[ -z "$found" ]]; then
    warn "Krohnkite isn't installed. Install it once, then re-run: ./install.sh tiling"
    echo "    System Settings → Window Management → KWin Scripts → Get New… → search 'Krohnkite'"
    exit 0
fi
log "Krohnkite found: ${found/#$HOME/\~}"

G=Script-krohnkite
kwrite kwinrc Plugins krohnkiteEnabled true
kwrite kwinrc "$G" screenGapBetween 8
kwrite kwinrc "$G" screenGapTop 8
kwrite kwinrc "$G" screenGapBottom 8
kwrite kwinrc "$G" screenGapLeft 8
kwrite kwinrc "$G" screenGapRight 8
kwrite kwinrc "$G" enableMonocleLayout true
kwrite kwinrc "$G" enableThreeColumnLayout true
kwrite kwinrc "$G" enableSpreadLayout false
kwrite kwinrc "$G" enableStairLayout false
kwrite kwinrc "$G" enableQuarterLayout false
# Dialogs, pickers and tools that should always float
kwrite kwinrc "$G" floatingClass "org.kde.polkit-kde-authentication-agent-1,org.kde.kdialog,org.kde.plasmashell,org.kde.spectacle,org.kde.kcalc,pavucontrol,rog-control-center,org.kde.kruler,steam,unityhub"
kwrite kwinrc "$G" ignoreClass "krunner,yakuake,spectacle,kded6,ksmserver-logout-greeter"
# Plasma's built-in tile editor (Meta+T) collides with Krohnkite's Meta+T
kwrite kglobalshortcutsrc kwin "Edit Tiles" "none,Meta+T,Toggle Tiles Editor"

# Krohnkite defaults that collide with Plasma's own shortcuts:
#   Meta+L  Focus Right  vs  Lock screen      → focus moves to Meta+arrows (H/J/K kept)
#   Meta+D  Decrease     vs  Peek at desktop  → Meta+Shift+I (pairs with Meta+I)
#   Meta+.  Focus Next   vs  Emoji picker     → unbound (Meta+J/K cover it)
# Meta+arrows were KWin quick-tile, which Krohnkite replaces anyway.
ks() { kwrite kglobalshortcutsrc kwin "$1" "$2,$3,$4"; }
ks KrohnkiteFocusLeft  $'Meta+Left\tMeta+H' Meta+H "Krohnkite: Focus Left"
ks KrohnkiteFocusRight Meta+Right          Meta+L "Krohnkite: Focus Right"
ks KrohnkiteFocusUp    $'Meta+Up\tMeta+K'   Meta+K "Krohnkite: Focus Up"
ks KrohnkiteFocusDown  $'Meta+Down\tMeta+J' Meta+J "Krohnkite: Focus Down"
ks KrohnkiteDecrease   Meta+Shift+I        Meta+D "Krohnkite: Decrease"
ks KrohnkiteFocusNext  none                Meta+. "Krohnkite: Focus Next"
ks KrohnkiteFocusPrev  none                Meta+, "Krohnkite: Focus Previous"
ks "Window Quick Tile Left"   none Meta+Left  "Quick Tile Window to the Left"
ks "Window Quick Tile Right"  none Meta+Right "Quick Tile Window to the Right"
ks "Window Quick Tile Top"    none Meta+Up    "Quick Tile Window to the Top"
ks "Window Quick Tile Bottom" none Meta+Down  "Quick Tile Window to the Bottom"

have qdbus6 && run qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
log "Tiling on. Keys: docs/KEYBINDS.md   (log out/in once so shortcuts register)"
