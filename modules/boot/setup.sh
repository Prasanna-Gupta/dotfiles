#!/usr/bin/env bash
# OPTIONAL (./install.sh boot): boot menu and boot splash made from your wallpaper.
#   GRUB       theme with icons, plus "last working setup" to fall back on
#   Plymouth   your wallpaper, darkened, with a progress bar
#   Logout     "Restart into Windows / BIOS settings" buttons (evergreen look)
#
# Built not to leave you with a laptop that won't start:
#   - the kernel and boot image you are running now are kept, with their own menu entry
#   - the new boot image and the new menu are made beside the old ones, checked,
#     and only then swapped in
#   - the EFI partition is never touched (no grub-install), so Windows and
#     BitLocker see no change
# Undo: ./install.sh boot-undo
#
# Afterwards both follow the wallpaper by themselves (modules/boot/auto).
# ./install.sh boot-wallpaper runs this with --wallpaper: it sets that up on an older
# install and updates the pictures right away. The menu entries stay as they are.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
B="$DOTFILES/modules/boot"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna"
BACKUP=/var/lib/prasanna/boot-backup
SAFE=/boot/evergreen-safe
THEME=/usr/share/plymouth/themes/evergreen
PICTURES=/var/lib/prasanna/boot-pictures
DROPIN=/etc/mkinitcpio.conf.d/zz-evergreen-plymouth.conf
GRUB_CFG=/boot/grub/grub.cfg

ART_ONLY=false; [[ "${1:-}" != --wallpaper ]] || ART_ONLY=true

if $ART_ONLY; then step "Boot screens: match the wallpaper"; else step "Boot look (GRUB + Plymouth)"; fi
if $ART_ONLY && [[ ! -d /boot/grub/themes/evergreen || ! -d "$THEME" ]]; then
    err "The boot look is not installed yet. Run ./install.sh boot"; exit 1
fi
if [[ ! -f /etc/default/grub || ! -d /boot/grub ]]; then
    err "GRUB not found. This module only supports GRUB."; exit 1
fi
kver="$(uname -r)"
[[ -f "/usr/lib/modules/$kver/pkgbase" ]] || { err "The kernel was updated since you started. Restart once, then run this again."; exit 1; }
base="$(<"/usr/lib/modules/$kver/pkgbase")"
kernel="/boot/vmlinuz-$base"; image="/boot/initramfs-$base.img"
sudo test -f "$kernel" -a -f "$image" || { err "Expected $kernel and $image"; exit 1; }
if (( $(df --output=avail -m /boot | tail -1) < 1024 )); then err "Less than 1 GB free on /boot"; exit 1; fi
$ART_ONLY || pkg_install "$DOTFILES/packages/boot.txt"
if [[ "$DRY_RUN" == true ]]; then
    info "Would keep $kernel and $image in $SAFE, install both themes, rebuild and check $image, then rewrite $GRUB_CFG"
    exit 0
fi

# ── Automatic updates: a system service that only takes pictures from you ─────
# Its script is a root-owned copy, so a program in your account cannot change what runs.
automatic() {
    sudo install -D -m 755 -o root -g root "$B/auto/evergreen-boot-pictures" /usr/local/bin/evergreen-boot-pictures
    for u in service path timer; do
        sudo install -m 644 -o root -g root "$B/auto/evergreen-boot-pictures.$u" "/etc/systemd/system/evergreen-boot-pictures.$u"
    done
    sudo install -d -m 755 -o root -g root /var/lib/prasanna
    sudo install -d -m 755 -o "$USER" "$PICTURES"
    STATE_DIR="$STATE" bash "$DOTFILES/modules/theming/hooks/09-boot.sh"
    sudo systemctl daemon-reload
}
watch() { sudo systemctl enable --now evergreen-boot-pictures.path evergreen-boot-pictures.timer; }
if $ART_ONLY; then
    automatic
    info "Building the new boot image beside the old one (about a minute)"
    sudo /usr/local/bin/evergreen-boot-pictures --now || { err "The boot screens were not updated. The old ones are still in place."; exit 1; }
    watch
    log "Boot menu and splash match your wallpaper. From now on they follow it without a password."
    exit 0
