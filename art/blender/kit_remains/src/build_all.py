# Blender 5.2. Builds what he left on a map of the four-kit run and finds there again (P2-94) and exports
# game/art/models/kit_remains.glb.
#
# Stump1 to Stump4: what the weather and their feet have left of a block of his wall (KitBlock: 1.46 m along the wall,
# 1.19 m across, 2.5 m high when it was new). Cairn: his Cairn, slipped, one stone of it on the ground. Bush: what has
# grown where he went down, bent stalks with thorns and three pods. The Thunderclasts' own models lie where they fell,
# so they need nothing here.
#
# Each stands on the ground with its origin in its middle. Materials the code reads: Left_Stone, Left_Stalk, Left_Pod.
# COLOR_0's red is a stone's own shade. Modelled in Godot's frame (godot_frame.py).
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 1400
ALONG, ACROSS = 1.46, 1.19
# How high each corner of a stump still is, and its middle. Nothing over 0.9: he walks over them.
STUMPS = (((0.75, 0.5, 0.3, 0.55), 0.6), ((0.35, 0.6, 0.85, 0.4), 0.7), ((0.45, 0.3, 0.35, 0.6), 0.5), ((0.9, 0.55, 0.4, 0.45), 0.62))


def stump(i):
    part = Part(f"Stump{i + 1}", (0.0, 0.0, 0.0))  # noqa: F821
    high, middle = STUMPS[i]
    corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    new = part.m.bm.verts.new
    low = [new(V((x * ALONG * 0.5, -0.05, z * ACROSS * 0.5))) for x, z in corners]  # noqa: F821
    top = [new(V((x * ALONG * RNG.uniform(0.4, 0.5), high[k], z * ACROSS * RNG.uniform(0.38, 0.5)))) for k, (x, z) in enumerate(corners)]  # noqa: F821
    peak = new(V((RNG.uniform(-0.3, 0.3), middle + 0.12, RNG.uniform(-0.2, 0.2))))  # noqa: F821
    face = part.m.bm.faces.new
    for k in range(4):
        j = (k + 1) % 4
        part.m._tag([face((low[k], low[j], top[j], top[k]))], STONE, part._tone(0.85))  # noqa: F821
        # Where it broke it is lighter.
        part.m._tag([face((top[k], top[j], peak))], STONE, part._tone(1.2))  # noqa: F821
    # What came off it lies beside it.
    for n in range(2 + i % 2):
        side = 1 if (n + i) % 2 else -1
        at = (RNG.uniform(-0.6, 0.6), 0.08, side * RNG.uniform(0.85, 1.35))  # noqa: F821
        size = RNG.uniform(0.28, 0.5)  # noqa: F821
        part.rock(at, (size, size * 0.6, size * 0.8), 1.0, turn(0, RNG.uniform(0, 180), 0), n=9)  # noqa: F821
    part.done()


def cairn():
    part = Part("Cairn", (0.0, 0.0, 0.0))  # noqa: F821
    y = 0.0
    for k, (wide, high, off) in enumerate(((1.5, 0.5, 0.0), (1.18, 0.42, 0.1), (0.9, 0.38, 0.24), (0.62, 0.34, 0.3))):
        part.rock((off, y + high * 0.5, -off * 0.5), (wide, high, wide * 0.86), (0.9, 1.05, 0.96, 1.12)[k], turn(6.0 * k, 50.0 * k, -7.0 * k), n=14, rough=0.12)  # noqa: F821
        y += high * 0.92
    # The one that was on top.
    part.rock((-0.95, 0.12, 0.75), (0.55, 0.3, 0.46), 1.15, turn(14.0, 30.0, 0.0), n=10)  # noqa: F821
    part.done()


def bush():
    part = Part("Bush", (0.0, 0.0, 0.0))  # noqa: F821
    pods = Part("Pods", (0.0, 0.0, 0.0))  # noqa: F821
    global STONE
    keep, STONE = STONE, STALK
    for i in range(7):
        turned = TAU * (i + RNG.uniform(-0.25, 0.25)) / 7  # noqa: F821
        out = V((math.sin(turned), 0.0, math.cos(turned)))  # noqa: F821
        tall, reach = RNG.uniform(0.75, 1.55), RNG.uniform(0.45, 0.9)  # noqa: F821
        line = [out * 0.08 + V((0.0, -0.05, 0.0)), out * reach * 0.35 + V((0.0, tall * 0.55, 0.0)), out * reach * 0.8 + V((0.0, tall, 0.0)),
                out * reach * 1.25 + V((0.0, tall * 0.86, 0.0))]
        part.bow(line, 0.1, 0.03, RNG.uniform(0.8, 1.1), n=4)  # noqa: F821
        for a, b in ((0, 1), (1, 2), (2, 3)):
            at = line[a].lerp(line[b], 0.6)
            side = V((-out.z, 0.4, out.x)) * (1 if (a + i) % 2 else -1)
            part.shard(at, at + side.normalized() * RNG.uniform(0.2, 0.34), 0.05, 1.1, n=3, waist=0.2)  # noqa: F821
        if i % 3 == 0:
            tip = line[3]
            pods.rock(tip + V((0.0, -0.12, 0.0)), (0.26, 0.36, 0.26), 1.0, n=10, mat=POD, rough=0.08)
    STONE = keep
    part.done()
    pods.done()


def turn(x, y, z):
    return Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X") @ Matrix.Rotation(math.radians(z), 4, "Z")  # noqa: F821


reset()  # noqa: F821
STONE = material("ground_mid", name="Left_Stone")  # noqa: F821
STALK = material("ground_base", name="Left_Stalk")  # noqa: F821
POD = material("ashynite", glow=1.0, name="Left_Pod")  # noqa: F821
RNG = random.Random(94)  # noqa: F821
for which in range(len(STUMPS)):
    stump(which)
cairn()
bush()
export_glb(os.path.join(MODELS, "kit_remains.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_remains", "kit_remains.blend"))  # noqa: F821
# Beside each other for the picture only.
for k, name in enumerate(("Stump1", "Stump2", "Stump3", "Stump4", "Cairn", "Bush", "Pods")):
    bpy.data.objects[name].location.x = (k if k < 6 else 5) * 2.3 - 5.75
inspect("kit_remains", "front", target=(0.0, 0.0, 0.6), width=14.5, yaw=-18.0, pitch=-24.0, size=(960, 400))  # noqa: F821
