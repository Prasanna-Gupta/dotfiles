#!/usr/bin/env python3
"""Crop the wallpaper to the launcher's header shape (2x, for sharp scaling).

Usage: launcher_header.py <wallpaper> <out.png>
"""
import sys

from PIL import Image, ImageOps

SIZE = (960, 450)

if len(sys.argv) != 3:
    sys.exit("usage: launcher_header.py <wallpaper> <out.png>")
with Image.open(sys.argv[1]) as im:
    ImageOps.fit(im.convert("RGB"), SIZE, Image.LANCZOS).save(sys.argv[2])
