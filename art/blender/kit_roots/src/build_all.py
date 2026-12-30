# Blender 5.2. Builds what hangs under the four-kit run's map (P2-112) and exports game/art/models/kit_roots.glb.
#
# Under a Fortress and under the Thunderclast, while it kneels, nine roots of their stone hang into the dark, bent
# outward and in again, with what burns in them showing in splits and at the point. Under the Well hang nine strands of
# its light, long and thin, turned round each other a little. One goes for each ninth that is gone (KitRoots).
#
# Every one is its own object with its origin at the ice, where it hangs from: Root1 to Root9 on a ring round a Fortress
# 2.4 m to its edge, Strand1 to Strand9 on one in the Well's pool. Materials the code reads: Root_Stone, Root_Crack,
# Root_Light. COLOR_0's red is a stone's own shade. Modelled in Godot's frame (godot_frame.py).
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 3000
MANY = 9
RING, POOL = 2.7, 2.5
# How far down each goes. No two next to each other as long.
DEEP = (6.4, 8.8, 5.2, 7.6, 9.6, 5.8, 8.2, 4.9, 7.0)
LONG = (15.0, 19.0, 13.5, 21.0, 16.0, 18.0, 14.0, 20.0, 17.0)


def way(i):
    turned = TAU * (i + 0.5) / MANY  # noqa: F821
    out = V((math.sin(turned), 0.0, math.cos(turned)))  # noqa: F821
    return out, V((out.z, 0.0, -out.x))


def root(i):
    out, along = way(i)
    deep, side = DEEP[i], 1 if i % 2 else -1
    top = out * RING
    part = Part(f"Root{i + 1}", top)  # noqa: F821
    # Out from under it, then straight down, and its end turned in a little.
    joints = [top + V((0.0, 0.3, 0.0)), top + out * 0.7 + along * side * 0.25 + V((0.0, -deep * 0.24, 0.0)),
              top + out * 0.95 - along * side * 0.2 + V((0.0, -deep * 0.55, 0.0)), top + out * 0.5 + along * side * 0.15 + V((0.0, -deep, 0.0))]
    part.m._tag(_strut_faces(part.m, joints[0], joints[1], 0.86, 0.66, 6), STONE, part._tone(0.95))  # noqa: F821
    part.rock(joints[1], (1.45, 1.3, 1.45), 1.06, n=14)
    part.m._tag(_strut_faces(part.m, joints[1], joints[2], 0.6, 0.44, 6), STONE, part._tone(0.9))  # noqa: F821
    part.rock(joints[2], (0.95, 1.0, 0.95), 1.0, n=12)
    part.shard(joints[2], joints[3], 0.38, 0.92, n=5, waist=0.35)
    # A side root off its knee.
    knee = joints[1] + along * side * 0.4
    part.shard(knee, knee + along * side * 1.0 + out * 0.3 + V((0.0, -deep * RNG.uniform(0.24, 0.36), 0.0)), 0.3, 0.98, n=4, waist=0.4)  # noqa: F821
    # The splits in it, on both sides, and its point.
    for a, b, wide in ((joints[0], joints[1], 0.78), (joints[1], joints[2], 0.52)):
        for s in (-1, 1):
            for near, far in ((0.12, 0.46), (0.54, 0.88)):
                off = out * s * wide * 0.92 + along * RNG.uniform(-0.12, 0.12)
                part.m._tag(_strut_faces(part.m, a.lerp(b, near) + off, a.lerp(b, far) + off * 0.96, 0.09, 0.07, 4), CRACK, (1.0, 0.0, 0.0, 1.0))  # noqa: F821
    part.shard(joints[3] + V((0.0, 0.75, 0.0)), joints[3] + V((0.0, -0.5, 0.0)), 0.2, 1.0, n=4, mat=CRACK, waist=0.5)
    part.done()


def strand(i):
    out, along = way(i)
    long, side = LONG[i], 1 if i % 2 else -1
    top = out * POOL * (1.0 if i % 3 else 0.55)
    part = Part(f"Strand{i + 1}", top)  # noqa: F821
    points = []
    for k in range(9):
        down = k / 8.0
        turned = down * 2.4 + i
        drift = 0.55 * math.sin(math.pi * min(down * 1.2, 1.0))  # noqa: F821
        points.append(top * (1.0 - 0.45 * down) + (out * math.cos(turned) + along * side * math.sin(turned)) * drift + V((0.0, 0.1 - long * down, 0.0)))  # noqa: F821
    for k, (a, b) in enumerate(zip(points, points[1:])):
        thick = 0.105 * (1.0 - k / 8.0) + 0.03
        part.m._tag(_strut_faces(part.m, a, b, thick, thick - 0.012, 4), LIGHT, (1.0, 0.0, 0.0, 1.0))  # noqa: F821
    part.done()


reset()  # noqa: F821
STONE = material("ground_mid", name="Root_Stone")  # noqa: F821
CRACK = material("threat", glow=2.0, name="Root_Crack")  # noqa: F821
LIGHT = material("honor", glow=2.0, name="Root_Light")  # noqa: F821
RNG = random.Random(9)  # noqa: F821
for which in range(MANY):
    root(which)
    strand(which)
export_glb(os.path.join(MODELS, "kit_roots.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_roots", "kit_roots.blend"))  # noqa: F821
for thing in bpy.data.objects:  # noqa: F821
    if thing.name.startswith("Strand"):
        thing.location.x += 14.0
inspect("kit_roots", "front", target=(7.0, 0.0, -8.0), width=30.0, yaw=-24.0, pitch=8.0, size=(720, 640))  # noqa: F821
