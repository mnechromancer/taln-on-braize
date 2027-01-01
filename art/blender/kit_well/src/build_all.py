# Blender 5.2. Builds what stands round the Well on the four-kit run (P2-140) and exports game/art/models/kit_well.glb.
#
# Nine stones round a pool, three ways to be: leaning slabs, horns bent out and in again, and stumps of columns. Down
# the inside of each and over its top runs a split with the Well's light in it. One goes dark for each ninth that is
# gone (KitWell). Which way a map has is its land's (KitLand.well).
#
# Every one is its own object with its origin at its foot: Slab1 to Slab9, Horn1 to Horn9, Stump1 to Stump9, and SlabRim,
# HornRim and StumpRim, the low stones that hold the pool. Materials the code reads: Well_Stone, Well_Light. COLOR_0's
# red is a stone's own shade. Modelled in Godot's frame (godot_frame.py).
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 5200
MANY = 9
POOL, RING = 3.6, 4.35
UP = V((0.0, 1.0, 0.0))  # noqa: F821
# How tall each is. No two next to each other the same.
TALL = (2.5, 1.7, 2.9, 2.0, 2.6, 1.5, 3.1, 1.9, 2.3)


def way(i, of=MANY, turn=0.0):
    turned = TAU * (i + turn) / of  # noqa: F821
    out = V((math.sin(turned), 0.0, math.cos(turned)))  # noqa: F821
    return out, V((out.z, 0.0, -out.x))


def hull(part, points, tone=1.0, mat=None):
    verts = [part.m.bm.verts.new(p) for p in points]
    made = bmesh.ops.convex_hull(part.m.bm, input=verts)  # noqa: F821
    inside = [v for v in made["geom_interior"] if isinstance(v, bmesh.types.BMVert)]  # noqa: F821
    bmesh.ops.delete(part.m.bm, geom=inside, context="VERTS")  # noqa: F821
    part.m._tag([f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid], mat or STONE, part._tone(tone))  # noqa: F821


def line(part, points, wide):
    """The split with the light in it, along these places."""
    for a, b in zip(points, points[1:]):
        part.m._tag(_strut_faces(part.m, a, b, wide, wide * 0.86, 4), LIGHT, (1.0, 0.0, 0.0, 1.0))  # noqa: F821


def slab(i):
    out, along = way(i)
    tall, side = TALL[i], 1 if i % 2 else -1
    foot = out * RING
    part = Part(f"Slab{i + 1}", foot)  # noqa: F821
    lean = out * (0.2 + 0.09 * (i % 3)) + along * side * 0.07
    wide, thick = 0.74 - 0.05 * (i % 2), 0.3
    points = []
    for up, w, t in ((-0.15, 1.0, 1.15), (0.5, 1.04, 1.0), (0.86, 0.9, 0.86)):
        for s in (-1, 1):
            for o in (-1, 1):
                j = RNG.uniform(0.93, 1.07)  # noqa: F821
                points.append(foot + UP * tall * up + lean * tall * max(up, 0.0) + along * s * wide * w * j + out * o * thick * t)
    # Broken off slantwise at the top.
    top = foot + UP * tall + lean * tall
    points += [top - along * side * wide * 0.62 + out * 0.12, top - along * side * wide * 0.5 - out * 0.16, top + along * side * wide * 0.1 - UP * 0.1]
    hull(part, points, 1.0)
    # What broke off it lies at its foot, outside.
    part.rock(foot + out * 0.85 + along * side * 0.5 + UP * 0.1, (0.62, 0.44, 0.5), 0.9, n=10)
    inner = lambda up, off: foot + UP * tall * up + lean * tall * up + along * off - out * (thick * (1.13 - 0.2 * up))
    outer = lambda up, off: foot + UP * tall * up + lean * tall * up + along * off + out * (thick * (1.1 - 0.2 * up))
    peak = -side * wide * 0.52
    line(part, [inner(0.02, side * 0.16), inner(0.34, -side * 0.1), inner(0.62, side * 0.02), inner(0.97, peak)], 0.135)
    line(part, [inner(0.62, side * 0.02), inner(0.82, side * 0.34)], 0.1)
    line(part, [inner(0.97, peak) + UP * 0.05, outer(0.98, peak) + UP * 0.05, outer(0.42, peak * 0.3)], 0.135)
    part.done()


