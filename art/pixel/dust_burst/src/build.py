# Pixini. Builds game/art/sprites/dust_burst.png: Stoneward's ground-slam dust (Settle's cast), 8 frames of 48x32 at
# 14 fps, played once. A billboard: the game stands it on the ground by its bottom-centre; the bottom row is the ground.
#
# Stoneward is slam, crack, settle: angular, faceted, grid-aligned, always on the ground. So the dust is not round puffs
# but a crown of angular spikes, shoved outward from the slam and leaning away from it, shaded like little pyramids lit
# by Taln at the centre (the face towards him lit, the face away in shadow). A few faceted ochre chips are thrown up,
# tumble, and land. Then the spikes lose their light a step at a time (bone, then ground_mid) and sink into the floor.
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import Frame, write_sheet, preview  # noqa: E402

W, H = 48, 32
GROUND = H - 1          # the bottom row is the ground line
CX = 24                 # the slam's centre: the boundary between columns 23 and 24, so left and right mirror exactly

# Each frame's spikes, for the right-hand side (mirrored for the left, with small changes so it isn't a perfect copy).
# A spike is (base from, base to, tip x, height, cut): distances from the centre in pixels; `cut` flattens its top
# (rows above it are dropped), which is how a spike "settles". Spikes overlap into one mass with a sawtooth top.
# light: 2 = bone edge, ground_mid face, ground_base shade; 1 = ground_mid face and ground_base shade;
# 0 = ground_base only, the floor's own colour: settled.
KEYS = [
    # 0, impact: a low wedge hugging the ground, the first spike just breaking out at its end.
    dict(light=2, spikes=[(0, 14, 10, 3, None), (8, 15, 15, 7, None)]),
    # 1, burst: the crown shoots out and up.
    dict(light=2, spikes=[(0, 10, 8, 4, None), (5, 15, 14, 12, None), (11, 19, 19, 8, None)]),
    # 2, peak: tallest and widest, leaning outward.
    dict(light=2, spikes=[(0, 8, 6, 4, None), (5, 17, 16, 18, None), (12, 22, 22, 11, None), (2, 12, 11, 7, None)]),
    # 3, hang: the tops shear flat (Stoneward breaks along straight lines), the mass still lit.
    dict(light=2, spikes=[(6, 18, 17, 18, 13), (13, 23, 23, 11, 9), (2, 12, 11, 7, 6)]),
    # 4, slump: lower, wider, the bone light gone.
    dict(light=1, spikes=[(7, 19, 18, 14, 8), (14, 23, 23, 9, 6), (3, 12, 11, 6, 4)]),
    # 5, settle: low blocks.
    dict(light=1, spikes=[(8, 20, 19, 10, 4), (15, 23, 23, 6, 3), (4, 12, 11, 4, 2)]),
    # 6, settle: low ledges the colour of the floor.
    dict(light=0, spikes=[(10, 21, 20, 6, 2), (5, 11, 10, 2, 1)]),
    # 7, gone: one last ledge a pixel high; after this frame the floor is bare.
    dict(light=0, spikes=[(13, 20, 20, 2, 1)]),
]

# Chips: (start x from centre, pixels per frame sideways, launch speed up, gravity, which frame it leaves, size).
# Each flies like a thrown stone (up fast, slowing, falling) snapped to whole pixels; all are down by the last frame.
CHIPS = [
    (1, 2.0, 11.2, 4.48, 0, "big"),     # up 14, lands at frame 5
    (-1, -2.6, 10.0, 5.0, 0, "small"),  # up 10, lands at frame 4
    (2, 4.0, 8.0, 5.33, 1, "small"),    # up 6, lands at frame 4
    (-2, -1.5, 12.0, 4.0, 1, "big"),    # up 18, lands at frame 7
    (0, 1.0, 8.0, 4.0, 2, "small"),     # up 8, lands at frame 6
]
# Tumble poses, swapped every frame so the chip seems to turn: the lit facet (L = stoneward_light) jumps to another
# corner; D = stoneward_dark is the facets in shade. Once it lands it stops catching light: all stoneward_dark, then
# ground_base two frames later, so the chips settle into the floor with the dust.
TUMBLE = {
    "small": [["LD", "DD"], ["DD", "LD"]],
    "big": [["LLD", "DDD"], [".LD", "LDD"]],
}
CHIP_KEY = {"L": "stoneward_light", "D": "stoneward_dark", ".": None}


def spike(f, side, x0, x1, xt, h, cut, light):
    """One faceted dust spike on one side. Row by row from the ground up, its span narrows from the base [x0, x1]
    towards the tip at xt, so its edges are straight lines with even steps (clean jaggies, no wobble). A ridge runs
    from 70% across the base up to the tip: inside it is the long face turned to Taln (lit), outside the short face
    turned away (shade)."""
    top = h if cut is None else min(h, cut)
    ridge0 = x0 + (x1 - x0) * 0.7
    for r in range(top):
        k = r / h
        a = round(x0 + (xt - x0) * k)
        b = round(x1 + (xt - x1) * k)
        ridge = round(ridge0 + (xt - ridge0) * k)
        for d in range(a, b + 1):
            if light == 0 or d > ridge:
                role = "ground_base"
            elif light == 2 and (d == a or r == top - 1):
                role = "bone"            # the edge facing Taln, and a sheared top, catch his light
            else:
                role = "ground_mid"
            x = CX + d if side > 0 else CX - 1 - d
            f.put(x, GROUND - r, role)


def chip_at(f, t, sx, vx, vy, g, t0, size):
    if t < t0:
        return
    s = t - t0
    landed = s >= 2 * vy / g
    if landed:
        s = 2 * vy / g               # where it came down; it stays there
    up = max(0.0, vy * s - g * s * s / 2)
    x = CX + round(sx + vx * s)
    y = GROUND - round(up) - 1       # two rows tall; at rest its bottom row sits on the ground line
    pose = TUMBLE[size][t % 2]
    # Landed: two frames of dark ochre, then the dust settles over it and it takes the floor's colour.
    rest = "ground_base" if landed and t - (t0 + 2 * vy / g) >= 2 else "stoneward_dark"
    for dy, row in enumerate(pose):
        for dx, ch in enumerate(row):
            if CHIP_KEY[ch]:
                f.put(x + dx, y + dy, rest if landed else CHIP_KEY[ch])


frames = []
for t, key in enumerate(KEYS):
    f = Frame(W, H)
    for side in (1, -1):
        for i, (x0, x1, xt, h, cut) in enumerate(key["spikes"]):
            # The left side is the right side mirrored, but each spike is one pixel shorter or longer by turns, so the
            # burst is ordered without being a stamp.
            dh = 0 if side > 0 else (-1 if i % 2 == 0 else 1)
            hh = max(1, h + dh) if h > 2 else h
            spike(f, side, x0, x1, xt, hh, cut if cut is None else max(1, cut + min(dh, 0)), key["light"])
    for c in CHIPS:
        chip_at(f, t, *c)
    frames.append(f)

write_sheet("dust_burst", frames, fps=14, loop=False)
preview("dust_burst", frames, scale=6, background="ground_base")