fi

# ── Pictures: a dark copy of the wallpaper, and its accent for the chosen entry ─
art="$(mktemp -d)"; trap 'rm -rf "$art"' EXIT
cp -R "$B/grub" "$B/plymouth" "$art/"      # holds the Night forest pictures already
wp="$STATE/wallpaper"; [[ -f "$wp" ]] || wp="$DOTFILES/wallpapers/night-forest.png"
ACCENT="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["accent"])' "$STATE/colors.json" 2>/dev/null || true)"
if [[ -z "$ACCENT" ]] || ! python3 "$B/art/from_wallpaper.py" "$wp" "$ACCENT" "$art/grub" "$art/plymouth"; then
    warn "No wallpaper colours yet, so the boot screens show Night forest"
    rm -rf "$art/grub" "$art/plymouth"; cp -R "$B/grub" "$B/plymouth" "$art/"
fi

# ── 1. Keep what works now ───────────────────────────────────────────────────
if ! sudo test -d "$BACKUP"; then
    sudo mkdir -p "$BACKUP"
    for f in /etc/default/grub "$GRUB_CFG" /etc/plymouth/plymouthd.conf; do
        ! sudo test -f "$f" || sudo cp -a "$f" "$BACKUP/"
    done
    log "Old settings saved in $BACKUP"
fi
# Copies the running kernel, its boot image and its options to $SAFE. A timer repeats
# this three minutes into the first start after a kernel update, once that has worked.
sudo install -D -m 755 "$B/safe/evergreen-keep-working" /usr/local/bin/evergreen-keep-working
sudo /usr/local/bin/evergreen-keep-working || { err "Could not keep the working setup. Nothing else was changed."; exit 1; }
for u in evergreen-keep-working.service evergreen-keep-working.timer; do sudo install -m 644 "$B/safe/$u" "/etc/systemd/system/$u"; done
sudo systemctl daemon-reload
sudo systemctl enable evergreen-keep-working.timer
log "Working setup kept in $SAFE ($kver)"

