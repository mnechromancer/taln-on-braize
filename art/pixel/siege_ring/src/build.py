# Pixini. Builds game/art/sprites/siege_ring.png: the breaker site's ground ring, a top-down decal, 3 frames of 180x180
# (radius 4.5 m at 0.05 m a texel). fps 0, loop false: the frames are states, not animation. The game projects the ring
# onto the ground and shows the frame for the site's state.
#
#   frame 0  waiting  Voidlight: a violet ring with teal on its inner edge at the corners, nine diamonds held inside it
#   frame 1  siege    Agony: an orange ring with an ember crack down its middle, nine teeth closing in from the corners
#   frame 2  fallen   ground_base: the ring broken into its nine sides, no marks
#
# A nonagon (the Nine), one corner pointing up the texture. The states differ in shape as well as colour (the
# colourblind rule): held diamonds, then teeth, then a broken ring. And the two lit states use their materials' opposite
# glows: Voidlight is inverted (dark core, bright rim), Agony is ember inside a crack (dark edges, bright middle).
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import Frame, write_sheet, preview  # noqa: E402

SIZE = 180
C = SIZE / 2               # the centre, on a pixel corner, so the ring is exactly symmetric
R = 89.5                   # corner radius: 4.475 m, the corners just touch the texture's edge
BAND = 4                   # ring thickness in texels (0.2 m)
SIDES = 9
SPIN = -math.pi / 2        # a corner straight up the texture
SIDE_LEN = 2 * R * math.sin(math.pi / SIDES)   # ~61 texels from corner to corner


def nonagon(x, y):
    """For pixel (x, y): (d, s, k). d = how far out it is in 'nonagon radius' (d == R on the outline), s = texels from
    the nearest corner along the side, k = which corner (0..8, 0 at the top), plus the radial and sideways offsets of
    the pixel from that corner's axis, for drawing marks pointing at the centre."""
    px, py = x + 0.5 - C, y + 0.5 - C
    theta = math.atan2(py, px) - SPIN
    step = math.tau / SIDES
    u = (theta % step) / step                     # 0 at one corner, 1 at the next
    a = u * step - step / 2
    d = math.hypot(px, py) * math.cos(a) / math.cos(math.pi / SIDES)
    s = min(u, 1 - u) * SIDE_LEN
    k = round(theta / step) % SIDES
    ang = SPIN + k * step                          # the corner's direction
    radial = px * math.cos(ang) + py * math.sin(ang)       # distance from the centre along the corner's axis
    side = -px * math.sin(ang) + py * math.cos(ang)        # sideways from that axis
    return d, s, radial, side


def corner(k, rad):
    """Pixel nearest to corner k's direction at `rad` texels from the centre (on the nonagon: d == rad)."""
    ang = SPIN + k * math.tau / SIDES
    return round(C + rad * math.cos(ang) - 0.5), round(C + rad * math.sin(ang) - 0.5)


def side_line(f, rad, role, keep):
    """A straight line along every side at nonagon radius `rad`, drawn with Bresenham so it has one pixel per step
    (clean, even jaggies) instead of picking a thin band by distance (which breaks into staggered dashes). `keep(s)`
    says, from the texels to the nearest corner, which stretches of it to draw."""
    for k in range(SIDES):
        line = Frame(SIZE, SIZE)
        line.line(*corner(k, rad), *corner(k + 1, rad), role)
        for y in range(SIZE):
            for x in range(SIZE):
                if line.cells[y][x] and keep(nonagon(x, y)[1]):
                    f.put(x, y, role)


def fill_notches(f):
    """Fills each empty pixel boxed in on three sides by one colour: the one-pixel nicks left where two shapes meet at
    an inside corner, which read as pinholes at 1x."""
    fills = []
    for y in range(f.height):
        for x in range(f.width):
            if f.get(x, y) is not None:
                continue
            around = [f.get(x + 1, y), f.get(x - 1, y), f.get(x, y + 1), f.get(x, y - 1)]
            for role in set(r for r in around if r):
                if around.count(role) >= 3:
                    fills.append((x, y, role))
    for x, y, role in fills:
        f.put(x, y, role)


def draw(state):
    f = Frame(SIZE, SIZE)
    for y in range(SIZE):
        for x in range(SIZE):
            d, s, radial, side = nonagon(x, y)
            t = R - d                                # 0 at the ring's outer edge, BAND at its inner edge
            in_band = 0 <= t < BAND
            role = None
            if state == "waiting":
                if in_band:
                    role = "voidlight_core"
                # A diamond held inside each corner, its centre 15 texels in from the corner: violet, teal heart.
                dd = abs(radial - (R - 15)) + abs(side)
                if dd <= 6 + 1e-6:
                    role = "voidlight_rim" if dd <= 2.5 else "voidlight_core"
            elif state == "siege":
                if in_band:
                    role = "agony_dark"
                # A tooth from each corner pointing at the centre: 12 texels long, 9 wide where it leaves the ring,
                # stopping while it is still two texels wide (a one-texel tip would read as a drip).
                inward = (R - BAND) - radial
                # It starts a texel inside the band so the two overlap (exactly edge to edge leaves pinholes), and the
                # tiny tolerance keeps rounding from nicking a pixel off one side on the exact boundary.
                if -1 <= inward <= 12 and abs(side) <= 4.5 * (1 - inward / 15) + 1e-6:
                    role = "agony_dark"
            else:  # fallen
                # The ring breaks at its corners into nine separate sides; nothing else is left.
                if in_band and s > 4:
                    role = "ground_base"
            if role:
                f.put(x, y, role)
    fill_notches(f)
    if state == "waiting":
        # Inverted glow: the ring's inner edge burns teal for 9 texels either side of each corner.
        side_line(f, R - BAND + 0.5, "voidlight_rim", lambda s: s < 9)
    elif state == "siege":
        # Ember inside a crack: one bright line down the middle of the ring, broken where it meets each corner,
        # and down the middle of each tooth.
        side_line(f, R - BAND / 2, "agony_light", lambda s: s > 3)
        for k in range(SIDES):
            f.line(*corner(k, R - BAND - 1), *corner(k, R - BAND - 8), "agony_light")
    return f


frames = [draw(s) for s in ("waiting", "siege", "fallen")]
write_sheet("siege_ring", frames, fps=0, loop=False)
# Previewed on the lit ground colour (ground_mid) so the fallen ring, which is the ash colour, shows at all.
preview("siege_ring", frames, scale=3, background="ground_mid")
