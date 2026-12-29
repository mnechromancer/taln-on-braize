# Blender 5.2. Builds the four-kit run's Fortress with nine stones that go round it (P2-91) and exports
# game/art/models/kit_wheel.glb.
#
# In the middle a boulder that burns inside, over a pit, between three claws of stone, with an eye to each side of it.
# Round it, far enough off to stand between, nine tall stones that touch the ground nowhere: broad above, a point below,
# and that point glows. They are its Health as the other Fortresses' are, and go round it by the game (KitRound).
#
# Every part is its own object with its origin where it turns: Stone1 to Stone9 at their points, each where it is before
# it has gone anywhere, Heart in its middle, Claw1 to Claw3 at their feet. Core is what burns in the pit; Stumps, the
# pit's edge, is what is left when it falls. Materials the code reads: Fort_Stone, Fort_Crack, Fort_Light. COLOR_0's red
# is a stone's own shade. Modelled in Godot's frame (godot_frame.py): origin on the ground, 2.4 m to its edge.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 3000
STONES = 9
# How far out they go round (KitWheelTuning.ring), and how high the boulder's middle is.
RING = 6.4
HIGH = 3.0
# No two as high, none next to one like it.
TALL = (4.2, 4.9, 3.9, 4.6, 5.2, 4.1, 4.8, 3.8, 4.5)
# A stone from its point up: how high, half as wide as it is along the ring and across it, as shares.
SHAPE = ((0.0, 0.16, 0.2), (0.17, 0.72, 0.8), (0.34, 1.0, 1.0), (0.72, 0.94, 0.9), (0.93, 0.8, 0.74))
WIDE, THICK = 1.0, 0.52


def way(i, n=STONES, off=0.5):
    turned = TAU * (i + off) / n  # noqa: F821
    out = V((math.sin(turned), 0.0, math.cos(turned)))  # noqa: F821
    return out, V((out.z, 0.0, -out.x))


def side_of(i):
    return 1 if i % 3 else -1


def stone(i):
    out, along = way(i)
    foot, tall = out * RING, TALL[i]
    part = Part(f"Stone{i + 1}", foot)  # noqa: F821
    rings = []
    for k, (up, wide, thick) in enumerate(SHAPE):
        ring = []
        for j in range(6):
            t = TAU * (j + 0.5) / 6  # noqa: F821
            p = along * math.cos(t) * WIDE * wide * 1.1 * RNG.uniform(0.92, 1.05) + out * math.sin(t) * THICK * thick * 1.15 * RNG.uniform(0.9, 1.08)  # noqa: F821
            # Its top is where it broke off, and slants.
            y = tall * up + (0.3 * side_of(i) * math.cos(t) * tall * 0.24 if k == len(SHAPE) - 1 else 0.0)  # noqa: F821
            ring.append(part.m.bm.verts.new(foot + p + V((0.0, y, 0.0))))
        rings.append(ring)
    for k, (a, b) in enumerate(zip(rings, rings[1:])):
        # Its point is what glows.
        faces = [part.m.bm.faces.new((a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j])) for j in range(6)]
        part.m._tag(faces, CRACK if k == 0 else STONE, (1.0, 0.0, 0.0, 1.0) if k == 0 else part._tone((0.0, 0.8, 1.02, 0.94)[k]))  # noqa: F821
    part.m._tag([part.m.bm.faces.new(list(reversed(rings[0])))], CRACK, (1.0, 0.0, 0.0, 1.0))  # noqa: F821
    part.m._tag([part.m.bm.faces.new(rings[-1])], STONE, part._tone(1.14))  # noqa: F821
    # One side of its broken end stands higher, and a block has come loose on the other.
    side = side_of(i)
    at = foot - along * side * 0.4 + V((0.0, tall * 0.78, 0.0))
    part.shard(at, at + V((0.0, tall * RNG.uniform(0.3, 0.42), 0.0)) - along * side * 0.1, 0.56, 1.04, n=6, waist=0.5)  # noqa: F821
    part.rock(foot + along * side * 0.72 + out * 0.22 + V((0.0, tall * RNG.uniform(0.38, 0.6), 0.0)), (0.62, 0.95, 0.6), 0.88, n=10)  # noqa: F821
    # What burns in it shows on the side it turns to the middle.
    line = [V((0.0, tall * up, 0.0)) + along * RNG.uniform(-0.16, 0.16) for up in (0.2, 0.42, 0.6, 0.78)]  # noqa: F821
    for a, b in zip(line, line[1:]):
        for s, off in ((-1, 0.5), (1, 0.5)):
            part.m._tag(_strut_faces(part.m, foot + a + out * s * off * 0.94, foot + b + out * s * off * 0.94, 0.1, 0.1, 4), CRACK, (1.0, 0.0, 0.0, 1.0))  # noqa: F821
    part.done()


