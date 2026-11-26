#!/usr/bin/env bash
# NVIDIA on Wayland: no black screen after sleep, hardware video decode, Dynamic Boost.
# Skips itself on machines without the NVIDIA driver.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
step "NVIDIA"

if ! pkg_installed nvidia-utils; then
    warn "nvidia-utils not installed — skipping"
    exit 0
fi
pkg_install "$DOTFILES/packages/nvidia.txt"

# fbdev=1: proper framebuffer console + smoother VT switching on Wayland.
# PreserveVideoMemoryAllocations: keep VRAM across suspend, so Plasma doesn't
# come back with a black or corrupted screen (needs the nvidia-suspend units).
write_root /etc/modprobe.d/prasanna-nvidia.conf <<'CONF'
# Prasanna OS — written by modules/nvidia/setup.sh
options nvidia_drm modeset=1 fbdev=1
options nvidia NVreg_PreserveVideoMemoryAllocations=1 NVreg_TemporaryFilePath=/var/tmp
CONF

for u in nvidia-suspend nvidia-resume nvidia-hibernate; do
    systemctl list-unit-files "$u.service" &>/dev/null && run sudo systemctl enable "$u.service"
done
# Dynamic Boost (shifts power between CPU and GPU under load) — RTX 30/40 laptops
if systemctl list-unit-files nvidia-powerd.service &>/dev/null; then
    run sudo systemctl enable --now nvidia-powerd.service || warn "nvidia-powerd failed to start (GPU may not support Dynamic Boost)"
fi
log "Suspend/resume services enabled"

# Video decode: in Hybrid mode the AMD iGPU decodes (no dGPU wake-ups, better battery).
# Only point VA-API at NVIDIA when the NVIDIA GPU drives the display (MUX / dGPU mode).
envf="$HOME/.config/environment.d/90-prasanna-nvidia.conf"
mode="$(supergfxctl -g 2>/dev/null || echo unknown)"
if [[ "$mode" == AsusMuxDgpu ]]; then
    run mkdir -p "$(dirname "$envf")"
    if [[ "$DRY_RUN" != true ]]; then
        printf '# Prasanna OS — dGPU mode: decode video on NVIDIA\nLIBVA_DRIVER_NAME=nvidia\nNVD_BACKEND=direct\n' >"$envf"
    fi
    log "VA-API → NVIDIA (dGPU mode)"
else
    [[ -f "$envf" ]] && run rm -f "$envf"
    info "GPU mode '$mode': video decode stays on the iGPU. Re-run this module after switching to dGPU mode."
fi

rebuild_initramfs
log "NVIDIA tuned — reboot once for the module options to apply"
