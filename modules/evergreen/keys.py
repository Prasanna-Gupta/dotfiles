#!/usr/bin/env python3
"""Give the Windows key (alone) and Meta+Space to the launcher, in the running session.

Editing kglobalshortcutsrc is not enough: Plasma keeps the shortcuts in memory and
writes its old ones back. Exits 1 when Plasma is not running.
"""
import sys

import dbus

META = 0x01000022               # Qt::Key_Meta, pressed and released by itself
META_SPACE = 0x10000000 | 0x20  # Qt::META + Qt::Key_Space
ALT_F1 = 0x08000000 | 0x01000030
STOCK = ["plasmashell", "activate application launcher", "plasmashell", "Activate Application Launcher"]
OURS = ["prasanna-launcher.desktop", "_launch", "Launcher", "Launcher"]


def keys(*codes):
    seqs = [dbus.Struct([dbus.Array([c, 0, 0, 0], signature="i")], signature="ai") for c in codes]
    return dbus.Array(seqs, signature="(ai)")


def main():
    try:
        obj = dbus.SessionBus().get_object("org.kde.kglobalaccel", "/kglobalaccel")
        accel = dbus.Interface(obj, "org.kde.KGlobalAccel")
        # Take the key from Plasma's own launcher first, two owners are refused
        accel.setForeignShortcutKeys(STOCK, keys(ALT_F1))
        accel.doRegister(OURS)
        accel.setForeignShortcutKeys(OURS, keys(META, META_SPACE))
        got = [int(s[0][0]) for s in accel.shortcutKeys(OURS)]
    except dbus.DBusException as e:
        sys.exit(f"Plasma's shortcut service did not answer: {e.get_dbus_message()}")
    if META not in got:
        sys.exit("The Windows key is still used by another shortcut")


if __name__ == "__main__":
    main()
