#!/usr/bin/env python3
"""lock_image.py WALLPAPER OUT.jpg: the wallpaper at night, for the lock and logout screens.

Darker overall, darkest where the clock and the password box sit, so both stay
readable on any wallpaper. modules/boot/art/from_wallpaper.py uses night() too."""
import os
import sys

from PIL import Image, ImageChops, ImageEnhance, ImageOps


def night(src, size, level=1.0):
    w, h = size
    img = ImageOps.fit(Image.open(src).convert("RGB"), size, Image.LANCZOS)
    img = ImageEnhance.Color(img).enhance(1.05)
    # brightness by height: 0.42 at the top, 0.62 at the treeline, 0.38 at the bottom
    stops = [(0.0, 0.42), (0.30, 0.46), (0.62, 0.62), (1.0, 0.38)]
    column = Image.new("L", (1, h))
    for y in range(h):
        t = y / (h - 1)
        for (a, va), (b, vb) in zip(stops, stops[1:]):
            if t <= b:
                column.putpixel((0, y), round(255 * level * (va + (vb - va) * (t - a) / (b - a))))
                break
    # a slightly cool shade, or bright clouds turn muddy instead of moonlit
    shade = Image.merge("RGB", [column.point(lambda v, k=k: min(255, round(v * k))) for k in (0.80, 1.0, 1.06)])
    return ImageChops.multiply(img, shade.resize(size))


if __name__ == "__main__":
    out = sys.argv[2]
    night(sys.argv[1], (2560, 1440)).save(out + ".tmp", "JPEG", quality=92)
    os.replace(out + ".tmp", out)  # never leave a half-written picture for the lock screen
