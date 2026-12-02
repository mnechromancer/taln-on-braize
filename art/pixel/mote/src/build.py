# Pixini. Builds game/art/sprites/mote.png: the Investiture mote (pickup), 4 frames of 8x8 at 7 fps, looping.
#
# A faceted shard, not a blob: a pointed gem with a sky-black outline (the same black the 3D render outlines its
# silhouettes with), an Honor-lit face and a darker well_glow face. The bright band where the two faces meet slides
# across the gem frame by frame, so the shard seems to turn and a glint runs over its facets: sub-pixel animation,
# because the outline never moves, only the colours inside it.
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import Frame, write_sheet, preview  # noqa: E402

# One letter per pixel. k = sky (outline), H = honor (lit facet), W = well_glow (shaded facet), . = transparent.
KEY = {"k": "sky", "H": "honor", "W": "well_glow", ".": None}

# The silhouette is a kite: a short crown on top, a long point below, so it reads as a shard rather than a round gem.
# It stays still in every frame (a still outline is what lets the eye see the inside turn). The crown (rows 1-2) is
# always lit, so Honor stays the colour you see; a two-pixel dark band rolls across the lower facets, left to right.
# Frame 0: the dark band on the left facets.
# Frame 1: it has rolled to the centre: a one-pixel crease down the middle, the facet edge seen square on.
# Frame 2: it is on the right facets.
# Frame 3: the glint: no dark band, and the four outline tips flip to Honor for one frame, a small + sparkle.
FRAMES = [
    [
        "...k....",
        "..kHk...",
        ".kHHHk..",
        "kWWHHHk.",
        ".kWHHk..",
        ".kWHHk..",
        "..kHk...",
        "...k....",
    ],
    [
        "...k....",
        "..kHk...",
        ".kHHHk..",
        "kHHWHHk.",
        ".kHWHk..",
        ".kHWHk..",
        "..kWk...",
        "...k....",
    ],
    [
        "...k....",
        "..kHk...",
        ".kHHHk..",
        "kHHHWWk.",
        ".kHHWk..",
        ".kHHWk..",
        "..kHk...",
        "...k....",
    ],
    [
        "...H....",
        "..kHk...",
        ".kHHHk..",
        "HHHHHHH.",
        ".kHHHk..",
        ".kHHHk..",
        "..kHk...",
        "...H....",
    ],
]


def from_map(rows):
    f = Frame(8, 8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            f.put(x, y, KEY[ch])
    return f


frames = [from_map(rows) for rows in FRAMES]
write_sheet("mote", frames, fps=7, loop=True)
preview("mote", frames, background="ground_base")  # judged where it lives: over ash ground
