#!/usr/bin/env bash
# 03 — ONE matugen run, seeded by hook 01, renders every template:
#      kitty theme (live reload), SDDM colours, colors.json for later hooks.
set -euo pipefail
: "${STATE_DIR:=${XDG_STATE_HOME:-$HOME/.local/state}/prasanna}"
# shellcheck disable=SC1091
source "$STATE_DIR/accent.env"

CONFIG="$HOME/.config/matugen/config.toml"
[[ -f "$CONFIG" ]] || { echo "matugen config missing — run ./install.sh theme"; exit 1; }

# Pre-flight: every output file/dir must be writable (matugen only says "Permission denied")
while IFS= read -r out; do
    out="${out%\"}"; out="${out#*\"}"
    if [[ -e "$out" && ! -w "$out" ]] || [[ ! -e "$out" && ! -w "$(dirname "$out")" ]]; then
        echo "Not writable: $out  →  sudo chown $USER: '$out'"; exit 1
    fi
done < <(grep -E '^output_path' "$CONFIG")

matugen color hex "${SEED:-$ACCENT}" --type "${MATUGEN_TYPE:-scheme-tonal-spot}" --mode dark --config "$CONFIG"
if [[ "${MATUGEN_TYPE:-}" == scheme-fidelity ]]; then
    /usr/bin/python3 "$(dirname "$(readlink -f "$0")")/../lib/strong_accent.py" "$STATE_DIR/colors.json" "$SEED"
fi
echo "matugen rendered templates from ${SEED:-$ACCENT}"
