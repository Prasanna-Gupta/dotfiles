#!/usr/bin/env bash
# OPTIONAL (./install.sh login): the login screen looks like the lock screen.
#   setup.sh        install
#   setup.sh undo   back to the login screen from before
#
# KDE's own login theme (Breeze) is built from the same parts as the lock screen: same
# clock, picture, password box and buttons. So this only picks that theme and hands it
# your darkened wallpaper, colours and font. No theme files are changed, and package
# updates keep both screens the same. SilentSDDM stays installed, just not in use.
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../lib/common.sh
source "$DOTFILES/lib/common.sh"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/prasanna"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
THEME=/usr/share/sddm/themes/breeze
USER_CONF="$THEME/theme.conf.user"
PICTURE_DIR=/var/lib/prasanna/login          # yours, so theming hook 02 needs no sudo
BACKUP=/var/lib/prasanna/login-backup
DROPIN=/etc/sddm.conf.d/zz-evergreen.conf
MAIN=/etc/sddm.conf                          # read last by SDDM, so it wins over the drop-in

# main_theme: the theme named in /etc/sddm.conf, if any
main_theme() { sudo sed -n '/^\[Theme\]/,/^\[/s/^Current=//p' "$MAIN" 2>/dev/null | head -1 || true; }
set_main_theme() { sudo sed -i "/^\[Theme\]/,/^\[/s|^Current=.*|Current=$1|" "$MAIN"; }

home="$(getent passwd sddm | cut -d: -f6 || true)"

if [[ "${1:-}" == undo ]]; then
    step "Login screen: undo"
    sudo test -d "$BACKUP" || { err "No backup in $BACKUP, so there is nothing to undo"; exit 1; }
    if sudo test -f "$BACKUP/main-theme" && [[ -n "$(main_theme)" ]]; then
        old="$(sudo cat "$BACKUP/main-theme")"
        [[ "$DRY_RUN" == true ]] || set_main_theme "$old"
    fi
    run sudo rm -f "$DROPIN"
    for f in theme.conf.user kdeglobals plasmarc; do
        dst="$home/.config/$f"; [[ "$f" != theme.conf.user ]] || dst="$USER_CONF"
        if sudo test -f "$BACKUP/$f"; then run sudo cp -a "$BACKUP/$f" "$dst"; else run sudo rm -f "$dst"; fi
    done
    run sudo rm -rf "$BACKUP" "$PICTURE_DIR"
    log "The old login screen is back"
    exit 0
fi

step "Login screen"
if [[ ! -f "$THEME/Main.qml" || -z "$home" ]] || ! have sddm-greeter-qt6; then
    err "This needs SDDM and KDE's login theme in $THEME (package plasma-desktop). Nothing was changed."; exit 1
fi
if [[ "$DRY_RUN" == true ]]; then
    info "Would test $THEME, then use it with your wallpaper, colours and font"
    exit 0
fi

# ── 1. Will it load? Runs the login screen without showing it ────────────────
out="$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 6 sddm-greeter-qt6 --test-mode --theme "$THEME" 2>&1)" && code=0 || code=$?
if (( code != 124 )) || grep -qiE 'unavailable|is not installed|fallback|cannot load' <<<"$out"; then
    err "KDE's login theme does not load here. Nothing was changed. It said:"
    tail -5 <<<"$out" >&2; exit 1
fi

# ── 2. Keep what is there now ────────────────────────────────────────────────
if ! sudo test -d "$BACKUP"; then
    sudo mkdir -p "$BACKUP"
    for f in "$USER_CONF" "$home/.config/kdeglobals" "$home/.config/plasmarc"; do
        ! sudo test -f "$f" || sudo cp -a "$f" "$BACKUP/"
    done
    [[ -z "$(main_theme)" ]] || main_theme | sudo tee "$BACKUP/main-theme" >/dev/null
fi

# ── 3. Picture: the lock screen's, refreshed by theming hook 02 ──────────────
if [[ ! -f "$STATE/lockscreen.jpg" ]]; then
    wp="$STATE/wallpaper"; [[ -f "$wp" ]] || wp="$DOTFILES/wallpapers/night-forest.png"
    mkdir -p "$STATE"
    python3 "$DOTFILES/modules/theming/lib/lock_image.py" "$wp" "$STATE/lockscreen.jpg"
fi
sudo install -d -m 755 -o "$USER" "$PICTURE_DIR"
install -m 644 "$STATE/lockscreen.jpg" "$PICTURE_DIR/background.jpg"
sudo tee "$USER_CONF" >/dev/null <<CONF
[General]
type=image
background=$PICTURE_DIR/background.jpg
showClock=true
CONF
sudo chmod 644 "$USER_CONF"

# ── 4. Colours and font. Only the look goes over, and no values that run commands ─
look="$(mktemp -d)"; trap 'rm -rf "$look"' EXIT
sudo install -d -m 755 -o sddm -g sddm "$home/.config"
for f in kdeglobals plasmarc; do
    [[ -f "$CONFIG/$f" ]] || continue
    awk '/^\[/ { keep = /^\[(General|KDE|Icons|Theme|Colors:|ColorEffects:)/ } keep && !/^[^=]*\[\$/' "$CONFIG/$f" >"$look/$f"
    sudo install -m 644 -o sddm -g sddm "$look/$f" "$home/.config/$f"
done
font="$(kreadconfig6 --file kdeglobals --group General --key font 2>/dev/null || true)"

# ── 5. Switch over ───────────────────────────────────────────────────────────
write_root "$DROPIN" <<CONF
# Written by modules/login/setup.sh. Undo: ./install.sh login-undo
[Theme]
Current=breeze
Font=${font:-Inter,10}
CONF
[[ -z "$(main_theme)" ]] || set_main_theme breeze
log "Login screen matches the lock screen. You will see it after you log out or restart."
echo "       Undo: ./install.sh login-undo"
