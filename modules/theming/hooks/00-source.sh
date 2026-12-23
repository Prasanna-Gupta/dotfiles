#!/usr/bin/env bash
# 00 — which of the wallpaper's colours to use and how strong (lib/pick_colour.py).
#      Decided once per wallpaper, so values you set yourself stay until the next one.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
: "${PRASANNA_THEMING:=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)}"
KMY="$HOME/.config/kde-material-you-colors/config.conf"
COLORS="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/MaterialYouDark.colors"
DETAILS="${TMPDIR:-/tmp}/kde-material-you-colors-$(id -un).json"
[[ -f "$KMY" && -O "$DETAILS" ]] || { echo "kde-material-you-colors has not run yet — skipped"; exit 0; }

wp="$(/usr/bin/python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["wallpaper"]["data"])' "$DETAILS")"
# The picking rules count too: new rules decide again. A plain colour has no file.
if [[ -f "$wp" ]]; then now="$(cat "$wp" "$PRASANNA_THEMING/lib/pick_colour.py" | sha256sum)"; else now="$wp"; fi
[[ "$now" == "$(cat "$STATE_DIR/source-for" 2>/dev/null || true)" ]] && { echo "Same wallpaper as last time"; exit 0; }

read -r ncolor scheme_variant < <(/usr/bin/python3 "$PRASANNA_THEMING/lib/pick_colour.py" "$DETAILS") \
    || { echo "Could not read the colours of $wp"; exit 1; }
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