# ── 2. Boot splash ───────────────────────────────────────────────────────────
sudo rm -rf "$THEME.old"
! sudo test -d "$THEME" || sudo mv "$THEME" "$THEME.old"
sudo mkdir -p "$THEME"
sudo install -m 644 "$art"/plymouth/* "$THEME/"
# UseSimpledrm: draw on the firmware's screen right away instead of waiting for NVIDIA
write_root /etc/plymouth/plymouthd.conf <<'CONF'
# Written by modules/boot/setup.sh
[Daemon]
Theme=evergreen
ShowDelay=0
UseSimpledrm=1
CONF

undo_splash() {
    if sudo test -d "$THEME.old"; then sudo rm -rf "$THEME"; sudo mv "$THEME.old" "$THEME"; fi
    sudo rm -f "$DROPIN"
    if sudo test -f "$BACKUP/plymouthd.conf"; then sudo cp "$BACKUP/plymouthd.conf" /etc/plymouth/plymouthd.conf; else sudo rm -f /etc/plymouth/plymouthd.conf; fi
}
new="$image.evergreen-new"
if have mkinitcpio && [[ -f "/etc/mkinitcpio.d/$base.preset" ]]; then
    # EndeavourOS may have dracut as well. mkinitcpio runs last on updates, so its
    # image is the one that boots; dracut's fallback image stays as a second net.
    write_root "$DROPIN" <<'CONF'
# evergreen: start the boot splash right after systemd (or udev), whatever HOOKS holds
_hooks=()
for _h in "${HOOKS[@]}"; do
    [[ "$_h" == plymouth ]] && continue
    _hooks+=("$_h")
    [[ "$_h" == systemd || "$_h" == udev ]] && _hooks+=(plymouth)
done
HOOKS=("${_hooks[@]}")
unset _hooks _h
CONF
    info "Building the new boot image beside the old one (about a minute)"
    if ! sudo mkinitcpio -k "$kver" -g "$new"; then
        sudo rm -f "$new"; undo_splash
        err "The new boot image failed to build. The old one is still in place."; exit 1
    fi
    files="$(sudo lsinitcpio "$new")"
elif have dracut; then
    write_root /etc/dracut.conf.d/prasanna-plymouth.conf <<<'add_dracutmodules+=" plymouth "'
    info "Building the new boot image beside the old one (about a minute)"
    if ! sudo dracut --force --kver "$kver" "$new"; then
        sudo rm -f "$new" /etc/dracut.conf.d/prasanna-plymouth.conf; undo_splash
        err "The new boot image failed to build. The old one is still in place."; exit 1
    fi
    files="$(sudo lsinitrd "$new")"
else
    undo_splash; err "No mkinitcpio or dracut found"; exit 1
fi
ok=true
for need in plymouth/themes/evergreen/evergreen.script plymouth/themes/evergreen/entry.png plymouth/script.so plymouthd; do
    grep -q "$need" <<<"$files" || { err "Missing in the new boot image: $need"; ok=false; }
done
old_size="$(sudo stat -c %s "$SAFE/initramfs.img")"; new_size="$(sudo stat -c %s "$new")"
(( new_size * 100 >= old_size * 85 )) || { err "The new boot image is much smaller than the old one"; ok=false; }
if [[ "$ok" != true ]]; then
    sudo rm -f "$new"; undo_splash
    err "The new boot image did not pass the checks. The old one is still in place."; exit 1
fi
sudo mv "$new" "$image"
sudo rm -rf "$THEME.old"
log "Boot splash is in the boot image"

# ── 3. Boot menu ─────────────────────────────────────────────────────────────
sudo rm -rf /boot/grub/themes/evergreen.new
sudo mkdir -p /boot/grub/themes/evergreen.new
sudo cp -R "$art/grub/." /boot/grub/themes/evergreen.new/
sudo rm -rf /boot/grub/themes/evergreen
sudo mv /boot/grub/themes/evergreen.new /boot/grub/themes/evergreen
sudo install -m 755 "$B/safe/42_evergreen_safe" /etc/grub.d/42_evergreen_safe

before="$(mktemp)"; cat /etc/default/grub >"$before"
grub_key() {
    if grep -qE "^#?[[:space:]]*$1=" /etc/default/grub; then
        sudo sed -i -E "0,/^#?[[:space:]]*$1=.*/s||$1=$2|" /etc/default/grub
    else
        echo "$1=$2" | sudo tee -a /etc/default/grub >/dev/null
    fi
}
grub_key GRUB_THEME '"/boot/grub/themes/evergreen/theme.txt"'
grub_key GRUB_GFXMODE '1920x1080x32,auto'
grub_key GRUB_GFXPAYLOAD_LINUX keep
for w in splash quiet; do
    grep -qE "^GRUB_CMDLINE_LINUX_DEFAULT=.*\b$w\b" /etc/default/grub || \
        sudo sed -i -E "s/^(GRUB_CMDLINE_LINUX_DEFAULT=[\"'])/\1$w /" /etc/default/grub
done

# Windows is listed twice if EndeavourOS's own entry and os-prober both add it. Keep
# the first alone, but only if it points at the Windows loader that is really there.
if [[ -x /etc/grub.d/45_eos_windows ]] && sudo test -f /boot/efi/EFI/Microsoft/Boot/bootmgfw.efi; then
    esp="$(findmnt -no UUID /boot/efi || true)"
    own="$(sudo /etc/grub.d/45_eos_windows 2>/dev/null || true)"
    if [[ -n "$esp" ]] && grep -qi "$esp" <<<"$own" && grep -qi 'bootmgfw.efi' <<<"$own"; then
        grub_key GRUB_DISABLE_OS_PROBER true
        log "One Windows entry instead of two"
    fi
