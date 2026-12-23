#!/usr/bin/env bash
# Prasanna OS v2 — installer. Idempotent: safe to re-run any time.
#
#   ./install.sh                  same as `all`
#   ./install.sh all              packages + theme + kde + shell + editor + wayland + nvidia + system + asus + snapshots
#   ./install.sh kde shell        run only the named modules, in order
#   ./install.sh --dry-run all    show what would happen, change nothing
#   ./install.sh --yes all        no package prompts (yay --noconfirm)
#
# Opt-in modules (never part of `all`):
#   evergreen the Night forest look: top bar, dock, launcher, wallpaper (saves your theme first)
#   look      matching theme stack (Breeze/Papirus/borderless, Flatpak too) — changes your theme choices
#   tiling    Krohnkite auto-tiling + conflict-free shortcuts
#   screens   only the Night forest lock and logout screens (part of evergreen)
#   login     login screen that looks like the lock screen (login-undo reverts)
#   boot      boot menu + splash from your wallpaper, keeps a known-good entry (boot-undo reverts)
#   boot-wallpaper  update the boot menu and splash now, and let them follow the wallpaper
#   panel     replace your panels with the minimal floating panel (backs up first)
#   apps      install your app list (packages/apps.txt)
#   cleanup   remove HyDE/old-theme leftovers (packages/remove.txt), asks first
#   doctor    health check, changes nothing

set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DOTFILES
# shellcheck source=lib/common.sh
source "$DOTFILES/lib/common.sh"

ALL=(packages theme kde shell editor wayland nvidia system asus snapshots)
mods=()
for a in "$@"; do
    case "$a" in
        --dry-run) export DRY_RUN=true ;;
        --yes|-y)  export ASSUME_YES=true ;;
        -h|--help) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        all)       mods+=("${ALL[@]}") ;;
        *)         mods+=("$a") ;;
    esac
done
((${#mods[@]})) || mods=("${ALL[@]}")

[[ $EUID -eq 0 ]] && { err "Run as your user, not root (sudo is used where needed)."; exit 1; }
have pacman || { err "Arch-based systems only."; exit 1; }

echo -e "\n${CYAN}  Prasanna OS v2${RESET}  ·  modules: ${mods[*]}"
[[ "$DRY_RUN" == true ]] && warn "DRY RUN — nothing will be changed"

# Ask for sudo once up front (skip for doctor-only / dry runs)
if [[ "$DRY_RUN" != true && "${mods[*]}" != doctor ]]; then
    sudo -v
    while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
fi

# AUR packages that failed to build are collected here and listed at the end
PKG_FAILED="$(mktemp)"; export PKG_FAILED

for m in "${mods[@]}"; do
    case "$m" in
        packages)
            step "Packages"
            pkg_install "$DOTFILES/packages/core.txt"
            pkg_install "$DOTFILES/packages/utils.txt" ;;
        theme)     bash "$DOTFILES/modules/theming/setup.sh" ;;
        kde)       bash "$DOTFILES/modules/kde/apply.sh" ;;
        shell)     bash "$DOTFILES/modules/shell/setup.sh" ;;
        editor)    bash "$DOTFILES/modules/editor/setup.sh" ;;
        nvidia)    bash "$DOTFILES/modules/nvidia/setup.sh" ;;
        system)    bash "$DOTFILES/modules/system/setup.sh" ;;
        boot)      bash "$DOTFILES/modules/boot/setup.sh" ;;
        screens)   bash "$DOTFILES/modules/evergreen/screens.sh" ;;
        login)     bash "$DOTFILES/modules/login/setup.sh" ;;
        login-undo) bash "$DOTFILES/modules/login/setup.sh" undo ;;
        boot-wallpaper) bash "$DOTFILES/modules/boot/setup.sh" --wallpaper ;;
        boot-undo) bash "$DOTFILES/modules/boot/undo.sh" ;;
        wayland)   bash "$DOTFILES/modules/wayland/setup.sh" ;;
        asus)      bash "$DOTFILES/modules/asus/setup.sh" ;;
        tiling)    bash "$DOTFILES/modules/tiling/setup.sh" ;;
        snapshots) bash "$DOTFILES/modules/snapshots/setup.sh" ;;
        look)      bash "$DOTFILES/modules/kde/look.sh" ;;
        evergreen) bash "$DOTFILES/modules/evergreen/setup.sh" ;;
        panel)     bash "$DOTFILES/modules/kde/panel.sh" ;;
        apps)      step "Apps"; pkg_install "$DOTFILES/packages/apps.txt" ;;
        cleanup)
            step "Cleanup"
            # Removing the theme packages you are still using would break the desktop
            in_use="$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme 2>/dev/null || true) $(kreadconfig6 --file plasmarc --group Theme --key name 2>/dev/null || true) $(kreadconfig6 --file kdeglobals --group Icons --key Theme 2>/dev/null || true) $(kreadconfig6 --file kdeglobals --group KDE --key widgetStyle 2>/dev/null || true)"
            if grep -qiE 'layan|sweet|tela|colloid|kvantum|utterly' <<<"$in_use"; then
                err "Your desktop still uses an old theme ($in_use). Run ./install.sh evergreen (or look) first."
                exit 1
            fi
            mapfile -t gone < <(grep -vE '^\s*(#|$)' "$DOTFILES/packages/remove.txt" | awk '{print $1}' | while read -r p; do pkg_installed "$p" && echo "$p"; done)
            if ((${#gone[@]})); then
                info "Installed leftovers: ${gone[*]}"
                run yay -Rns "${gone[@]}"     # interactive on purpose — you confirm
            else
                log "Nothing to clean"
            fi ;;
        doctor)    bash "$DOTFILES/scripts/doctor.sh" || true ;;
        *)         err "Unknown module: $m (see ./install.sh --help)"; exit 1 ;;
    esac
done

echo
log "Finished: ${mods[*]}"
if [[ -s "$PKG_FAILED" ]]; then
    warn "Not installed: $(sort -u "$PKG_FAILED" | paste -sd' ')"
    info "Try one by hand to see why (yay -S NAME), then run the same ./install.sh command again."
fi
rm -f "$PKG_FAILED"
[[ " ${mods[*]} " == *" kde "* || " ${mods[*]} " == *" wayland "* ]] && \
    info "Log out, choose 'Plasma (Wayland)' at the login screen, log back in."
[[ " ${mods[*]} " == *" nvidia "* || " ${mods[*]} " == *" boot "* ]] && \
    info "Reboot once so the new kernel/initramfs settings take effect."
info "Check everything with: ./scripts/doctor.sh"
