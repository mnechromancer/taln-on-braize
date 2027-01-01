# Blender 5.2. Builds the four-kit run's three Fortresses (P2-63) and exports game/art/models/kit_fort_<kind>.glb.
#
# A great column split down the middle by what burns in it, a hood of rocks for its eye, and nine stones round it that
# lean in. The nine are its Health: KitFort lets one of them fall for every ninth it loses, and a lit stump is left. The
# two halves lean apart as it goes. Three kinds of the same thing, so a road doesn't have the same one twice.
#
# And all of that in three kinds of rock (P2-160), the ones the Well's stones come in (kit_well): spikes (a, b, c), tusks
# that bend in over it (horn_a, _b, _c) and columns that are cut off (stump_a, _b, _c). Which one a map has says its land.
#
# Every part is its own object with its origin where it turns: Half1 and Half2 at their outer foot, Stone1 to Stone9 at
# theirs, Crown in its middle. Core, Hood and Stumps stay where they are. Materials the code reads: Fort_Stone,
# Fort_Crack, Fort_Light. COLOR_0's red is a stone's own shade. Modelled in Godot's frame (godot_frame.py): origin on the
# ground, its front and its eye toward +Z, 2.4 m to its edge and 7 m high as KitFoeStone's cylinder is.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 1800
# Where its eye is (build_kit_run.gd, OUTPOST).
EYE = V((0.0, 4.6, 2.3))
STONES = 9
# Heights the column's rings are at, as a share of it, and how wide it is there.
RINGS = ((0.0, 2.02), (0.16, 1.86), (0.4, 1.66), (0.66, 1.5), (0.86, 1.36), (1.0, 1.02))


def nine(angle, wide, y):
    """A place on the column's outline: nine-sided, so its corners stand out."""
    step = TAU / 9.0  # noqa: F821
    off = (angle + step * 0.5) % step - step * 0.5
    r = wide * math.cos(step * 0.5) / math.cos(off)  # noqa: F821
    return V((math.sin(angle) * r, y, math.cos(angle) * r))  # noqa: F821


def half(name, side, tall, jag, cut, wider=1.0, splinters=True):
    """One half of the column, side -1 or 1. jag: how far off the middle the split is at each ring. cut: how much its
    top slants."""
    part = Part(name, (side * 1.7, 0.0, 0.0))  # noqa: F821
    rings = []
    for k, (up, wide) in enumerate(RINGS):
        y = tall * up
        x = jag[k] + side * (0.13 + 0.1 * up)
        ring = []
        # From the front of the split round the outside to the back of it.
        for i in range(7):
            a = side * math.pi * (i + 0.5) / 7.0  # noqa: F821
            p = nine(a, wide * wider * RNG.uniform(0.97, 1.03), y)  # noqa: F821
            if k == len(RINGS) - 1:
                p.y += cut * (abs(p.x) / wide - 0.6) + RNG.uniform(-0.25, 0.25)  # noqa: F821
            if (p.x - x) * side < 0.12:
                p.x = x + side * 0.12
            ring.append(part.m.bm.verts.new(p))
        for z in (-0.92, -0.05, 0.92):
            ring.append(part.m.bm.verts.new(V((x + RNG.uniform(-0.05, 0.05), y - (cut * 0.6 if k == len(RINGS) - 1 else 0.0), z * wide * wider))))  # noqa: F821
        rings.append(ring)
    n = len(rings[0])
    for k, (a, b) in enumerate(zip(rings, rings[1:])):
        # A course of the column is one shade, so it looks laid and not poured.
        tone = part._tone((0.82, 1.0, 0.88, 1.06, 0.94)[k])
        part.m._tag([part.m.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])) for i in range(n)], STONE, tone)  # noqa: F821
    part.m._tag([part.m.bm.faces.new(list(reversed(rings[0]))), part.m.bm.faces.new(rings[-1])], STONE, part._tone(1.1))  # noqa: F821
    if not splinters:
        return part
    # What has already come loose on it.
    for up in (0.3, 0.62, 0.9):
        a = side * RNG.uniform(0.9, 2.2)  # noqa: F821
        part.rock(nine(a, 1.5, tall * up), (0.7, 0.55, 0.7), 0.95, n=10)
    # Splinters at its top, up and away from the split.
    for i in range(3):
        foot = nine(side * (0.7 + 0.75 * i), 0.8, tall * 0.93)
        part.shard(foot, foot + V((side * RNG.uniform(0.15, 0.4), RNG.uniform(0.9, 1.7), RNG.uniform(-0.3, 0.3))), 0.27, 1.0, n=4)  # noqa: F821
    return part.done()


