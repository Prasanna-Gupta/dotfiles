#!/usr/bin/env bash
# 00 — how to read colours from this wallpaper. Night forest keeps its look: its second
#      colour (the green; the first is the teal sky) in the soft style. Every other
#      wallpaper gets its main colour, as strong as it is in the picture.
#      Decided once per wallpaper, so values you set yourself stay until the next one.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
: "${PRASANNA_THEMING:=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)}"
KMY="$HOME/.config/kde-material-you-colors/config.conf"
COLORS="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/MaterialYouDark.colors"
[[ -f "$KMY" ]] || { echo "No kde-material-you-colors config — skipped"; exit 0; }

wp="$(/usr/bin/python3 "$PRASANNA_THEMING/lib/current_wallpaper.py")"
[[ -n "$wp" ]] || { echo "No wallpaper picked yet — skipped"; exit 0; }
now="$(sha256sum <"$wp")"
[[ "$now" == "$(cat "$STATE_DIR/source-for" 2>/dev/null || true)" ]] && exit 0

ncolor=0 scheme_variant=2     # 2 = Fidelity
if [[ "$now" == "$(sha256sum <"$PRASANNA_THEMING/../../wallpapers/night-forest.png")" ]]; then
    ncolor=1 scheme_variant=5 # 5 = Tonal Spot
fi
before="$(stat -c %y "$COLORS" 2>/dev/null || true)"
new="$(mktemp "$KMY.XXXXXX")"
grep -vE '^(ncolor|scheme_variant) *=' "$KMY" \
    | sed "/^\[CUSTOM\]/a ncolor = $ncolor\nscheme_variant = $scheme_variant" >"$new"
values() { grep -E '^(ncolor|scheme_variant) *=' "$1" | tr -d ' ' | sort; }
if [[ "$(values "$KMY")" != "$(values "$new")" ]]; then
    cat "$new" >"$KMY"
    # kde-material-you-colors sees the change within a second and makes new colours
    for _ in {1..20}; do
        [[ "$(stat -c %y "$COLORS" 2>/dev/null || true)" != "$before" ]] && break
        sleep 0.5
    done
    sleep 1     # it writes several files in a burst
fi
rm -f "$new"
echo "$now" >"$STATE_DIR/source-for"
echo "Colour source: ncolor $ncolor, variant $scheme_variant for $(basename "$wp")"
