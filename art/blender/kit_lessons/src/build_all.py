# Blender 5.2. Builds what stands at a place on Roshar for each lesson he has taught there (P2-174, spec v2.85) and
# exports game/art/models/kit_lessons.glb. KitTaught sets them out; nothing of it is in anybody's way.
#
# Forge: a hearth with coals, a block to beat on and what they have made. Rack: what they have made more of.
# Awning: a cloth over four poles, a bed and a bowl under it. Cot: one more bed.
# Cellar: a hatch in the ground, one half of it open. Tablets: two slabs they write on. Tablets2: one more.
# Fire: a basket of wood on three poles. Flame: what burns in it, once somebody has lit it.
#
# Each stands on the ground with its origin in its middle and looks toward +Z. Modelled in Godot's frame
# (godot_frame.py): x right, y up, z toward whoever looks. Materials the code reads: Les_Coal and Les_Flame glow.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 3200


def turn3(x=0.0, y=0.0, z=0.0):
    return Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X") @ Matrix.Rotation(math.radians(z), 4, "Z")  # noqa: F821


def box(part, mat, at, size, turned=None):
    """A box of size (x, y, z) in Godot's frame, its middle at `at`."""
    part.m.cube(mat, size, at, turned)


def pole(part, mat, a, b, r, n=5):
    strut(part.m, mat, a, b, r, r * 0.85, n=n)  # noqa: F821


def blade(part, at, long, wide, turned):
    """A leaf of bronze, its foot at `at`."""
    m = Matrix.Translation(at) @ turned  # noqa: F821
    new = part.m.bm.verts.new
    rim = [(0.0, 0.0), (wide * 0.5, long * 0.35), (wide * 0.36, long * 0.75), (0.0, long), (-wide * 0.36, long * 0.75), (-wide * 0.5, long * 0.35)]
    mid = V((0.0, long * 0.45, 0.0))  # noqa: F821
    front, back = new(m @ (mid + V((0.0, 0.0, wide * 0.22)))), new(m @ (mid - V((0.0, 0.0, wide * 0.22))))  # noqa: F821
    ring = [new(m @ V((x, y, 0.0))) for x, y in rim]  # noqa: F821
    faces = []
    for i in range(len(ring)):
        j = (i + 1) % len(ring)
        faces.append(part.m.bm.faces.new((ring[i], ring[j], front)))
        faces.append(part.m.bm.faces.new((ring[j], ring[i], back)))
    part.m._tag(faces, BRONZE)


def forge():
    p = Part("Forge", (0.0, 0.0, 0.0))  # noqa: F821
    # The hearth: a ring of stones, open toward whoever works at it, and a back wall that keeps the wind off.
    for i in range(7):
        a = math.radians(-120 + i * 40)  # noqa: F821
        p.rock((-0.6 + math.sin(a) * 0.82, 0.32, -0.1 - math.cos(a) * 0.72), (0.62, 0.66, 0.56), 1.0, turn3(0, i * 50, 0), n=9, rough=0.12)
    p.rock((-0.6, 0.85, -0.98), (1.5, 1.5, 0.5), 0.9, turn3(-6), n=14, rough=0.12)
    p.rock((-0.6, 0.3, -0.12), (1.15, 0.34, 0.95), 1.0, n=12, mat=COAL, rough=0.1)
    # What he beats it on, and the hammer.
    p.rock((1.05, 0.34, 0.35), (0.7, 0.72, 0.6), 1.05, n=11, rough=0.1)
    box(p, BRONZE_DARK, (1.05, 0.76, 0.35), (0.74, 0.16, 0.42))
    pole(p, WOOD, (0.86, 0.93, 0.42), (1.32, 0.9, 0.2), 0.035)
    box(p, BRONZE_DARK, (0.86, 0.93, 0.42), (0.14, 0.16, 0.3), turn3(0, 25, 0))
    # Three of what he has made, against the wall.
    for i, x in enumerate((0.35, 0.68, 0.98)):
        blade(p, (x, 0.02, -0.55), 1.35 - i * 0.12, 0.27, turn3(-14, 6 - i * 8, 4 - i * 5))
    p.done()


