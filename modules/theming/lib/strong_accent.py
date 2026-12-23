#!/usr/bin/env python3
"""strong_accent.py COLORS_JSON SEED: use the wallpaper's own colour as the accent.

matugen's accent is always medium dark (tone 40), which turns orange and yellow into
brown. Keep the picture's colour instead, only limited so it is neither too dark for
the dark desktop nor too bright to put text on. Also writes the text colour for it."""
import json
import os
import sys

from materialyoucolor.hct import Hct

path, seed = sys.argv[1:]
src = Hct.from_int(0xFF000000 | int(seed.lstrip("#"), 16))
accent = Hct.from_hct(src.hue, src.chroma, min(max(src.tone, 40), 75))
colors = json.load(open(path))
colors["accent"] = "#%06x" % (accent.to_int() & 0xFFFFFF)
colors["on_accent"] = "#ffffff" if accent.tone < 60 else colors["surface"]
with open(path + ".new", "w") as f:
    json.dump(colors, f, indent=2)
os.replace(path + ".new", path)
print("Accent from the wallpaper itself:", colors["accent"])
