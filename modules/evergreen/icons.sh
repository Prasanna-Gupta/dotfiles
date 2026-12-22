#!/usr/bin/env bash
# Gruvbox Plus icons, installed for this user only, so theming hook 06 can
# recolour the folders without sudo. Pinned release, checked before unpacking.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
VERSION=6.7.0
ZIP_SHA=107ae9cadc473f81aaea88e06a24bcb8cacd41af3bb75d81d0d5e19f0babd7d9
TOOL_SHA=ae700ad5d93c6d63e3dfa62209657513024c4a469b69b8bf3c125fe6c86ef0b9
URL="https://github.com/SylEleuth/gruvbox-plus-icon-pack/releases/download/v$VERSION"
THEME=Gruvbox-Plus-Dark
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
TOOL="$DATA/prasanna/gruvbox-folders"
[[ "$DRY_RUN" == true ]] && { info "Would install $THEME $VERSION"; exit 0; }

if [[ ! -f "$DATA/icons/$THEME/index.theme" || ! -x "$TOOL" ]]; then
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    curl -fL -o "$tmp/icons.zip" "$URL/gruvbox-plus-icon-pack-$VERSION.zip"
    curl -fL -o "$tmp/folders" "$URL/folders-color-chooser"
    printf '%s  %s\n' "$ZIP_SHA" "$tmp/icons.zip" "$TOOL_SHA" "$tmp/folders" | sha256sum -c --quiet
    mkdir -p "$DATA/icons" "$DATA/prasanna"
    unzip -qo "$tmp/icons.zip" "$THEME/*" -d "$DATA/icons"
    install -m 755 "$tmp/folders" "$TOOL"
fi
# The Notion Flatpak asks for an icon name the pack does not have
for d in "$DATA/icons/$THEME"/apps/*/; do
    [[ -e "$d/notion.svg" ]] && ln -sfn notion.svg "$d/com.notion.app.desktop.notion.svg"
done

have gsettings && { gsettings set org.gnome.desktop.interface icon-theme "$THEME" || true; }
kwrite gtk-3.0/settings.ini Settings gtk-icon-theme-name "$THEME"
kwrite gtk-4.0/settings.ini Settings gtk-icon-theme-name "$THEME"
have flatpak && flatpak override --user --env=ICON_THEME="$THEME"
if [[ -x /usr/lib/plasma-changeicons ]]; then
    /usr/lib/plasma-changeicons "$THEME"
else
    kwrite kdeglobals Icons Theme "$THEME"
fi
log "Icons: $THEME"
