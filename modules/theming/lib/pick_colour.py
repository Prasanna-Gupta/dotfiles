#!/usr/bin/env python3
"""Which of a wallpaper's colours to use, and in which style: prints "NCOLOR VARIANT".

usage: pick_colour.py DETAILS_JSON   (written by kde-material-you-colors)

kde-material-you-colors lists a picture's candidate colours, but favours vivid ones
that may fill little of it. Take the candidate whose hue covers the most area.
Then the style: Tonal Spot (5) gives every colour the same medium strength, which
lifts muted ones and dulls strong ones, so strong colours use Fidelity (2) instead."""
import json
import sys

from materialyoucolor.hct import Hct
from PIL import Image

from papirus_color import oklch

TONAL_SPOT_CHROMA = 36
SAME_HUE = 30       # degrees
GREY = 0.03         # OKLCh chroma below this has no real hue


def gap(a, b):
    return min(abs(a - b), 360 - abs(a - b))


def largest(picture, candidates):
    with Image.open(picture) as im:
        im = im.convert("RGB").resize((128, max(1, im.height * 128 // im.width)))
    hues = [oklch(c)[2] for c in candidates]
    area = [0] * len(candidates)
    for count, rgb in im.getcolors(im.width * im.height):
        _, chroma, hue = oklch("#%02x%02x%02x" % rgb)
        if chroma < GREY:
            continue
        near = min(range(len(hues)), key=lambda i: gap(hue, hues[i]))
        if gap(hue, hues[near]) < SAME_HUE:
            area[near] += count
    return area.index(max(area))    # on a tie, the first


details = json.load(open(sys.argv[1]))
best, wallpaper = details["best"], details["wallpaper"]
n = 0
if len(best) > 1 and wallpaper["type"] in ("image", "screenshot"):
    n = largest(wallpaper["data"], best)
chroma = Hct.from_int(0xFF000000 | int(best[n].lstrip("#"), 16)).chroma
print(n, 2 if chroma > TONAL_SPOT_CHROMA else 5)
