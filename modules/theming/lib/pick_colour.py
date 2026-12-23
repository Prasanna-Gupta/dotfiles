#!/usr/bin/env python3
"""Which of a wallpaper's colours to use, and in which style: prints "NCOLOR VARIANT".

usage: pick_colour.py DETAILS_JSON   (written by kde-material-you-colors)

kde-material-you-colors lists a picture's candidate colours, but favours vivid ones
that may fill little of it. Take the best candidate from the colour family that covers
the most area: people see one green forest, not three separate greens.
Then the style (scheme_variant). Tonal Spot (5) gives every colour the same medium
strength, which lifts muted ones and dulls strong ones, so strong colours use
Fidelity (2). A picture without colour gets Neutral (4), not a made-up blue."""
import json
import sys

from materialyoucolor.hct import Hct
from PIL import Image

from papirus_color import oklch

TONAL_SPOT_CHROMA = 36
GREY = 0.03         # OKLCh chroma below this has no real hue
COLOURLESS = 0.03   # share of the picture that must have a hue
# Where each family ends, in OKLCh degrees: red, orange, yellow, green, teal, blue, purple, pink
FAMILIES = (40, 75, 110, 180, 225, 285, 325, 370)


def family(hue):
    hue = hue + 360 if hue < 10 else hue    # pink runs on past 360
    return next(i for i, end in enumerate(FAMILIES) if hue < end)


def pick(picture, candidates):
    """Index of the candidate to use, or None for a picture without colour."""
    with Image.open(picture) as im:
        im = im.convert("RGB").resize((128, max(1, im.height * 128 // im.width)))
    area = [0] * len(FAMILIES)
    for count, rgb in im.getcolors(im.width * im.height):
        _, chroma, hue = oklch("#%02x%02x%02x" % rgb)
        if chroma >= GREY:
            area[family(hue)] += count
    if sum(area) < COLOURLESS * im.width * im.height:
        return None
    families = [family(oklch(c)[2]) for c in candidates]
    return max(range(len(candidates)), key=lambda i: area[families[i]])     # on a tie, the first


details = json.load(open(sys.argv[1]))
best, wallpaper = details["best"], details["wallpaper"]
n = 0
if wallpaper["type"] in ("image", "screenshot"):
    n = pick(wallpaper["data"], best)
if n is None:
    print(0, 4)
else:
    chroma = Hct.from_int(0xFF000000 | int(best[n].lstrip("#"), 16)).chroma
    print(n, 2 if chroma > TONAL_SPOT_CHROMA else 5)