def rack():
    p = Part("Rack", (0.0, 0.0, 0.0))  # noqa: F821
    for x in (-1.1, 1.1):
        pole(p, WOOD, (x, 0.0, 0.25), (x, 1.5, -0.05), 0.06)
        pole(p, WOOD, (x, 0.0, -0.4), (x, 1.2, -0.02), 0.05)
    pole(p, WOOD, (-1.25, 1.32, 0.0), (1.25, 1.32, 0.0), 0.05)
    for i in range(6):
        x = -0.9 + i * 0.36
        pole(p, WOOD, (x + 0.03, 0.02, 0.5), (x, 1.75, -0.02), 0.032, n=4)
        blade(p, (x, 1.7, -0.01), 0.5, 0.18, turn3(-16, 0, 0))
    for x in (-0.62, 0.5):
        # A round shield leaning on it.
        m = Matrix.Translation((x, 0.42, 0.62)) @ turn3(-20)  # noqa: F821
        p.m.lathe(CLOTH, [(0.0, -0.05), (0.42, -0.02), (0.42, 0.03), (0.12, 0.08)], 9, m)
        p.m.lathe(BRONZE, [(0.13, 0.07), (0.1, 0.14), (0.0, 0.17)], 7, m)
    p.done()


def bed(p, x, z, turned=0.0):
    m = Matrix.Translation((x, 0.0, z)) @ turn3(0, turned, 0)  # noqa: F821
    for sx in (-0.38, 0.38):
        strut(p.m, WOOD, m @ V((sx, 0.42, -0.95)), m @ V((sx, 0.42, 0.95)), 0.05, 0.05, n=4)  # noqa: F821
        for sz in (-0.8, 0.8):
            strut(p.m, WOOD, m @ V((sx, 0.0, sz)), m @ V((sx, 0.45, sz)), 0.045, 0.045, n=4)  # noqa: F821
    p.m.cube(LINEN, (0.72, 0.1, 1.78), m @ V((0.0, 0.45, 0.0)), turn3(0, turned, 0))  # noqa: F821
    p.m.cube(LINEN, (0.5, 0.16, 0.34), m @ V((0.0, 0.55, -0.68)), turn3(0, turned, 0))  # noqa: F821
    p.m.cube(CLOTH, (0.76, 0.06, 0.9), m @ V((0.0, 0.52, 0.42)), turn3(0, turned, 0))  # noqa: F821


def awning():
    p = Part("Awning", (0.0, 0.0, 0.0))  # noqa: F821
    # The cloth hangs a little between its poles, higher in front.
    high = {(-1, 1): 2.35, (1, 1): 2.45, (-1, -1): 1.75, (1, -1): 1.8}
    for (sx, sz), y in high.items():
        pole(p, WOOD, (sx * 1.62, 0.0, sz * 1.25), (sx * 1.5, y + 0.12, sz * 1.15), 0.055)
    new = p.m.bm.verts.new
    n = 4
    for under in (0.0, -0.05):
        grid = []
        for i in range(n + 1):
            row = []
            for k in range(n + 1):
                u, v = i / n, k / n
                y = (high[(-1, -1)] * (1 - u) + high[(1, -1)] * u) * (1 - v) + (high[(-1, 1)] * (1 - u) + high[(1, 1)] * u) * v
                y -= 0.3 * math.sin(math.pi * u) * math.sin(math.pi * v) + 0.06 * math.sin(math.pi * u)  # noqa: F821
                row.append(new(V((-1.72 + 3.44 * u, y + under, -1.32 + 2.64 * v))))  # noqa: F821
            grid.append(row)
        for i in range(n):
            for k in range(n):
                ring = (grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k])
                p.m._tag([p.m.bm.faces.new(ring if under == 0.0 else tuple(reversed(ring)))], LINEN if i % 2 == 0 else CLOTH)
    # A front edge that hangs down.
    for i in range(4):
        x = -1.72 + 0.86 * i + 0.43
        box(p, LINEN if i % 2 == 0 else CLOTH, (x, 2.22, 1.33), (0.82, 0.3, 0.04))
    bed(p, -0.72, -0.1)
    # A stand with a bowl on it.
    box(p, WOOD, (0.55, 0.38, -0.55), (0.55, 0.76, 0.45))
    p.m.lathe(STONE, [(0.1, 0.0), (0.24, 0.14), (0.2, 0.14), (0.0, 0.06)], 7, Matrix.Translation((0.55, 0.77, -0.55)) @ turn3(-90))  # noqa: F821
    p.done()


