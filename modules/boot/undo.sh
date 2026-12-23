#!/usr/bin/env bash
# ./install.sh boot-undo: back to the boot menu and splash from before ./install.sh boot
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
BACKUP=/var/lib/prasanna/boot-backup
step "Boot look: undo"
sudo test -f "$BACKUP/grub" || { err "No backup in $BACKUP, so there is nothing to undo"; exit 1; }
run sudo cp -a "$BACKUP/grub" /etc/default/grub
run sudo systemctl disable --now evergreen-keep-working.timer || true
run sudo systemctl disable --now evergreen-boot-pictures.path evergreen-boot-pictures.timer || true
run sudo rm -rf /etc/systemd/system/evergreen-boot-pictures.{service,path,timer} /usr/local/bin/evergreen-boot-pictures \
    /var/lib/prasanna/boot-pictures /var/lib/prasanna/boot-pictures.done
run sudo rm -f /etc/systemd/system/evergreen-keep-working.service /etc/systemd/system/evergreen-keep-working.timer \
    /usr/local/bin/evergreen-keep-working /etc/mkinitcpio.conf.d/zz-evergreen-plymouth.conf /etc/grub.d/42_evergreen_safe \
    /etc/sudoers.d/evergreen-next-boot /usr/local/bin/evergreen-next-boot
run rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/prasanna/"{NextBoot.qml,boot-wallpaper,boot-wallpaper-told} "$HOME/.config/systemd/user/evergreen-next-boot@.service"
if sudo test -f "$BACKUP/plymouthd.conf"; then
    run sudo cp -a "$BACKUP/plymouthd.conf" /etc/plymouth/plymouthd.conf
else
    run sudo rm -f /etc/plymouth/plymouthd.conf
fi
for f in /usr/lib/modules/*/pkgbase; do
    base="$(<"$f")"; kver="$(basename "$(dirname "$f")")"
    if have mkinitcpio && [[ -f "/etc/mkinitcpio.d/$base.preset" ]]; then
        run sudo mkinitcpio -k "$kver" -g "/boot/initramfs-$base.img"
    elif have dracut; then
        run sudo dracut --force --kver "$kver" "/boot/initramfs-$base.img"
    fi
done
run sudo grub-mkconfig -o /boot/grub/grub.cfg
log "The old boot menu and splash are back. The copy in /boot/evergreen-safe is kept; delete it when you like."