def prism(part, at, r, low, high, tone=1.0, slant=0.14):
    """One of six sides from this height to that one, cut off a little aslant."""
    spin = RNG.uniform(-0.12, 0.12)  # noqa: F821
    tilt = V((RNG.uniform(-slant, slant), 0.0, RNG.uniform(-slant, slant)))  # noqa: F821
    points = []
    for k in range(6):
        t = spin + TAU * k / 6.0  # noqa: F821
        d = V((math.cos(t), 0.0, math.sin(t)))  # noqa: F821
        points.append(V((at[0], low, at[1])) + d * r * 1.04)
        points.append(V((at[0], high + d.dot(tilt), at[1])) + d * r)
    verts = [part.m.bm.verts.new(p) for p in points]
    made = bmesh.ops.convex_hull(part.m.bm, input=verts)  # noqa: F821
    part.m._tag([f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid], STONE, part._tone(tone))  # noqa: F821


def half_of_tusks(name, side, tall, jag, slant):
    """Slimmer, with three ribs up its outside that go on over its top."""
    part = half(name, side, tall * 0.92, jag, slant * 0.5, 0.84, False)
    for i, a in enumerate((0.75, 1.55, 2.4)):
        way = V((side * math.sin(a), 0.0, math.cos(a)))  # noqa: F821
        long = tall * (1.12, 1.24, 1.05)[i]
        part.bow([way * r + V((0.0, long * up, 0.0)) for up, r in ((0.0, 1.95), (0.34, 1.86), (0.68, 1.62), (0.88, 1.3), (1.0, 0.72))], 0.38, 0.09, 1.08, n=4)
    return part.done()


def half_of_columns(name, side, tall, jag):
    """Six columns side by side, the higher ones at the back."""
    part = Part(name, (side * 1.7, 0.0, 0.0))  # noqa: F821
    for x, z, r, share in ((0.72, 1.02, 0.55, 0.62), (0.78, 0.02, 0.6, 0.93), (0.72, -0.98, 0.56, 1.0), (1.5, 0.62, 0.5, 0.5), (1.56, -0.4, 0.52, 0.76), (1.22, -1.3, 0.44, 0.6)):
        prism(part, (side * x, z), r, 0.0, tall * share * RNG.uniform(0.94, 1.06), (0.86, 1.0, 1.06, 0.92, 0.98, 0.84)[int(z * 7) % 6])  # noqa: F821
    return part.done()


def tusk(part, foot, out, along, high, side):
    """One of the nine: up and out, then in over the others."""
    bent = ((0.0, 0.06), (0.26, 0.2), (0.54, 0.16), (0.8, -0.12), (1.0, -0.5))
    part.bow([foot + V((0.0, 0.3 + (high - 0.3) * up, 0.0)) + out * off * high * 0.42 + along * side * 0.16 * math.sin(up * 3.0) for up, off in bent],  # noqa: F821
             0.54, 0.07, 1.0, n=5)


def bundle(part, foot, out, along, high, side):
    """One of the nine: three columns, the highest one inside."""
    for off, r, share, tone in ((V((0.0, 0.0, 0.0)), 0.5, 0.92, 1.02), (along * side * 0.66 + out * 0.14, 0.38, 0.6, 0.9), (out * 0.62 - along * side * 0.3, 0.36, 0.42, 0.84)):
        at = foot + off
        prism(part, (at.x, at.z), r, 0.28, high * share, tone, 0.1)


