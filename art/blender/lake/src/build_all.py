# Blender 5.2. Builds what stands and lies in the lake (P2-74), the four-kit run's fifth map on Roshar, and exports
# game/art/models/lake.glb: huts on stilts whose roofs are old boats turned over, a rack with fish on it, a pole that
# says where the way is, a flat boat, a basket and a fish. Our own shapes: nobody's picture or model is in it.
#
# Every one is its own object with its origin on the ground under its middle; KitLake places copies of them. Modelled
# in Godot's frame (godot_frame.py), front toward -Z.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 4000
V = Vector  # noqa: F821


class Piece:
    def __init__(self, name):
        self.m = Mesh(name)  # noqa: F821

    def box(self, mat, at, size, turn=None):
        """A box with its middle there (width, height, depth)."""
        turn = turn or Matrix.Identity(4)  # noqa: F821
        c = [self.m.bm.verts.new(V(at) + turn @ V((x * size[0] * 0.5, y * size[1] * 0.5, z * size[2] * 0.5)))
             for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        self.m._tag([self.m.bm.faces.new([c[i] for i in f]) for f in
                     ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))], mat)
        return self

    def beam(self, mat, a, b, r0, r1=None, n=5):
        strut(self.m, mat, a, b, r0, r1 or r0, n=n)  # noqa: F821
        return self

    def hull(self, mat, inside, at, long, wide, high, over=False, rise=0.28):
        """A flat boat, square at both ends, its ends higher than its middle. over: turned over, as a roof."""
        s = -1.0 if over else 1.0
        out, rim, floor = [], [], []
        cuts = (-0.5, -0.36, -0.12, 0.12, 0.36, 0.5)
        for t in cuts:
            up = rise * (abs(t) * 2.0) ** 2.2 * high * 1.6
            w = wide * (1.0 - 0.42 * (abs(t) * 2.0) ** 3)
            x = t * long
            low = [(x, up, -w * 0.36), (x, up, w * 0.36)]
            top = [(x * 1.05, high + up * 0.8, -w * 0.5), (x * 1.05, high + up * 0.8, w * 0.5)]
            inner = [(x, up + high * 0.32, -w * 0.33), (x, up + high * 0.32, w * 0.33)]
            place = lambda p: self.m.bm.verts.new((at[0] + p[0], at[1] + s * p[1], at[2] + p[2]))  # noqa: E731
            out.append([place(p) for p in (top[0], low[0], low[1], top[1])])
            rim.append([place((p[0] * 0.96, p[1], p[2] * 0.86)) for p in top])
            floor.append([place(p) for p in inner])
        new = self.m.bm.faces.new
        shell, well = [], []
        for i in range(len(cuts) - 1):
            a, b = out[i], out[i + 1]
            shell += [new((a[k], a[k + 1], b[k + 1], b[k])) for k in range(3)]
            shell += [new((a[0], b[0], rim[i + 1][0], rim[i][0])), new((b[3], a[3], rim[i][1], rim[i + 1][1]))]
            well += [new((rim[i][0], rim[i + 1][0], floor[i + 1][0], floor[i][0])), new((floor[i][0], floor[i + 1][0], floor[i + 1][1], floor[i][1])),
                     new((floor[i][1], floor[i + 1][1], rim[i + 1][1], rim[i][1]))]
        for i in (0, -1):
            shell += [new(out[i]), new((out[i][0], rim[i][0], rim[i][1], out[i][3]))]
            well.append(new((rim[i][0], floor[i][0], floor[i][1], rim[i][1])))
        self.m._tag(shell, mat)
        self.m._tag(well, inside)
        return self

    def done(self):
        bmesh.ops.recalc_face_normals(self.m.bm, faces=self.m.bm.faces)  # noqa: F821
        bmesh.ops.transform(self.m.bm, matrix=TO_BLENDER, verts=self.m.bm.verts)  # noqa: F821
        return self.m.finish(origin=(0.0, 0.0, 0.0))


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 4, axis)  # noqa: F821


FLOOR = 1.15


