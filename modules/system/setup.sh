#!/usr/bin/env bash
# System tuning: zram swap, SSD trim, faster pacman, OOM protection, firewall.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
step "System tuning"
pkg_install "$DOTFILES/packages/system.txt"

# ── zram: compressed swap in RAM (much faster than disk swap) ────────────────
if [[ -f /etc/systemd/zram-generator.conf ]] && ! grep -q 'Prasanna OS' /etc/systemd/zram-generator.conf; then
    info "Existing /etc/systemd/zram-generator.conf kept as is"
else
    write_root /etc/systemd/zram-generator.conf <<'CONF'
# Prasanna OS — written by modules/system/setup.sh
[zram0]
zram-size = min(ram / 2, 8192)
compression-algorithm = zstd
swap-priority = 100
CONF
fi
# Kernel tuning recommended for zram (swap to RAM is cheap, so swap earlier)
write_root /etc/sysctl.d/99-prasanna-zram.conf <<'CONF'
# Prasanna OS — tuned for zram swap
vm.swappiness = 180
vm.page-cluster = 0
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
CONF
run sudo systemctl daemon-reload
run sudo systemctl start systemd-zram-setup@zram0.service || warn "zram starts on next boot"
run sudo sysctl -q -p /etc/sysctl.d/99-prasanna-zram.conf || warn "Kernel settings apply on next boot"
log "zram swap on"

# ── SSD trim weekly ──────────────────────────────────────────────────────────
run sudo systemctl enable --now fstrim.timer
log "Weekly SSD trim on"

# ── pacman: colour, parallel downloads, readable upgrade lists ──────────────
if grep -qE '^#?ParallelDownloads|^#Color|^#VerbosePkgLists' /etc/pacman.conf; then
    run sudo cp -a /etc/pacman.conf "/etc/pacman.conf.bak.$(date +%Y%m%d-%H%M%S)"
    run sudo sed -i -E \
        -e 's/^#Color$/Color/' \
        -e 's/^#VerbosePkgLists$/VerbosePkgLists/' \
        -e 's/^#?ParallelDownloads.*/ParallelDownloads = 10/' /etc/pacman.conf
fi
log "pacman: colour + 10 parallel downloads"

# ── systemd-oomd: kill the runaway app instead of freezing the desktop ──────
write_root /etc/systemd/system/user@.service.d/10-prasanna-oomd.conf <<'CONF'
# Prasanna OS — act on memory pressure inside your session
[Service]
ManagedOOMMemoryPressure=kill
ManagedOOMMemoryPressureLimit=50%
CONF
write_root /etc/systemd/system/-.slice.d/10-prasanna-oomd.conf <<'CONF'
# Prasanna OS — act when swap is nearly full
[Slice]
ManagedOOMSwap=kill
CONF
run sudo systemctl daemon-reload
run sudo systemctl enable --now systemd-oomd.service
log "systemd-oomd on"

# ── Firewall: block incoming by default, allow KDE Connect ───────────────────
# EndeavourOS ships firewalld; use it if present, otherwise set up ufw.
if pkg_installed firewalld; then
    run sudo systemctl enable --now firewalld.service
    run sudo firewall-cmd --permanent --add-service=kdeconnect >/dev/null
    run sudo firewall-cmd --reload >/dev/null
    log "firewalld on (KDE Connect allowed)"
else
    if ! pkg_installed ufw; then
        flags=(-S --needed); [[ "$ASSUME_YES" == true ]] && flags+=(--noconfirm)
        run yay "${flags[@]}" ufw
    fi
    run sudo ufw default deny incoming
    run sudo ufw default allow outgoing
    run sudo ufw allow 1714:1764/udp comment 'KDE Connect'
    run sudo ufw allow 1714:1764/tcp comment 'KDE Connect'
    run sudo ufw --force enable
    run sudo systemctl enable --now ufw.service
    log "ufw on (KDE Connect allowed)"
fi
info "Dev servers on localhost are unaffected. To share one on your LAN, open its port explicitly."
