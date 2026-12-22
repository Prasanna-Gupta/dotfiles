#!/usr/bin/env bash
# Dark frosted glass for the bar, dock, popups, kitty, Konsole, title bars and
# the frames, sidebars and menus of KDE apps. Values: glass.conf (100 = all solid).
# Only backgrounds are see-through; text, browsers, video and VS Code are untouched.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
# shellcheck source=glass.conf
source "$DOTFILES/modules/evergreen/glass.conf"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
[[ "$GLASS_OPACITY" =~ ^[0-9]+$ ]] && ((GLASS_OPACITY >= 50 && GLASS_OPACITY <= 100)) || {
    err "GLASS_OPACITY must be a whole number from 50 to 100"; exit 1; }
frac="$(printf '%d.%02d' $((GLASS_OPACITY / 100)) $((GLASS_OPACITY % 100)))"
glass=true; ((GLASS_OPACITY == 100)) && glass=false

# ── Blur (KWin's own) ────────────────────────────────────────────────────────
kwrite kwinrc Plugins blurEnabled true
kwrite kwinrc Effect-blur BlurStrength "$GLASS_BLUR"
kwrite kwinrc Effect-blur NoiseStrength "$GLASS_NOISE"
kwrite kwinrc Effect-blur Saturation "$GLASS_COLOR"

# ── Terminals ────────────────────────────────────────────────────────────────
# kitty.conf includes this after the wallpaper colours, so it survives a new wallpaper
if [[ "$DRY_RUN" != true ]]; then
    mkdir -p "$CFG/kitty"
    printf '# Written by modules/evergreen/glass.sh\nbackground_opacity %s\n' "$frac" >"$CFG/kitty/glass.conf"
    pkill -USR1 -x kitty || true
fi
KMY="$CFG/kde-material-you-colors/config.conf"
[[ -f "$KMY" ]] && run sed -i -E "s/^(konsole_opacity(_dark)?) *=.*/\1 = $GLASS_OPACITY/" "$KMY"
for s in MaterialYou MaterialYouAlt; do
    [[ -f "$DATA/konsole/$s.colorscheme" ]] && \
        run sed -i -E "s/^Opacity=.*/Opacity=$frac/; s/^Blur=.*/Blur=true/" "$DATA/konsole/$s.colorscheme"
done

# ── KDE apps (Darkly) and title bars (Klassy) ────────────────────────────────
for part in Menu DolphinSidebar MenuBar ToolBar TabBar; do
    kwrite darklyrc Style "${part}Opacity" "$GLASS_OPACITY"
done
for state in Active Inactive; do
    kwrite klassy/klassyrc TitleBarOpacity "OverrideTitleBarOpacity$state" "$glass"
    kwrite klassy/klassyrc TitleBarOpacity "TitleBarOpacity$state" "$GLASS_OPACITY"
done
kwrite klassy/klassyrc TitleBarOpacity BlurTransparentTitleBars true
kwrite klassy/klassyrc TitleBarOpacity OpaqueMaximizedTitleBars false
# KWin only blurs a title bar when the window under it is glass too, so every
# other window keeps a solid one (else you would see sharp text through it).
X="Windeco Exception 0"
kwrite klassy/klassyrc "$X" Enabled "$glass"
kwrite klassy/klassyrc "$X" ExceptionWindowPropertyType ExceptionWindowClassName
kwrite klassy/klassyrc "$X" ExceptionWindowPropertyPattern "^(?!.*($GLASS_WINDOWS))"
kwrite klassy/klassyrc "$X" OpaqueTitleBar true

# ── Bar, dock and popups ─────────────────────────────────────────────────────
# A small user theme: Breeze's own translucent backgrounds, with this opacity and the
# darker window-content colour. Everything else falls back to Breeze.
SRC=/usr/share/plasma/desktoptheme/default/translucent
THEME="$DATA/plasma/desktoptheme/prasanna-glass"
panel=opaque; $glass && [[ -d "$SRC" ]] && panel=translucent
# Panels first: switched after the theme they can keep a stale drawing
run qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
    "panels().forEach(function (p) { p.opacity = '$panel'; });" || warn "Plasma is not running — panels change at next login"
if $glass && [[ -d "$SRC" ]]; then
    if [[ "$DRY_RUN" != true ]]; then
        mkdir -p "$THEME/translucent/dialogs" "$THEME/translucent/widgets"
        for f in dialogs/background widgets/panel-background widgets/tooltip; do
            zcat "$SRC/$f.svgz" | sed -E "s/ColorScheme-Background/ColorScheme-ViewBackground/g; s/([^-])opacity:0\.85([^0-9]|$)/\1opacity:$frac\2/g" \
                | gzip -9n >"$THEME/translucent/$f.svgz"
        done
        # The version changes with the opacity, so Plasma drops its cached drawings
        cat >"$THEME/metadata.json" <<JSON
{
    "KPlugin": {
        "Id": "prasanna-glass",
        "Name": "Night forest glass",
        "Description": "Breeze with dark frosted glass panels. Written by glass.sh",
        "License": "LGPL",
        "Version": "1.$GLASS_OPACITY.$(date +%s)"
    },
    "X-Plasma-API": "5.0"
}
JSON
        cat >"$THEME/plasmarc" <<'RC'
[Settings]
FallbackTheme=default

[BlurBehindEffect]
enabled=true

[ContrastEffect]
enabled=false

[AdaptiveTransparency]
enabled=false
RC
    fi
    # Applying the theme that is already set does nothing, so step through Breeze
    have plasma-apply-desktoptheme && { run plasma-apply-desktoptheme default >/dev/null; run plasma-apply-desktoptheme prasanna-glass; }
else
    have plasma-apply-desktoptheme && run plasma-apply-desktoptheme default || true
fi
# ── Tell running programs ────────────────────────────────────────────────────
have qdbus6 && { run qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true; }
have qdbus6 && { run qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur >/dev/null 2>&1 || true; }
if have dbus-send; then
    run dbus-send --session --type=signal /KWin org.kde.KWin.reloadConfig || true
    run dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:2 int32:0 || true
fi
log "Glass: $GLASS_OPACITY% opaque, blur $GLASS_BLUR, grain $GLASS_NOISE"
info "Apps that are already open pick it up when you reopen them."
