# Blender 5.2. Builds the four-kit run's second Thunderclast (P2-85) and exports game/art/models/kit_ram.glb.
#
# Fallen columns that got up as a bundle: lying side by side round a core that shows red between them, their broken ends
# the ram it runs with, on four short legs made of columns too. Under the ends hangs a low head with a plough of
# splinters. It is of the same stones as the first one (kit_clast) and nothing else about it is: that one stands and
# throws, this one lies low and runs.
#
# Every part is its own object, its origin at the joint it turns about, under the part it hangs from, so the game
# (KitRam) bends it. Two materials the code reads: Clast_Stone and Clast_Crack. COLOR_0's red is a stone's own
# shade. Modelled in Godot's frame (godot_frame.py): origin on the ground under its middle, its front toward +Z.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 6000
# How much higher the trunk stands than it is written down.
UP = 0.7


def log(part, a, b, r, tone=1.0, n=7, broken=0.0):
    """A column that lies there: as thick at both ends, the far one broken off crooked by so much."""
    a, b = V(a), V(b)
    axis = (b - a).normalized()
    side = axis.cross(V((0.0, 1.0, 0.1))).normalized()
    up = side.cross(axis).normalized()
    spin = RNG.uniform(0.0, TAU)  # noqa: F821
    slope, way = RNG.uniform(0.15, 0.45) * broken, RNG.uniform(0.0, TAU)  # noqa: F821
    rings = []
    for along, wide in ((0.0, 0.92), (0.5, RNG.uniform(1.0, 1.07)), (1.0, 0.97)):
        ring = []
        for k in range(n):
            t = spin + TAU * k / n  # noqa: F821
            p = a.lerp(b, along) + (side * math.cos(t) + up * math.sin(t)) * r * wide * RNG.uniform(0.94, 1.05)  # noqa: F821
            if along == 1.0:
                p += axis * (math.cos(t - way) * slope + RNG.uniform(-0.08, 0.08) * broken)  # noqa: F821
            ring.append(part.m.bm.verts.new(p))
        rings.append(ring)
    new = part.m.bm.faces.new
    faces = [new(list(reversed(rings[0])))]
    for one, two in zip(rings, rings[1:]):
        faces += [new((one[k], one[(k + 1) % n], two[(k + 1) % n], two[k])) for k in range(n)]
    part.m._tag(faces, STONE, part._tone(tone))
    # Where it broke it is a lighter stone.
    middle = part.m.bm.verts.new(b - axis * 0.1 * broken)
    part.m._tag([new((rings[-1][k], rings[-1][(k + 1) % n], middle)) for k in range(n)], STONE, part._tone(tone * 1.4))


class High(Part):
    """A piece of the trunk: as if the ground were this much higher, so the body stands well clear of it."""

    def __init__(self, name, joint, parent=None):
        super().__init__(name, (joint[0], joint[1] + UP, joint[2]), parent)

    def done(self):
        bmesh.ops.translate(self.m.bm, vec=(0.0, UP, 0.0), verts=self.m.bm.verts)  # noqa: F821
        return super().done()


def leg(side, s, end, top, knee, ankle, body, wide):
    """Short and thick: a boulder of a thigh, a column for a shin, a foot with three splinters."""
    q = lambda p: (p[0] * s, p[1], p[2])  # noqa: E731
    thigh = Part(f"Thigh{end}{side}", q(top), body)
    thigh.core(q(top), q(knee), 0.85 * wide, 0.62 * wide)
    m = V(q(top)).lerp(V(q(knee)), 0.42)
    thigh.rock(m, (1.75 * wide, 2.0 * wide, 2.0 * wide), 0.94, turn(0, 0, s * -10))  # noqa: F821
    thigh.rock(q(knee), (1.25 * wide, 1.0, 1.35 * wide), 1.06)
    thigh.done()
    shin = Part(f"Shin{end}{side}", q(knee), thigh)
    shin.core(q(knee), q(ankle), 0.6 * wide, 0.55 * wide)
    log(shin, V(q(knee)) + V((0.0, 0.15, 0.0)), V(q(ankle)) + V((0.0, 0.1, 0.0)), 0.52 * wide, 0.86)
    shin.shard(V(q(knee)) + V((0.0, -0.2, 0.35)), V(q(knee)) + V((s * 0.1, 0.9, 0.75)), 0.3 * wide, 1.1, n=4, waist=0.35)
    shin.done()
    foot = Part(f"Foot{end}{side}", q(ankle), shin)
    foot.rock((q(ankle)[0], 0.42, ankle[2] + 0.1), (1.5 * wide, 0.85, 1.6 * wide), 0.98)
    for x in (-0.5, 0.0, 0.5):
        at = (q(ankle)[0] + x * wide, 0.36, ankle[2] + 0.6 * wide)
        foot.shard(at, V(at) + V((x * 0.35, -0.28, 0.8)), 0.25, 1.08, n=4, waist=0.35)
    foot.done()