def heart():
    part = Part("Heart", (0.0, HIGH, 0.0))  # noqa: F821
    part.core((0.0, HIGH - 1.15, 0.0), (0.0, HIGH + 1.2, 0.0), 2.05, 1.7, 9)
    # Above and below, and three to each side with a gap where its eyes are.
    part.rock((0.0, HIGH + 1.05, 0.0), (2.5, 1.25, 2.5), 1.08, n=18)
    part.rock((0.0, HIGH - 1.0, 0.0), (2.1, 1.2, 2.1), 0.8, n=16)
    for i in range(3):
        out, along = way(i, 3, 0.5)
        part.rock(out * 0.98 + V((0.0, HIGH + 0.1, 0.0)), (1.5, 1.9, 1.5), 0.96, n=16)
        eye, beside = way(i, 3, 0.0)
        part.rock(eye * 1.12 + V((0.0, HIGH + 0.72, 0.0)), (1.25, 0.5, 0.95), 1.12, n=12)
        part.rock(eye * 1.05 + V((0.0, HIGH - 0.62, 0.0)), (1.15, 0.5, 0.95), 0.88, n=12)
    part.shard((0.15, HIGH + 1.4, 0.1), (0.35, HIGH + 2.7, -0.1), 0.4, 1.05, n=5)
    part.shard((-0.35, HIGH + 1.3, -0.2), (-0.75, HIGH + 2.2, -0.35), 0.3, 1.0, n=4)
    part.done()


def claws():
    for i in range(3):
        out, along = way(i, 3, 0.5)
        foot = out * 2.15
        part = Part(f"Claw{i + 1}", foot)  # noqa: F821
        knee, tip = out * 2.5 + V((0.0, 2.1, 0.0)), out * 1.5 + V((0.0, 4.5 + 0.35 * i, 0.0))
        part.m._tag(_strut_faces(part.m, foot + V((0.0, -0.5, 0.0)), knee, 0.62, 0.5, 6), STONE, part._tone(0.9))  # noqa: F821
        part.rock(knee, (1.05, 0.9, 1.05), 1.05, n=12)
        part.shard(knee, tip, 0.46, 1.0, n=5, waist=0.4)
        part.done()


def pit():
    core = Part("Core", (0.0, 0.0, 0.0))  # noqa: F821
    core.core((0.0, 0.05, 0.0), (0.0, HIGH - 0.8, 0.0), 2.3, 0.5, 9)
    core.done()
    edge = Part("Stumps", (0.0, 0.0, 0.0))  # noqa: F821
    for i in range(STONES):
        out, along = way(i, STONES, 0.0)
        edge.rock(out * RNG.uniform(1.75, 2.0) + V((0.0, 0.08, 0.0)), (1.25, RNG.uniform(0.5, 1.0), 1.05), 0.85, turn(0, 0, 0), n=11)  # noqa: F821
    edge.done()


reset()  # noqa: F821
STONE = material("ground_mid", name="Fort_Stone")  # noqa: F821
CRACK = material("threat", glow=2.0, name="Fort_Crack")  # noqa: F821
LIGHT = material("threat", glow=2.0, name="Fort_Light")  # noqa: F821
RNG = random.Random(9)  # noqa: F821
pit()
claws()
heart()
for which in range(STONES):
    stone(which)
export_glb(os.path.join(MODELS, "kit_wheel.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_wheel", "kit_wheel.blend"))  # noqa: F821
inspect("kit_wheel", "front", target=(0.0, 0.0, 2.6), width=16.0, yaw=-24.0, pitch=-20.0, size=(640, 640))  # noqa: F821