def cot():
    p = Part("Cot", (0.0, 0.0, 0.0))  # noqa: F821
    bed(p, 0.0, 0.0)
    p.done()


def cellar():
    p = Part("Cellar", (0.0, 0.0, 0.0))  # noqa: F821
    # A frame of stones, higher at the back, the hole in it black, one door shut and one thrown open.
    for sx in (-1, 1):
        p.rock((sx * 0.98, 0.18, 0.0), (0.34, 0.46, 1.9), 0.95, turn3(0, sx * 3, 0), n=12, rough=0.1)
    p.rock((0.0, 0.3, -0.92), (2.1, 0.66, 0.36), 1.0, n=13, rough=0.1)
    p.rock((0.0, 0.08, 0.92), (2.0, 0.26, 0.3), 1.05, n=11, rough=0.1)
    box(p, DARK, (0.0, 0.2, 0.0), (1.66, 0.1, 1.7), turn3(10))
    # Boards of the one that is shut.
    for i in range(3):
        box(p, WOOD, (-0.68 + i * 0.27, 0.36, 0.0), (0.25, 0.07, 1.72), turn3(10, 0, 0))
    box(p, WOOD_DARK, (-0.41, 0.41, 0.1), (0.8, 0.05, 0.14), turn3(10))
    # And of the open one, leaning on its stone.
    for i in range(3):
        box(p, WOOD, (1.12 + i * 0.12, 0.52 + i * 0.25, 0.0), (0.07, 0.27, 1.72), turn3(6, 0, -26))
    box(p, WOOD_DARK, (1.19, 0.8, 0.1), (0.06, 0.8, 0.14), turn3(6, 0, -26))
    p.done()


def tablet(p, x, z, high, wide, turned, tone):
    """A slab they write on, leaning back on two poles. Wider than high and with square corners, or it is a grave."""
    lean = -16
    m = Matrix.Translation((x, 0.42, z)) @ turn3(lean, turned, 0)  # noqa: F821
    chip = 0.16
    outline = [(-wide * 0.5, 0.0), (wide * 0.5, 0.0), (wide * 0.5, high - chip), (wide * 0.5 - chip, high), (-wide * 0.5, high * 0.98)]
    new = p.m.bm.verts.new
    front = [new(m @ V((a, b, 0.07))) for a, b in outline]  # noqa: F821
    back = [new(m @ V((a, b, -0.07))) for a, b in outline]  # noqa: F821
    faces = [p.m.bm.faces.new(front), p.m.bm.faces.new(list(reversed(back)))]
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        faces.append(p.m.bm.faces.new((back[i], back[j], front[j], front[i])))
    p.m._tag(faces, STONE, p._tone(tone))
    for sx in (-0.36, 0.36):
        strut(p.m, WOOD, m @ V((sx * wide, -0.44, 0.13)), m @ V((sx * wide, high * 0.9, -0.12)), 0.05, 0.045, n=4)  # noqa: F821
        strut(p.m, WOOD, V((x, 0.0, z)) + turn3(0, turned, 0) @ V((sx * wide, 0.0, -0.75)), m @ V((sx * wide, high * 0.8, -0.1)), 0.045, 0.04, n=4)  # noqa: F821
    p.m.cube(WOOD, (wide * 0.96, 0.08, 0.18), m @ V((0.0, -0.04, 0.03)), turn3(lean, turned, 0))  # noqa: F821
    # Rows of signs. The last one is only begun.
    rows = int(high / 0.2) - 1
    for r in range(rows):
        at, end = -wide * 0.42, wide * (0.4 if r < rows - 1 else -0.1)
        while at < end:
            w = RNG.choice((0.07, 0.11, 0.18))  # noqa: F821
            p.m.cube(BONE, (w, 0.09, 0.03), m @ V((at + w * 0.5, high * 0.88 - r * 0.2, 0.075)), turn3(lean, turned, 0))  # noqa: F821
            at += w + 0.06


