#!/usr/bin/env bash
# Neovim starter config (lazy.nvim + a few well-chosen plugins, wallpaper colours).
# An existing ~/.config/nvim that isn't ours is left alone.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
step "Editor (Neovim)"
have nvim || { warn "neovim not installed — run ./install.sh packages first"; exit 0; }

dst="$HOME/.config/nvim"
if [[ -e "$dst" && ! -L "$dst" ]]; then
    # shellcheck disable=SC2088  # shown to the user, not expanded
    warn "~/.config/nvim already exists and isn't from this repo — keeping yours."
    echo "    To try the starter: mv ~/.config/nvim ~/.config/nvim.mine && ./install.sh editor"
    exit 0
fi
symlink "$DOTFILES/modules/editor/nvim" "$dst"
info "First launch installs plugins (needs internet, ~20s). Space is the leader key; Space ? lists keys."
