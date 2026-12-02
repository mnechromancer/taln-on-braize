# Pixini. Builds game/art/sprites/well_pool.png: a Well pool, a top-down ground decal, 1 frame of 120x120 (radius 3 m
# at 0.05 m a texel). Environment roles only: it is the base light of Braize, never a signal.
#
# Investiture pooled in seams and fractures, lit from below, cold and dim. A small nonagonal pit holds the pooled light
# (brightest at its bottom: a bone heart in a well_glow pool, a sky-black lip). Nine cracks fan out from it (the Nine),
# each a glowing seam with a black shadow along one side for depth. The light falls off along each crack in hard steps,
# as the render's light does: glowing seam, thin glow, unlit black seam, then a ground_base tip that fades into the
# floor. Short branches and broken concentric seams (the way struck stone fractures) make it a pool, not a starburst.
# Everything between the cracks is transparent, so the ground shows through.
import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import Frame, write_sheet, preview  # noqa: E402

SIZE = 120
C = SIZE / 2
SIDES = 9
SPIN = -math.pi / 2
rng = random.Random(9)       # fixed seed: the same pool every build


def step_role(r):
    """How lit a crack is at radius r (texels from the centre). The light falls off in hard steps, not a gradient:
    a wide glowing seam by the pit, then glow with a black lip as it fades, then an unlit black seam, then the tip."""
    if r < 20:
        return "glow_wide"     # two pixels of glow
    if r < 33:
        return "glow_lip"      # one pixel of glow, a black lip beside it
    if r < 45:
        return "sky"           # an unlit black seam
    return "ground_base"       # the tip, the floor's own colour (shows only on lit ground)


RANK = {None: 0, "ground_base": 1, "sky": 2, "well_glow": 3, "bone": 4}


def paint_line(f, x0, y0, x1, y1, role):
    """A Bresenham line that only ever brightens what is under it, so where cracks cross the lit one stays on top."""
    piece = Frame(SIZE, SIZE)
    piece.line(x0, y0, x1, y1, role)
    for y in range(min(y0, y1), max(y0, y1) + 1):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            if piece.get(x, y) and RANK[role] > RANK[f.get(x, y)]:
                f.put(x, y, role)


def seam(f, p0, p1):
    """One straight piece of crack, lit by how far its middle is from the centre. A two-pixel piece doubles the line
    one pixel aside (below a mostly-flat piece, to the right of a mostly-steep one)."""
    (x0, y0), (x1, y1) = p0, p1
    r = math.hypot((x0 + x1) / 2 + 0.5 - C, (y0 + y1) / 2 + 0.5 - C)
    level = step_role(r)
    ox, oy = (0, 1) if abs(x1 - x0) > abs(y1 - y0) else (1, 0)
    if level == "glow_wide":
        paint_line(f, x0, y0, x1, y1, "well_glow")
        paint_line(f, x0 + ox, y0 + oy, x1 + ox, y1 + oy, "well_glow")
    elif level == "glow_lip":
        paint_line(f, x0 + ox, y0 + oy, x1 + ox, y1 + oy, "sky")
        paint_line(f, x0, y0, x1, y1, "well_glow")
    else:
        paint_line(f, x0, y0, x1, y1, level)


def crack(f, x, y, heading, length, pieces, wobble):
    """A jagged crack: from (x, y) it walks `length` texels along `heading` in `pieces` straight pieces. Each piece
    turns away from the crack's own line, never from the last piece, so the turns can't add up into a curve. Stone
    splits in straight runs with sudden kinks (smooth curving, branching veins belong to Ashynite): mostly a small
    turn, now and then a sharp jog that the next piece comes back from. Positions stay fractional and are only rounded
    to draw. Returns the corners it passed through."""
    corners = [(x, y)]
    for i in range(pieces):
        kink = i > 0 and rng.random() < 0.3
        turn = rng.choice((-1, 1)) * (rng.uniform(0.35, 0.5) if kink else rng.uniform(0, wobble))
        nx = x + math.cos(heading + turn) * length / pieces
        ny = y + math.sin(heading + turn) * length / pieces
        seam(f, (round(x - 0.5), round(y - 0.5)), (round(nx - 0.5), round(ny - 0.5)))
        x, y = nx, ny
        corners.append((x, y))
    return corners


f = Frame(SIZE, SIZE)

# Nine main cracks, one from each corner of the pit, of different lengths (repetition with drift).
mains = []
for k in range(SIDES):
    ang = SPIN + k * math.tau / SIDES + rng.uniform(-0.05, 0.05)
    mains.append((ang, crack(f, C + 6 * math.cos(ang), C + 6 * math.sin(ang), ang, rng.uniform(44, 52), 5, 0.12)))

# Branches: from a corner a third to half way out, a short straight crack splits off at a hard angle from its parent
# (most cracks get one; a few get none, so the nine don't match).
for ang, corners in mains:
    if rng.random() < 0.8:
        x, y = corners[rng.choice((2, 3))]
        crack(f, x, y, ang + rng.choice((-1, 1)) * rng.uniform(0.6, 0.8), rng.uniform(9, 13), 1, 0)

# Concentric seams: from some cracks, at ~30 texels out, a short cross-crack runs sideways towards the next crack and
# stops short of it, the way struck stone also splits around the blow. Few and short, so it reads as stone, not a web.
for ang, corners in mains:
    if rng.random() < 0.45:
        x, y = corners[3]
        crack(f, x, y, ang + math.pi / 2 - 0.15, rng.uniform(9, 13), 2, 0.12)

# The pit, drawn last so the cracks start under its lip: a one-pixel sky-black lip, a well_glow pool, and a small
# bone heart: brightest at the bottom, as light that comes from below would be.
f.polygon_ring(C, C, 8, SIDES, 1.2, "sky", spin=SPIN)
f.polygon_ring(C, C, 6.8, SIDES, 6.8, "well_glow", spin=SPIN)
f.polygon_ring(C, C, 2.2, SIDES, 2.2, "bone", spin=SPIN)

write_sheet("well_pool", [f], fps=0, loop=False)
preview("well_pool", [f], scale=4, background="ground_base")