def tablets(name, which):
    p = Part(name, (0.0, 0.0, 0.0))  # noqa: F821
    for one in which:
        tablet(p, *one)
    if name == "Tablets":
        # Somebody sits here to write.
        p.rock((-0.2, 0.2, 1.15), (0.6, 0.42, 0.5), 0.9, n=10, rough=0.1)
    p.done()


def fire():
    p = Part("Fire", (0.0, 0.0, 0.0))  # noqa: F821
    top = V((0.0, 3.1, 0.0))  # noqa: F821
    for i in range(3):
        a = TAU * i / 3 + 0.5  # noqa: F821
        out = V((math.sin(a), 0.0, math.cos(a)))  # noqa: F821
        pole(p, WOOD, out * 0.85, top + out * -0.16 + V((0.0, 0.25, 0.0)), 0.07)  # noqa: F821
    # The basket, and wood in it.
    p.m.lathe(BRONZE_DARK, [(0.2, 0.0), (0.5, 0.42), (0.44, 0.42), (0.0, 0.1)], 7, Matrix.Translation((0.0, 3.05, 0.0)) @ turn3(-90))  # noqa: F821
    for i in range(6):
        a = TAU * i / 6  # noqa: F821
        pole(p, WOOD_DARK, (math.sin(a) * 0.3, 3.18, math.cos(a) * 0.3), (math.sin(a + 2.6) * 0.3, 3.85, math.cos(a + 2.6) * 0.3), 0.055, n=4)  # noqa: F821
    p.done()
    f = Part("Flame", (0.0, 3.4, 0.0))  # noqa: F821
    for (x, z, high, r) in ((0.0, 0.0, 1.5, 0.3), (0.24, 0.06, 0.95, 0.2), (-0.2, 0.14, 1.05, 0.2), (-0.02, -0.24, 0.85, 0.2)):
        f.shard((x, 3.3, z), (x * 0.4, 3.3 + high, z * 0.4), r, 1.0, n=5, mat=FLAME, waist=0.3)
    f.done()


reset()  # noqa: F821
STONE = material("rock", name="Les_Stone")  # noqa: F821
WOOD = material("crem", name="Les_Wood")  # noqa: F821
WOOD_DARK = material("crem", name="Les_WoodDark", shade=0.7)  # noqa: F821
DARK = material("storm", name="Les_Dark", shade=0.4)  # noqa: F821
CLOTH = material("cloth", name="Les_Cloth")  # noqa: F821
LINEN = material("day_low", name="Les_Linen")  # noqa: F821
BONE = material("bone", name="Les_Bone")  # noqa: F821
BRONZE = material("stoneward_light", name="Les_Bronze")  # noqa: F821
BRONZE_DARK = material("stoneward_dark", name="Les_BronzeDark")  # noqa: F821
COAL = material("agony_dark", glow=1.0, name="Les_Coal")  # noqa: F821
FLAME = material("agony_light", glow=1.0, name="Les_Flame")  # noqa: F821
RNG = random.Random(174)  # noqa: F821
forge()
rack()
awning()
cot()
cellar()
tablets("Tablets", ((-0.9, 0.0, 1.0, 1.55, 12.0, 1.0), (0.95, 0.0, 1.2, 1.7, -14.0, 1.1)))
tablets("Tablets2", ((0.0, 0.0, 1.1, 1.8, 0.0, 1.05),))
fire()
export_glb(os.path.join(MODELS, "kit_lessons.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_lessons", "kit_lessons.blend"))  # noqa: F821
# Beside each other for the picture only.
for k, name in enumerate(("Forge", "Rack", "Awning", "Cot", "Cellar", "Tablets", "Tablets2", "Fire")):
    bpy.data.objects[name].location.x = k * 3.3 - 11.5
bpy.data.objects["Flame"].location.x = 7 * 3.3 - 11.5
inspect("kit_lessons", "front", target=(0.0, 0.0, 1.2), width=28.0, yaw=-18.0, pitch=-20.0, size=(1400, 420))  # noqa: F821