def hut(name, wide, roofs):
    """A room of reed mats on a floor over the water."""
    p = Piece(name)
    deep = 3.0
    for x in ([-1, 1] if wide < 5 else [-1, 0, 1]):
        for z in (-1, 1):
            p.beam(WOOD_DARK, (x * (wide * 0.5 + 0.35), 0.0, z * 1.9), (x * (wide * 0.5 + 0.2), FLOOR + 0.1, z * 1.75), 0.15, 0.12)
    # Planks, no two as long.
    n = int((wide + 1.4) / 0.62)
    for i in range(n):
        x = -(wide + 1.1) * 0.5 + (i + 0.5) * (wide + 1.1) / n
        p.box(WOOD if i % 2 else WOOD_DARK, (x, FLOOR, RNG.uniform(-0.25, 0.05)), ((wide + 1.1) / n - 0.05, 0.14, 4.3 + RNG.uniform(-0.3, 0.3)))
    # Mats: lighter and darker ones side by side.
    sides = int(wide / 0.8)
    for i in range(sides):
        x = -wide * 0.5 + (i + 0.5) * wide / sides
        for z, mat in ((-deep * 0.5 + 0.35, REED if i % 2 else REED_DARK), (deep * 0.5, REED_DARK if i % 2 else REED)):
            if z < 0 and i == sides // 2:
                p.box(DARK, (x, FLOOR + 0.85, z + 0.16), (wide / sides, 1.55, 0.06))
                p.box(CLOTH, (x - wide / sides * 0.22, FLOOR + 0.98, z - 0.02), (wide / sides * 0.5, 1.3, 0.07), turn("Y", 6))
                continue
            p.box(mat, (x, FLOOR + 0.9, z), (wide / sides - 0.02, 1.7, 0.12))
    for s in (-1, 1):
        for i in range(3):
            p.box(REED if i % 2 else REED_DARK, (s * wide * 0.5, FLOOR + 0.9, -deep * 0.5 + 0.75 + i * 0.95), (0.12, 1.7, 0.9))
        for z in (-deep * 0.5 + 0.35, deep * 0.5):
            p.beam(WOOD_DARK, (s * wide * 0.5, FLOOR, z), (s * wide * 0.5, FLOOR + 1.95, z), 0.09, 0.08)
    # The roof: boats that have been out long enough, keel up, with stones on ropes to keep them there.
    for i in range(roofs):
        x = (i - (roofs - 1) * 0.5) * (wide / roofs + 0.2)
        long = wide / roofs + 1.5
        p.hull(WOOD if i % 2 else WOOD_OLD, WOOD_DARK, (x, FLOOR + 2.95 + 0.12 * i, 0.15), long, 4.6, 1.15, over=True, rise=0.2)
        for s in (-1, 1):
            p.beam(ROPE, (x + 0.5 * s, FLOOR + 2.96 + 0.12 * i, 0.15), (x + 0.5 * s, FLOOR + 1.62, -2.2), 0.035, n=4)
            p.box(STONE, (x + 0.5 * s, FLOOR + 1.45, -2.24), (0.3, 0.34, 0.28), turn("Y", 20 * s))
    # A ladder down to the ground.
    x = wide * 0.5 - 0.55
    for s in (-1, 1):
        p.beam(WOOD_DARK, (x + s * 0.27, 0.0, -2.95), (x + s * 0.27, FLOOR + 0.55, -2.15), 0.05, n=4)
    for i in range(4):
        t = 0.12 + i * 0.22
        p.beam(WOOD, (x - 0.27, t * 1.7, -2.95 + t * 0.8), (x + 0.27, t * 1.7, -2.95 + t * 0.8), 0.045, n=4)
    # Pots and a rolled net on the floor.
    drum(p.m, STONE, -wide * 0.5 + 0.2, -1.75, FLOOR + 0.07, FLOOR + 0.5, 0.2, 0.15, 7)  # noqa: F821
    p.beam(ROPE, (-0.9, FLOOR + 0.22, -1.8), (0.1, FLOOR + 0.22, -1.85), 0.16, n=6)
    return p.done()


def rack():
    p = Piece("Rack")
    for s in (-1, 1):
        p.beam(WOOD_DARK, (s * 1.5, 0.0, -0.55), (s * 1.42, 1.95, 0.05), 0.07, 0.06)
        p.beam(WOOD_DARK, (s * 1.5, 0.0, 0.55), (s * 1.42, 1.95, -0.05), 0.07, 0.06)
    for y, z in ((1.88, 0.0), (1.2, -0.24), (1.2, 0.24)):
        p.beam(WOOD, (-1.75, y, z), (1.75, y, z), 0.05, n=4)
        for i in range(8):
            if (i * 7 + int(y * 10)) % 5 == 0:
                continue
            x = -1.25 + i * 0.36
            p.box(FISH if i % 3 else FISH_DARK, (x, y - 0.27, z), (0.15, 0.44, 0.06), turn("Y", RNG.uniform(-35, 35)))
            p.box(FISH_DARK, (x, y - 0.53, z), (0.2, 0.1, 0.04))
    return p.done()


