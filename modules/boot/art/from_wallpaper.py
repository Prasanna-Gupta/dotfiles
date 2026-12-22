#!/usr/bin/env python3
"""from_wallpaper.py WALLPAPER ACCENT GRUB_DIR PLYMOUTH_DIR

Boot art for any wallpaper: a dark copy behind the boot menu and the splash,
and the menu highlight in the wallpaper's accent."""
import colorsys
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../theming/lib"))
from lock_image import night  # noqa: E402

wallpaper, accent, grub, plymouth = sys.argv[1:5]


def lum(c):
    f = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in (x / 255 for x in c)]
    return 0.2126 * f[0] + 0.7152 * f[1] + 0.0722 * f[2]


# Same hue, dark enough for white text on it (contrast 4.5)
rgb = tuple(int(accent.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
h, l, s = colorsys.rgb_to_hls(*(v / 255 for v in rgb))
while 1.05 / (lum(rgb) + 0.05) < 4.6 and l > 0.02:
    l -= 0.01
    rgb = tuple(round(v * 255) for v in colorsys.hls_to_rgb(h, l, s))

# A shade darker than the lock screen picture: the login screen dims that one further,
# so this lands close to it and nothing jumps on the way in
scene = night(wallpaper, (1920, 1080), 0.75)
scene.save(f"{grub}/background.png")
scene.save(f"{plymouth}/backdrop.png")


def slices(name, r, stroke=None):
    """nine-slice box in the accent, as in grubassets.py"""
    k, n = 4, r * 2 + 8
    box = [0, 0, n * k - 1, n * k - 1]
    im = Image.new("RGBA", (n * k, n * k), (*rgb, 0))
    ImageDraw.Draw(im).rounded_rectangle(box, r * k, fill=(*rgb, 255))
    if stroke:
        line = Image.new("RGBA", im.size, (*stroke[:3], 0))
        ImageDraw.Draw(line).rounded_rectangle(box, r * k, outline=stroke, width=k)
        im = Image.alpha_composite(im, line)
    im = im.resize((n, n), Image.LANCZOS)
    cuts = {"": (r, n - r)}
    for yk, (y0, y1) in {**cuts, "n": (0, r), "s": (n - r, n)}.items():
        for xk, (x0, x1) in {**cuts, "w": (0, r), "e": (n - r, n)}.items():
            im.crop((x0, y0, x1, y1)).save(f"{grub}/{name}_{(yk + xk) or 'c'}.png")


slices("item", 16, (243, 233, 198, 102))
