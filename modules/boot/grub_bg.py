#!/usr/bin/env python3
"""grub_bg.py WALLPAPER ACCENT_HEX OUT.png — 1920x1080, darkened, accent-tinted."""
import sys
from PIL import Image, ImageFilter, ImageOps

src, accent, out = sys.argv[1], sys.argv[2].lstrip("#"), sys.argv[3]
img = Image.open(src).convert("RGB")
img = ImageOps.fit(img, (1920, 1080), Image.LANCZOS)
img = img.filter(ImageFilter.GaussianBlur(6))
tint = Image.new("RGB", img.size, tuple(int(accent[i:i + 2], 16) for i in (0, 2, 4)))
img = Image.blend(img, tint, 0.15)
img = Image.blend(img, Image.new("RGB", img.size, (0, 0, 0)), 0.45)  # readable menu text
img.save(out, "PNG", optimize=True)