def build():
    hips = High("Hips", (0.0, 3.3, -1.4))
    hips.core((0.0, 3.4, -4.0), (0.0, 3.6, -0.3), 1.9, 2.5, 9)
    # The bundle's back half: five columns, no two as long.
    for x, y, r, far in ((0.0, 4.75, 0.78, -5.2), (-1.35, 4.2, 0.74, -4.5), (1.35, 4.25, 0.72, -4.9), (-1.75, 2.95, 0.7, -4.0), (1.75, 2.9, 0.74, -3.7)):
        log(hips, (x * 1.02, y + 0.05, 0.0), (x * 0.86, y - 0.3, far), r, 0.92, broken=0.7)
    hips.rock((0.0, 2.45, -2.2), (2.5, 1.2, 3.2), 0.82)
    # What drags behind it.
    for x, y, long in ((0.0, 3.3, 2.3), (-0.75, 2.9, 1.6), (0.7, 3.0, 1.8)):
        hips.shard((x, y, -3.7), (x * 1.5, y - 0.9, -3.9 - long), 0.42, 0.88)
    hips.done()

    chest = High("Chest", (0.0, 3.6, -0.1), hips)
    chest.core((0.0, 3.7, -0.4), (0.0, 4.25, 3.7), 2.5, 2.75, 9)
    # Its front half: the ends stick out unevenly, the middle ones farthest.
    for x, y, r, far in ((0.0, 4.4, 0.92, 5.6), (-1.32, 5.35, 0.8, 4.7), (1.3, 5.45, 0.84, 5.1), (0.05, 6.2, 0.74, 4.2),
                         (-2.05, 3.95, 0.84, 4.55), (2.05, 3.9, 0.8, 4.1), (-1.5, 2.65, 0.72, 3.5), (1.5, 2.65, 0.74, 3.3)):
        log(chest, (x * 0.86, y - 0.35, -0.6), (x * 1.04, y + 0.05, far), r, 1.02 if y > 4.0 else 0.88, broken=1.0)
    # Over its shoulders the splinters lie back, as if the wind of its running had laid them.
    for row, (z, y, long, r) in enumerate(((2.0, 6.3, 1.6, 0.42), (0.9, 6.35, 2.3, 0.48), (-0.2, 5.9, 2.0, 0.46))):
        for i in range(6):
            u = (i / 5 - 0.5) * 2.0
            foot = (u * 2.0, y - abs(u) ** 2 * 1.35 + 0.1, z)
            lean = V((u * 0.55, 0.75, -1.0 - 0.15 * row)).normalized()
            size = long * (1.0 - 0.35 * abs(u)) * RNG.uniform(0.8, 1.2)
            chest.shard(foot, V(foot) + lean * size, r * RNG.uniform(0.85, 1.12), RNG.uniform(0.78, 1.05))
    chest.done()

    head = High("Head", (0.0, 2.75, 2.9), chest)
    head.core((0.0, 2.7, 2.7), (0.0, 2.35, 4.5), 0.95, 0.8)
    head.rock((0.0, 2.85, 3.7), (2.3, 1.25, 2.2), 1.12, turn(0, 16, 0))  # noqa: F821
    head.rock((0.0, 1.85, 3.5), (1.7, 0.75, 1.8), 0.84)
    for s in (-1, 1):
        head.rock((s * 1.0, 2.5, 3.6), (0.95, 1.2, 1.7), 0.98, turn(0, 0, s * 12))  # noqa: F821
        # The plough: from its jaws down and out, just over the ground.
        for k, (x, y, z, long) in enumerate(((0.95, 1.85, 4.1, 2.3), (1.3, 2.15, 3.7, 1.8), (0.4, 1.7, 4.35, 1.7))):
            head.shard((s * x, y, z), V((s * x, y, z)) + V((s * (0.28 + 0.12 * k), -0.38, 1.0)).normalized() * long, 0.4 - 0.05 * k, 1.08, waist=0.4)
        head.slit(s * 0.66, 2.95, 1.0, 0.34, 20)
    head.done()

    for s, side in ((-1, "R"), (1, "L")):
        leg(side, s, "F", (1.85, 3.6, 1.9), (2.5, 2.1, 2.3), (2.4, 0.55, 1.75), chest, 1.1)
        leg(side, s, "B", (1.7, 3.4, -2.5), (2.3, 2.1, -2.15), (2.2, 0.55, -2.8), hips, 1.0)


reset()  # noqa: F821
STONE = material("ground_mid", name="Clast_Stone")  # noqa: F821
CRACK = material("threat", glow=2.0, name="Clast_Crack")  # noqa: F821
RNG = random.Random(4)  # noqa: F821
build()
export_glb(os.path.join(MODELS, "kit_ram.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_ram", "kit_ram.blend"))  # noqa: F821
inspect("kit_ram", "front", target=(0.0, 0.0, 3.8), width=11.5, yaw=-24.0, pitch=-8.0, size=(640, 640))  # noqa: F821
inspect("kit_ram", "side", target=(0.0, 0.0, 3.6), width=14.0, yaw=-78.0, pitch=-10.0, size=(640, 640))  # noqa: F821
