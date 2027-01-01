# Blender 5.2. Builds the four-kit run's third Thunderclast (P2-86) and exports game/art/models/kit_hand.glb.
#
# Nine columns that stand in a ring and are fingers: each of three pieces, a knuckle of boulders between them, the last
# one a claw. In the middle a palm, a heap of stones that burns inside. It is of the same stones as the other two
# (kit_clast, kit_ram); it has no head and no front, and nothing of it is ever anywhere but in this ring.
#
# Every part is its own object, its origin at the joint it turns about, under the part it hangs from, so the game
# (KitGrasp) bends it: Root0 to Root8, Mid0 .. and Tip0 .., and Chest, the palm. They are made standing straight up, the
# first a little to the left of its front, as a Fortress's nine stand (KitFoeStone.way_of). Two materials the code
# reads: Clast_Stone and Clast_Crack. COLOR_0's red is a stone's own shade. Modelled in Godot's frame
# (godot_frame.py): origin on the ground under its middle, its front toward +Z.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 6500
# How far from the middle the fingers stand, and how long their three pieces are.
RING = 4.3
LONG = (3.3, 2.8, 2.7)
# So far below the ground a finger goes on, so that none hangs in the air where the ground is lower.
FOOT = 1.2


def column(part, a, b, r0, r1, tone=1.0, n=6):
    """A piece of a column, a little crooked, as a hexagon is where it stood in a row of them."""
    a, b = V(a), V(b)
    axis = (b - a).normalized()
    side = axis.cross(V((0.0, 0.1, 1.0)) if abs(axis.z) < 0.9 else V((1.0, 0.0, 0.0))).normalized()
    up = side.cross(axis).normalized()
    spin = RNG.uniform(0.0, TAU)  # noqa: F821
    rings = []
    for along, r in ((0.0, r0), (0.55, (r0 + r1) * 0.5 * RNG.uniform(1.02, 1.1)), (1.0, r1)):  # noqa: F821
        bent = side * RNG.uniform(-0.1, 0.1) + up * RNG.uniform(-0.1, 0.1)  # noqa: F821
        rings.append([part.m.bm.verts.new(a.lerp(b, along) + bent + (side * math.cos(spin + TAU * k / n)  # noqa: F821
                      + up * math.sin(spin + TAU * k / n)) * r * RNG.uniform(0.92, 1.06)) for k in range(n)])  # noqa: F821
    new = part.m.bm.faces.new
    faces = [new(list(reversed(rings[0]))), new(rings[-1])]
    for one, two in zip(rings, rings[1:]):
        faces += [new((one[k], one[(k + 1) % n], two[(k + 1) % n], two[k])) for k in range(n)]
    part.m._tag(faces, STONE, part._tone(tone))


def finger(i):
    turned = TAU * (i + 0.5) / 9  # noqa: F821
    out = V((math.sin(turned), 0.0, math.cos(turned)))  # noqa: F821
    aside = V((out.z, 0.0, -out.x))
    # No two as long or as thick.
    long = [one * RNG.uniform(0.93, 1.08) for one in LONG]  # noqa: F821
    wide = RNG.uniform(0.9, 1.08)  # noqa: F821
    at = lambda y, o=0.0, s=0.0: out * (RING + o) + aside * s + V((0.0, y, 0.0))  # noqa: E731
    one, two, end = long[0], long[0] + long[1], sum(long)

    root = Part(f"Root{i}", at(0.0))
    root.core(at(-0.5), at(one + 0.1), 1.1 * wide, 1.0 * wide)
    column(root, at(-FOOT), at(one - 0.35), 1.02 * wide, 0.86 * wide, 0.92)
    # Its own splinters, broken off along its back.
    root.shard(at(0.5, 0.75, 0.35), at(2.5, 1.35, 0.5), 0.36, 0.86, n=4)
    root.shard(at(0.2, 0.7, -0.45), at(1.7, 1.35, -0.7), 0.4, 0.8, n=4)
    root.done()

    mid = Part(f"Mid{i}", at(one), root)
    mid.core(at(one - 0.1), at(two + 0.05), 1.0 * wide, 0.85 * wide)
    mid.rock(at(one, 0.12), (1.5 * wide, 1.15 * wide, 1.5 * wide), 1.08, n=14)
    column(mid, at(one + 0.35), at(two - 0.3), 0.8 * wide, 0.68 * wide, 1.0)
    mid.shard(at(one + 0.5, 0.6, 0.1), at(one + 2.0, 1.2, 0.2), 0.3, 0.9, n=4)
    mid.done()

    tip = Part(f"Tip{i}", at(two), mid)
    tip.core(at(two - 0.1), at(two + 1.2), 0.8 * wide, 0.5 * wide)
    tip.rock(at(two, 0.1), (1.2 * wide, 0.95 * wide, 1.2 * wide), 1.1, n=12)
    # The claw leans in.
    tip.shard(at(two + 0.2), at(end, -0.75), 0.66 * wide, 1.14, n=6, waist=0.42)
    tip.done()


def palm():
    chest = Part("Chest", (0.0, 0.6, 0.0))
    chest.core((0.0, -0.6, 0.0), (0.0, 1.35, 0.0), 3.4, 2.4, 9)
    for i in range(9):
        t = TAU * i / 9  # noqa: F821
        far = RNG.uniform(1.75, 2.1)  # noqa: F821
        chest.rock((math.sin(t) * far, 0.35, math.cos(t) * far), (1.35, RNG.uniform(1.0, 1.5), 1.35), 0.86, n=13)  # noqa: F821
    for i in range(4):
        t = TAU * (i + 0.3) / 4  # noqa: F821
        chest.rock((math.sin(t) * 0.85, 0.95, math.cos(t) * 0.85), (0.95, 0.6, 0.95), 1.0, n=12)  # noqa: F821
    chest.done()


reset()  # noqa: F821
STONE = material("ground_mid", name="Clast_Stone")  # noqa: F821
CRACK = material("threat", glow=2.0, name="Clast_Crack")  # noqa: F821
RNG = random.Random(9)  # noqa: F821
palm()
for which in range(9):
    finger(which)
export_glb(os.path.join(MODELS, "kit_hand.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_hand", "kit_hand.blend"))  # noqa: F821
inspect("kit_hand", "front", target=(0.0, 0.0, 4.2), width=14.0, yaw=-24.0, pitch=-20.0, size=(640, 640))  # noqa: F821
