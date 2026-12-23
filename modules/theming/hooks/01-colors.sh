#!/usr/bin/env bash
# 01 — read the accent KDE/Material You just generated → $STATE_DIR/accent.env
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
mkdir -p "$STATE_DIR"

COLORS_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/MaterialYouDark.colors"
[[ -f "$COLORS_FILE" ]] || { echo "MaterialYouDark.colors not found — is kde-material-you-colors running?"; exit 1; }

# Prefer [General] AccentColor, fall back to DecorationFocus
raw="$(awk -F= '/^\[General\]/{g=1;next} /^\[/{g=0} g&&$1=="AccentColor"{print $2;exit}' "$COLORS_FILE")"
[[ -z "$raw" ]] && raw="$(grep -m1 '^DecorationFocus=' "$COLORS_FILE" | cut -d= -f2)"
raw="$(tr -d ' \r\n' <<<"$raw")"

# KDE writes either "#rrggbb" or "r,g,b" — normalise to hex
if [[ "$raw" =~ ^#?([0-9a-fA-F]{6})$ ]]; then
    hex="#${BASH_REMATCH[1],,}"
elif [[ "$raw" =~ ^([0-9]{1,3}),([0-9]{1,3}),([0-9]{1,3})$ ]]; then
    hex="$(printf '#%02x%02x%02x' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")"
else
    echo "Could not parse accent: '$raw'"; exit 1
fi

# What matugen starts from. KDE's accent is already softened, which is what the soft style
# (variant 5) wants; the others start from the wallpaper's own colour, or red turns brown.
seed="$hex" type=scheme-tonal-spot
variant="$(sed -n 's/^scheme_variant *= *//p' "$HOME/.config/kde-material-you-colors/config.conf" 2>/dev/null | head -1 || true)"
types=(content expressive fidelity monochrome neutral tonal-spot vibrant rainbow fruit-salad)
details="${TMPDIR:-/tmp}/kde-material-you-colors-$(id -un).json"
if [[ "$variant" =~ ^[0-8]$ && "$variant" != 5 && -O "$details" ]]; then
    source_hex="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["seed"]["color"])' "$details" 2>/dev/null || true)"
    [[ "$source_hex" =~ ^#[0-9a-fA-F]{6}$ ]] && seed="${source_hex,,}" type="scheme-${types[$variant]}"
fi

cat >"$STATE_DIR/accent.env" <<ENV
ACCENT=$hex
ACCENT_R=$((16#${hex:1:2}))
ACCENT_G=$((16#${hex:3:2}))
ACCENT_B=$((16#${hex:5:2}))
SEED=$seed
MATUGEN_TYPE=$type
ENV
echo "Accent: $hex, from $seed ($type)"