def hood_of_tusks(hood):
    for s in (-1, 1):
        hood.bow([(s * 0.8, 5.5, 1.3), (s * 1.7, 5.85, 1.75), (s * 2.2, 6.8, 1.8), (s * 1.95, 7.9, 1.45)], 0.4, 0.07, 1.06, n=4)
        hood.bow([(s * 0.75, 3.85, 1.7), (s * 1.0, 3.2, 2.05), (s * 0.62, 2.5, 2.2)], 0.26, 0.05, 1.0, n=4)


def hood_of_columns(hood):
    for x, r, low, high in ((-0.82, 0.46, 5.1, 6.35), (0.0, 0.52, 5.22, 6.8), (0.84, 0.46, 5.06, 6.15)):
        prism(hood, (x, 1.62), r, low, high, 1.08)
    for s in (-1, 1):
        prism(hood, (s * 1.12, 1.5), 0.4, 2.5 + 0.3 * s, 5.5, 0.98)
    prism(hood, (0.0, 1.62), 0.5, 2.75, 3.95, 0.9)


def build(kind, tall, slants, heights, crown):
    rock = kind[:-2]
    jag = [0.0] + [RNG.uniform(-0.28, 0.28) for _ in RINGS[2:]] + [0.0]  # noqa: F821
    core = Part("Core", (0.0, 0.0, 0.0))  # noqa: F821
    low = min(tall)
    for k in range(len(RINGS) - 1):
        a, b = RINGS[k], RINGS[k + 1]
        for z in (-0.5, 0.5):
            core.core((jag[k], low * a[0], z * a[1]), (jag[k + 1], low * b[0] * 0.97, z * b[1]), 0.62, 0.5, 5)
    core.done()
    for name, side, i in (("Half1", 1, 0), ("Half2", -1, 1)):
        if rock == "horn":
            half_of_tusks(name, side, tall[i], jag, slants[i])
        elif rock == "stump":
            half_of_columns(name, side, tall[i], jag)
        else:
            half(name, side, tall[i], jag, slants[i])

    # Rocks round its eye, the lowest a lip and the highest a brow, and dark between them.
    hood = Part("Hood", EYE)  # noqa: F821
    hood.rock((0.0, 4.6, 0.95), (1.5, 2.0, 1.2), 0.5)
    if rock == "stump":
        hood_of_columns(hood)
    else:
        hood.rock((0.0, 5.62, 1.65), (2.0, 0.8, 1.7), 1.12, turn(0, 16, RNG.uniform(-6, 6)))  # noqa: F821
        for s in (-1, 1):
            hood.rock((s * 0.95, 4.65, 1.6), (0.72, 1.6, 1.3), 0.96, turn(0, 0, s * 12))  # noqa: F821
            if not rock:
                hood.shard((s * 0.8, 5.6, 1.7), (s * 1.25, 6.75, 1.9), 0.26, 1.05, n=4)
        hood.rock((0.0, 3.6, 1.55), (1.45, 0.7, 1.35), 0.9, turn(0, -14, 0))  # noqa: F821
        if rock == "horn":
            hood_of_tusks(hood)
        else:
            hood.shard((0.0, 3.5, 1.7), (0.1, 2.3, 1.75), 0.34, 0.85, n=4)
    # Half asleep in there: a player sees where it will open.
    hood.slit(-0.42, 4.6, 0.95, 0.24, 8)
    hood.slit(0.42, 4.6, 0.95, 0.24, 8)
    hood.done()

    stumps = Part("Stumps", (0.0, 0.0, 0.0))  # noqa: F821
    for i in range(STONES):
        # None right before its eye. Alike and none quite straight, as everything here in nines.
        a = TAU * (i + 0.5) / STONES + RNG.uniform(-0.05, 0.05)  # noqa: F821
        out = V((math.sin(a), 0.0, math.cos(a)))  # noqa: F821
        along = V((math.cos(a), 0.0, -math.sin(a)))  # noqa: F821
        foot = out * 2.62
        high = heights[i]
        lean = (V((0.0, 1.0, 0.0)) - out * RNG.uniform(0.2, 0.3) + along * RNG.uniform(-0.1, 0.1)).normalized()  # noqa: F821
        stone = Part(f"Stone{i + 1}", foot + out * 0.45 + V((0.0, 0.32, 0.0)))  # noqa: F821
        wide = RNG.uniform(0.5, 0.62)  # noqa: F821
        side = 1 if i % 2 else -1
        if rock == "horn":
            tusk(stone, foot, out, along, high, side)
        elif rock == "stump":
            bundle(stone, foot, out, along, high, side)
        else:
            # Two blocks and a point: one can see it was a column once.
            cuts = (0.3, high * RNG.uniform(0.42, 0.55), high * 0.8)  # noqa: F821
            stone.m._tag(_strut_faces(stone.m, foot + lean * cuts[0], foot + lean * cuts[1], wide, wide * 0.9, 6), STONE, stone._tone(0.92))  # noqa: F821
            nudge = along * RNG.uniform(-0.1, 0.1) + out * RNG.uniform(-0.05, 0.1)  # noqa: F821
            stone.shard(foot + lean * cuts[1] + nudge, foot + lean * high + nudge, wide * 0.92, 1.06, n=6, waist=RNG.uniform(0.45, 0.75))  # noqa: F821
        stone.done()
        # What is left where one broke off, red on top.
        stumps.rock(foot + V((0.0, 0.05, 0.0)), (1.25, 0.72, 1.25), 0.85, n=12)
        stumps.m._tag(_strut_faces(stumps.m, foot + V((0.0, 0.1, 0.0)), foot + lean * 0.42, wide * 0.85, wide * 0.72, 6), CRACK, (1.0, 0.0, 0.0, 1.0))  # noqa: F821
    stumps.done()

    top = max(tall) + 1.7
    shown = Part("Crown", (0.0, top, 0.0))  # noqa: F821
    for i in range(crown):
        a = TAU * i / crown  # noqa: F821
        at = V((math.sin(a) * 0.62, top, math.cos(a) * 0.62)) if crown > 1 else V((0.0, top, 0.0))  # noqa: F821
        long = 0.85 if crown > 1 else 1.1
        shown.shard(at - V((0.0, 0.1, 0.0)), at + V((0.0, long, 0.0)), 0.24, n=4, mat=LIGHT, waist=0.12)
        shown.shard(at + V((0.0, 0.1, 0.0)), at - V((0.0, long * 1.3, 0.0)), 0.24, n=4, mat=LIGHT, waist=0.12)
    shown.done()