def pole():
    """Tall enough to be seen with the water in: rings cut for how high it stood, and a rag."""
    p = Piece("Pole")
    p.beam(WOOD_DARK, (0.0, 0.0, 0.0), (0.18, 4.6, 0.05), 0.13, 0.07, 6)
    for i, y in enumerate((0.55, 0.8, 1.3)):
        p.beam(REED, (0.18 * y / 4.6, y, 0.0), (0.18 * (y + 0.09) / 4.6, y + 0.09, 0.0), 0.15 - 0.01 * i, n=6)
    for i in range(3):
        p.box(CLOTH, (0.42 + i * 0.42, 4.25 - i * 0.1, 0.05 + 0.06 * (i % 2)), (0.44, 0.42 - i * 0.08, 0.05), turn("Y", (-14, 12, -8)[i]))
    for x, z, r in ((0.3, 0.2, 0.34), (-0.32, 0.1, 0.3), (0.05, -0.34, 0.28)):
        p.box(STONE, (x, r * 0.4, z), (r * 1.6, r, r * 1.4), turn("Y", x * 90))
    return p.done()


def punt():
    p = Piece("Punt")
    p.hull(WOOD, WOOD_DARK, (0.0, 0.0, 0.0), 4.4, 1.5, 0.46)
    for x in (-0.95, 0.75):
        p.box(WOOD_DARK, (x, 0.4, 0.0), (0.34, 0.08, 1.24))
    p.beam(REED, (-2.5, 0.55, 0.42), (2.2, 0.5, 0.2), 0.045, n=5)
    drum(p.m, REED_DARK, 0.1, -0.12, 0.16, 0.52, 0.24, 0.31, 7)  # noqa: F821
    return p.done()


def basket():
    p = Piece("Basket")
    drum(p.m, REED, 0.0, 0.0, 0.0, 0.3, 0.2, 0.3, 7)  # noqa: F821
    for i in range(5):
        a = i * 1.26
        p.box(REED, (math.cos(a) * 0.13, 0.36, math.sin(a) * 0.13), (0.34, 0.1, 0.1), turn("Y", i * 50) @ turn("Z", 24))  # noqa: F821
    return p.done()


def fish():
    p = Piece("Fish")
    rings = []
    for x, h, w in ((-0.25, 0.04, 0.02), (-0.1, 0.13, 0.06), (0.08, 0.17, 0.08), (0.2, 0.11, 0.06), (0.29, 0.04, 0.03)):
        rings.append([(x, h * 0.5, 0.0), (x, 0.0, w), (x, -h * 0.5, 0.0), (x, 0.0, -w)])
    loft(p.m, rings, [FISH] * 4, top=FISH, bottom=FISH)  # noqa: F821
    p.box(FISH, (-0.33, 0.0, 0.0), (0.14, 0.2, 0.025))
    return p.done()


reset()  # noqa: F821
WOOD = material("rock_light", shade=0.72)  # noqa: F821
WOOD_OLD = material("rock", shade=1.0)  # noqa: F821
WOOD_DARK = material("crem", name="Env_Wood")  # noqa: F821
REED = material("day_low", shade=0.86)  # noqa: F821
REED_DARK = material("day_low", shade=0.68)  # noqa: F821
CLOTH = material("cloth")  # noqa: F821
ROPE = material("rock_light", shade=0.5)  # noqa: F821
STONE = material("rock", shade=0.8)  # noqa: F821
DARK = material("storm")  # noqa: F821
FISH = material("bone", shade=1.0)  # noqa: F821
FISH_DARK = material("well_glow")  # noqa: F821
RNG = random.Random(9)  # noqa: F821
hut("Hut", 3.6, 1)
hut("HutLong", 6.4, 2)
rack()
pole()
punt()
basket()
fish()
export_glb(os.path.join(MODELS, "lake.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
# For the picture they stand side by side; in the file each has its origin at its foot.
for name, at in (("Hut", (-7.0, 0.0)), ("HutLong", (0.0, 0.0)), ("Rack", (6.2, 0.0)), ("Pole", (9.2, 0.0)), ("Punt", (-1.5, -5.0)), ("Basket", (3.4, -4.6)), ("Fish", (4.6, -4.6))):
    bpy.data.objects[name].location = (at[0], -at[1], 0.0)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "lake", "lake.blend"))  # noqa: F821
inspect("lake", "front", target=(1.0, 0.0, 1.6), width=20.0, yaw=200.0, pitch=-16.0, size=(900, 480))  # noqa: F821
