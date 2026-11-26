#!/usr/bin/env bash
# OPTIONAL (./install.sh boot): quiet graphical boot that matches the desktop.
#   • Plymouth splash (bgrt: your laptop's logo + a spinner, no text scroll)
#   • GRUB background = current wallpaper, darkened and tinted with the accent
# Re-run after changing wallpaper to refresh the GRUB background.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna"
step "Boot look (Plymouth + GRUB)"
pkg_install "$DOTFILES/packages/boot.txt"

# ── Plymouth in the initramfs ────────────────────────────────────────────────
if have dracut; then
    write_root /etc/dracut.conf.d/prasanna-plymouth.conf <<<'add_dracutmodules+=" plymouth "'
elif [[ -f /etc/mkinitcpio.conf ]] && ! grep -qE '^HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf; then
    run sudo cp -a /etc/mkinitcpio.conf "/etc/mkinitcpio.conf.bak.$(date +%Y%m%d-%H%M%S)"
    # after systemd (systemd-based initramfs) or udev (classic)
    run sudo sed -i -E '/^HOOKS=/{s/\bsystemd\b/systemd plymouth/;t;s/\budev\b/udev plymouth/}' /etc/mkinitcpio.conf
fi
run sudo plymouth-set-default-theme bgrt
rebuild_initramfs

# ── Kernel command line: quiet splash ────────────────────────────────────────
if [[ -f /etc/default/grub ]]; then
    run sudo cp -a /etc/default/grub "/etc/default/grub.bak.$(date +%Y%m%d-%H%M%S)"
    for w in quiet splash; do
        grep -qE "^GRUB_CMDLINE_LINUX_DEFAULT=.*\b$w\b" /etc/default/grub || \
            run sudo sed -i -E "s/^(GRUB_CMDLINE_LINUX_DEFAULT=[\"'])/\1$w /" /etc/default/grub
    done
elif [[ -f /etc/kernel/cmdline ]]; then
    # systemd-boot on EndeavourOS
    for w in quiet splash; do
        grep -qw "$w" /etc/kernel/cmdline || run sudo sed -i "s/\$/ $w/" /etc/kernel/cmdline
    done
    have reinstall-kernels && run sudo reinstall-kernels
    log "systemd-boot: quiet splash added (no GRUB background to set)"
    exit 0
else
    warn "Neither GRUB nor /etc/kernel/cmdline found — add 'quiet splash' to your kernel command line by hand"
fi

# ── GRUB background from the wallpaper ───────────────────────────────────────
if [[ -f /etc/default/grub ]]; then
    if [[ -f "$STATE/wallpaper" && -f "$STATE/accent.env" ]]; then
        # shellcheck disable=SC1091
        source "$STATE/accent.env"
        tmp="$(mktemp --suffix=.png)"
        python3 -I "$DOTFILES/modules/boot/grub_bg.py" "$STATE/wallpaper" "$ACCENT" "$tmp"
        run sudo install -m 644 "$tmp" /boot/grub/prasanna-bg.png
        rm -f "$tmp"
        if grep -q '^#\?GRUB_BACKGROUND=' /etc/default/grub; then
            run sudo sed -i -E 's|^#?GRUB_BACKGROUND=.*|GRUB_BACKGROUND="/boot/grub/prasanna-bg.png"|' /etc/default/grub
        else
            echo 'GRUB_BACKGROUND="/boot/grub/prasanna-bg.png"' | run sudo tee -a /etc/default/grub >/dev/null
        fi
        grep -q '^GRUB_THEME=' /etc/default/grub && warn "GRUB_THEME is set, which hides GRUB_BACKGROUND — comment it out to see the wallpaper"
        log "GRUB background: wallpaper tinted with $ACCENT"
    else
        warn "No cached wallpaper yet — run ./install.sh theme first, then re-run: ./install.sh boot"
    fi
    run sudo grub-mkconfig -o /boot/grub/grub.cfg
fi
log "Boot look applied — reboot to see it"