# kind: how tall its halves are, how their tops slant, how high its nine stones are, what floats over it.
KINDS = {
    "a": ((7.5, 6.2), (0.9, 0.5), (2.6, 4.3, 3.4, 5.0, 3.7, 4.6, 3.1, 4.4, 2.9), 3),
    "b": ((6.4, 7.2), (-0.7, 1.0), (3.6, 3.0, 5.2, 3.5, 4.4, 3.2, 5.0, 3.3, 3.4), 1),
    "c": ((6.9, 6.8), (1.4, 1.4), (2.4, 3.4, 4.1, 4.7, 5.2, 4.7, 4.1, 3.4, 2.4), 9),
}
KINDS.update({f"{rock}_{kind}": (*of[:3], min(of[3], 4)) for rock in ("horn", "stump") for kind, of in list(KINDS.items())})
for number, (kind, (tall, slants, heights, crown)) in enumerate(KINDS.items()):
    reset()  # noqa: F821
    STONE = material("ground_mid", name="Fort_Stone")  # noqa: F821
    CRACK = material("threat", glow=2.0, name="Fort_Crack")  # noqa: F821
    LIGHT = material("threat", glow=2.0, name="Fort_Light")  # noqa: F821
    RNG = random.Random(9 + number)  # noqa: F821
    build(kind, tall, slants, heights, crown)
    export_glb(os.path.join(MODELS, f"kit_fort_{kind}.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_fort", f"kit_fort_{kind}.blend"))  # noqa: F821
    inspect("kit_fort", kind, target=(0.0, 0.0, 4.2), width=11.5, yaw=-28.0, pitch=-14.0, size=(480, 480))  # noqa: F821
