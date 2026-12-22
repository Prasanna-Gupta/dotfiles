#!/usr/bin/env bash
# Prasanna OS — shared helpers for install.sh and module setup scripts.
# Source this file; do not execute it.

# shellcheck disable=SC2034
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; CYAN='\033[0;36m'; DIM='\033[2m'; RESET='\033[0m'

log()  { echo -e "${GREEN}[ OK ]${RESET} $*"; }
warn() { echo -e "${YELLOW}[WARN]${RESET} $*"; }
err()  { echo -e "${RED}[FAIL]${RESET} $*" >&2; }
info() { echo -e "${CYAN}[....]${RESET} $*"; }
step() { echo -e "\n${CYAN}━━ $* ━━${RESET}"; }

DRY_RUN="${DRY_RUN:-false}"
ASSUME_YES="${ASSUME_YES:-false}"

# run CMD... — executes, or prints in dry-run mode
run() {
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${DIM}  would run: $*${RESET}"
    else
        "$@"
    fi
}

have() { command -v "$1" &>/dev/null; }

# kwrite FILE GROUP KEY VALUE  (GROUP may be "A/B" for nested groups)
kwrite() {
    local file="$1" group="$2" key="$3" value="$4"
    local args=(--file "$file")
    local IFS='/'
    for g in $group; do args+=(--group "$g"); done
    unset IFS
    run kwriteconfig6 "${args[@]}" --key "$key" "$value"
}

# kdelete FILE GROUP KEY
kdelete() {
    local file="$1" group="$2" key="$3"
    local args=(--file "$file")
    local IFS='/'
    for g in $group; do args+=(--group "$g"); done
    unset IFS
    run kwriteconfig6 "${args[@]}" --key "$key" --delete
}

# symlink SRC DST — idempotent; backs up a real file at DST to DST.bak.<date>
symlink() {
    local src="$1" dst="$2"
    if [[ ! -e "$src" ]]; then
        err "Source missing: $src"
        return 1
    fi
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        log "Already linked: ${dst/#$HOME/\~}"
        return 0
    fi
    run mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" || -L "$dst" ]]; then
        local bak
        bak="$dst.bak.$(date +%Y%m%d-%H%M%S)"
        warn "Backing up ${dst/#$HOME/\~} → ${bak/#$HOME/\~}"
        run mv "$dst" "$bak"
    fi
    run ln -s "$src" "$dst"
    log "Linked ${dst/#$HOME/\~}"
}

# pkg_install LISTFILE — installs what is missing from the uncommented lines.
# Repo packages go in together and must succeed. AUR packages are built one by one:
# a broken one is reported at the end instead of stopping the whole install.
pkg_install() {
    local list="$1" p
    local pkgs=() repo=() aur=() flags=(-S --needed)
    have yay || { err "yay not found — install it first (see README)"; return 1; }
    mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$list" | awk '{print $1}')
    [[ ${#pkgs[@]} -eq 0 ]] && return 0
    mapfile -t pkgs < <(pacman -T "${pkgs[@]}" || true)     # only what is not installed yet
    [[ ${#pkgs[@]} -eq 0 ]] && { log "Already installed: $(basename "$list")"; return 0; }
    [[ "$ASSUME_YES" == true ]] && flags+=(--noconfirm)
    for p in "${pkgs[@]}"; do
        if pacman -Sp "$p" &>/dev/null; then repo+=("$p"); else aur+=("$p"); fi
    done
    if ((${#repo[@]})); then
        info "Installing from $(basename "$list"): ${repo[*]}"
        run yay "${flags[@]}" "${repo[@]}"
    fi
    for p in "${aur[@]}"; do
        info "Installing from the AUR: $p"
        run yay "${flags[@]}" "$p" && continue
        warn "$p could not be installed — carrying on without it"
        [[ -n "${PKG_FAILED:-}" ]] && echo "$p" >>"$PKG_FAILED"
    done
    return 0
}

pkg_installed() { pacman -Qq "$1" &>/dev/null; }

# rebuild_initramfs — dracut (EndeavourOS default) or mkinitcpio, whichever is in use
rebuild_initramfs() {
    if have dracut-rebuild; then
        run sudo dracut-rebuild
    elif have dracut && ! have mkinitcpio; then
        run sudo dracut --regenerate-all --force
    elif have mkinitcpio; then
        run sudo mkinitcpio -P
    else
        warn "No dracut or mkinitcpio found — rebuild your initramfs by hand"
        return 1
    fi
}

# write_root FILE — write stdin to a root-owned file (backs up a different existing one)
write_root() {
    local dst="$1" tmp
    tmp="$(mktemp)"; cat >"$tmp"
    if [[ -f "$dst" ]] && cmp -s "$tmp" "$dst"; then
        log "Unchanged: $dst"; rm -f "$tmp"; return 0
    fi
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${DIM}  would write $dst:${RESET}"; sed 's/^/    /' "$tmp"
    else
        [[ -f "$dst" ]] && sudo cp -a "$dst" "$dst.bak.$(date +%Y%m%d-%H%M%S)"
        sudo install -D -m 644 "$tmp" "$dst"
        log "Wrote $dst"
    fi
    rm -f "$tmp"
}