def horn(i):
    out, along = way(i)
    tall, side = TALL[i] * 1.16, 1 if i % 2 else -1
    foot = out * RING
    part = Part(f"Horn{i + 1}", foot)  # noqa: F821
    bent = [(-0.1, -0.1), (0.24, 0.32), (0.52, 0.62), (0.78, 0.58), (1.0, 0.16)]
    points = [foot + UP * tall * up + out * off * tall * 0.36 + along * side * 0.1 * math.sin(up * 3.0) for up, off in bent]  # noqa: F821
    part.bow(points, 0.46, 0.1, 1.0, n=6)
    part.rock(foot + UP * 0.12, (1.05, 0.62, 1.0), 0.94, n=14)
    ins = []
    for k, p in enumerate(points[1:], 1):
        ahead = (points[min(k + 1, 4)] - points[k - 1]).normalized()
        inward = (ahead.cross(along)).normalized()
        if inward.dot(out) > 0.0:
            inward = -inward
        ins.append(p + inward * (0.46 + (0.1 - 0.46) * k / 4.0) * 0.98)
    line(part, [foot - out * 0.5 + UP * 0.2] + ins, 0.125)
    tip = points[-1]
    part.shard(tip - (tip - points[-2]).normalized() * 0.42, tip + (tip - points[-2]).normalized() * 0.34, 0.15, 1.0, n=5, mat=LIGHT, waist=0.5)
    part.done()


def column(part, at, r, tall, tone, spin):
    """One of six sides, its top a little slanted."""
    low, high = [], []
    slope = V((RNG.uniform(-0.12, 0.12), 0.0, RNG.uniform(-0.12, 0.12)))  # noqa: F821
    for k in range(6):
        t = spin + TAU * k / 6  # noqa: F821
        d = V((math.cos(t), 0.0, math.sin(t)))  # noqa: F821
        low.append(at + d * r * 1.03 - UP * 0.15)
        high.append(at + d * r + UP * (tall + d.dot(slope)))
    hull(part, low + high, tone)
    return high


def stump(i):
    out, along = way(i)
    side = 1 if i % 2 else -1
    tall = TALL[i] * 0.7
    foot = out * RING
    part = Part(f"Stump{i + 1}", foot)  # noqa: F821
    spin = RNG.uniform(0.0, TAU / 6)  # noqa: F821
    high = column(part, foot, 0.5, tall, 1.02, spin)
    column(part, foot + along * side * 0.84 + out * 0.12, 0.46, tall * 0.56, 0.92, spin)
    column(part, foot - along * side * 0.42 + out * 0.74, 0.44, tall * 0.74, 0.86, spin)
    if i % 3 == 0:
        column(part, foot + along * side * 0.42 + out * 0.86, 0.42, tall * 0.34, 0.95, spin)
    middle = sum(high, V((0.0, 0.0, 0.0))) / 6.0
    hull(part, [middle + (p - middle) * w + UP * u for p in high for w, u in ((0.74, -0.05), (0.62, 0.07))], 1.0, LIGHT)
    face = foot - out * 0.46
    line(part, [face + along * side * 0.1 + UP * 0.05, face - along * side * 0.06 + UP * tall * 0.5, face + along * side * 0.05 + UP * tall * 0.98], 0.12)
    # And over the one behind it, down its back: he sees most of them from outside.
    back = foot - along * side * 0.42 + out * 0.74
    line(part, [foot + out * 0.47 - along * side * 0.08 + UP * tall * 0.98, foot + out * 0.47 - along * side * 0.16 + UP * (tall * 0.74 + 0.05), back + out * 0.42 + UP * (tall * 0.74 + 0.05), back + out * 0.42 + along * side * 0.08 + UP * tall * 0.3], 0.12)
    part.done()


def rim(name, turn, flat):
    part = Part(name, (0.0, 0.0, 0.0))  # noqa: F821
    for k in range(18):
        out, along = way(k, 18, turn)
        size = (RNG.uniform(0.95, 1.3), RNG.uniform(0.34, 0.6) * flat, RNG.uniform(0.5, 0.72))  # noqa: F821
        part.rock(out * (POOL + 0.12) + UP * 0.02, size, 0.95, turn=Matrix.Rotation(TAU * (k + turn) / 18, 4, "Y"), n=10)  # noqa: F821
    part.done()


reset()  # noqa: F821
STONE = material("ground_mid", name="Well_Stone")  # noqa: F821
CRACK = LIGHT = material("honor", glow=2.0, name="Well_Light")  # noqa: F821
RNG = random.Random(140)  # noqa: F821
for which in range(MANY):
    slab(which)
    horn(which)
    stump(which)
rim("SlabRim", 0.5, 1.0)
rim("HornRim", 0.25, 1.25)
rim("StumpRim", 0.0, 0.8)
export_glb(os.path.join(MODELS, "kit_well.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_well", "kit_well.blend"))  # noqa: F821
for thing in bpy.data.objects:  # noqa: F821
    thing.location.x += {"S": 0.0, "H": 13.0, "T": 26.0}["T" if thing.name.startswith("Stump") else thing.name[0]]
inspect("kit_well", "front", target=(13.0, 0.0, 1.0), width=40.0, yaw=-14.0, pitch=-26.0, size=(1200, 420))  # noqa: F821