fi

count() { sudo grep -cE "$2" "$1" || true; }
ok=true
sudo grub-mkconfig -o "$GRUB_CFG.evergreen" || ok=false
if $ok; then
    # GRUB gives these two no class, so they would have no icon
    sudo sed -i -E "s/^([[:space:]]*menuentry .*)(\\\$menuentry_id_option 'uefi-firmware')/\\1--class efi \\2/; s/^([[:space:]]*submenu '[^']*') /\\1 --class submenu /" "$GRUB_CFG.evergreen"
    sudo grub-script-check "$GRUB_CFG.evergreen" || ok=false
    sudo grep -q "linux.*/vmlinuz-$base " "$GRUB_CFG.evergreen" || { err "No entry for $base"; ok=false; }
    sudo grep -q "evergreen-safe" "$GRUB_CFG.evergreen" || { err "No 'last working setup' entry"; ok=false; }
    if (( $(count "$GRUB_CFG" 'menuentry .*[Ww]indows') > 0 && $(count "$GRUB_CFG.evergreen" 'menuentry .*[Ww]indows') == 0 )); then
        err "Windows is missing from the new menu"; ok=false
    fi
fi
if ! $ok; then
    sudo install -m 644 "$before" /etc/default/grub
    sudo rm -f "$GRUB_CFG.evergreen" /etc/grub.d/42_evergreen_safe "$before"
    err "The new boot menu did not pass the checks. The old menu is still in place."; exit 1
fi
sudo mv "$GRUB_CFG.evergreen" "$GRUB_CFG"; rm -f "$before"
log "Boot menu installed"

# ── 4. Follow the wallpaper from now on ──────────────────────────────────────
if automatic; then
    # The pictures were built in just now
    ! [[ -f "$PICTURES/ready" ]] || sudo install -m 644 "$PICTURES/ready" "$PICTURES.done"
    watch
else
    warn "The boot screens will not follow the wallpaper. Try: ./install.sh boot-wallpaper"
fi

# ── 5. "Restart into ..." on the logout screen ───────────────────────────────
sudo install -m 755 -o root -g root "$B/next-boot/evergreen-next-boot" /usr/local/bin/evergreen-next-boot
rules="$(mktemp)"
{
    echo "# Written by modules/boot/setup.sh: choose the entry for the next restart, nothing else"
    for t in windows firmware; do echo "$USER ALL=(root) NOPASSWD: /usr/local/bin/evergreen-next-boot $t"; done
} >"$rules"
if visudo -cqf "$rules"; then
    sudo install -m 440 -o root -g root "$rules" /etc/sudoers.d/evergreen-next-boot
    mkdir -p "$HOME/.config/systemd/user" "$STATE"
    install -m 644 "$B/next-boot/evergreen-next-boot@.service" "$HOME/.config/systemd/user/evergreen-next-boot@.service"
    systemctl --user daemon-reload || true
    entries=
    while read -r t; do
        case "$t" in
            windows)  entries+='{ target: "windows", label: "Restart into Windows" }, ' ;;
            firmware) entries+='{ target: "firmware", label: "Restart into BIOS settings" }, ' ;;
        esac
    done < <(sudo /usr/local/bin/evergreen-next-boot --list)
    if [[ -n "$entries" ]]; then
        sed "s#/\*ENTRIES\*/#${entries%, }#" "$B/next-boot/NextBoot.qml" >"$STATE/NextBoot.qml"
        log "Logout screen can restart into: $(sudo /usr/local/bin/evergreen-next-boot --list | xargs)"
    fi
else
    warn "sudo rule not valid, so the logout screen gets no extra restart buttons"
fi
rm -f "$rules"

log "Done. Restart to see it. If anything looks wrong, pick 'EndeavourOS, last working setup' in the boot menu,"
echo "       then run: ./install.sh boot-undo"
