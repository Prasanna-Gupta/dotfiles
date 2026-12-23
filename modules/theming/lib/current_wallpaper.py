#!/usr/bin/env python3
"""Print the picture file of the current wallpaper (nothing if none was picked yet).

Asks Plasma, like kde-material-you-colors does: its settings file is saved a little
later. KDE's own wallpapers are folders (contents/images/1920x1080.jxl and so on),
so pick one picture from them. Exit 1 when the wallpaper's file cannot be found."""
import os
import re
import sys
from pathlib import Path
from urllib.parse import unquote

HOME = Path.home()
TYPES = {".jpg", ".jpeg", ".png", ".webp", ".avif", ".jxl"}


def monitor():
    try:
        text = (HOME / ".config/kde-material-you-colors/config.conf").read_text()
        return int(re.search(r"^monitor *= *(\d+)", text, re.M)[1])
    except (OSError, TypeError):
        return 0


def from_plasma():
    """What Plasma shows now, or "" when it cannot be asked."""
    try:
        import dbus
        shell = dbus.SessionBus().get_object("org.kde.plasmashell", "/PlasmaShell")
        conf = shell.wallpaper(dbus.UInt32(monitor()), dbus_interface="org.kde.PlasmaShell", timeout=5)
    except Exception:
        return ""
    return str(conf.get("Image", ""))


def from_file():
    try:
        text = (HOME / ".config/plasma-org.kde.plasma.desktop-appletsrc").read_text()
    except OSError:
        return ""
    found = re.search(r"^\[.*\[Wallpaper\]\[org\.kde\.image\]\[General\]\n(?:(?!\[).*\n)*?Image=(.+)", text, re.M) \
        or re.search(r"^Image=(.+)", text, re.M)
    return found[1].strip() if found else ""


def pictures(folder):
    return [f for f in folder.iterdir() if f.suffix.lower() in TYPES] if folder.is_dir() else []


def from_folder(folder):
    def size(f):
        m = re.match(r"(\d+)x(\d+)", f.name)
        w, h = (int(m[1]), int(m[2])) if m else (0, 0)
        return w > h, w * h
    # The desktop is always dark, so take the dark version when there is one
    for sub in ("contents/images_dark", "contents/images"):
        if found := pictures(folder / sub):
            return max(found, key=size)
    # Any other folder: the newest picture inside
    return max(pictures(folder), key=lambda f: f.stat().st_mtime, default=None)


wp = from_plasma() or from_file()
if not wp:
    sys.exit(0)
if wp.startswith("file://"):
    wp = unquote(wp[7:])
path = Path(os.path.expanduser(wp))
if path.is_dir():
    path = from_folder(path)
if not path or not path.is_file():
    sys.exit(f"Wallpaper not found: '{wp}'")
print(path)
