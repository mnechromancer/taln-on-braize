# Blender 5.2. Builds Auntie (P2-62), the animal that carries people out of a valley on the four-kit run's fourth map on
# Roshar, and exports game/art/models/auntie.glb.
#
# A walking hill: six legs like pillars, a low wedge of a head that nearly touches the ground, a back of flat stone
# plates laid over each other from the front to the tail, with grass where dust has gathered. On top a floor of
# planks with baskets, a rolled tent and a cloth on four poles. Our own shape: nobody's picture or model is in it.
#
# Every part is its own object with its origin at the joint it turns about, under the part it hangs from; KitAuntie
# moves them. Modelled in Godot's frame (godot_frame.py): origin on the ground under her middle, her head toward +Z.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 5000
V = Vector  # noqa: F821


class Part:
    """One stiff piece of her. Shapes are given where they stand in the whole body, not from the joint."""

    def __init__(self, name, joint, parent=None):
        self.name, self.joint, self.parent = name, V(joint), parent
        self.m = Mesh(name)  # noqa: F821

    def rock(self, mat, at, size, turn=None, n=22, rough=0.12, flat=0.0):
        """The hull of points thrown over an egg of this size (whole width, height, depth); flat cuts its underside."""
        turn = turn or Matrix.Identity(4)  # noqa: F821
        points = []
        for i in range(n):
            y = 1.0 - 2.0 * (i + 0.5) / n
            a = i * 2.39996 + RNG.uniform(-0.3, 0.3)
            r = math.sqrt(max(0.0, 1.0 - y * y))  # noqa: F821
            p = V((math.cos(a) * r, max(y, -1.0 + flat), math.sin(a) * r)) * RNG.uniform(1.0 - rough, 1.0 + rough * 0.4)  # noqa: F821
            points.append(self.m.bm.verts.new(V(at) + turn @ V((p.x * size[0], p.y * size[1], p.z * size[2])) * 0.6))
        made = bmesh.ops.convex_hull(self.m.bm, input=points)  # noqa: F821
        inside = [v for v in made["geom_interior"] if isinstance(v, bmesh.types.BMVert)]  # noqa: F821
        bmesh.ops.delete(self.m.bm, geom=inside, context="VERTS")  # noqa: F821
        self.m._tag([f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid], mat)  # noqa: F821
        return self

    def plate(self, mat, at, wide, long, thick, tilt=0.0, roll=0.0, n=8, droop=0.35):
        """A stone plate of her back: thick in the middle, its edges hanging down at the sides."""
        t = Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Z")  # noqa: F821
        top, low = [], []
        for k in range(n):
            a = TAU * (k + 0.5) / n  # noqa: F821
            x, z = math.sin(a) * wide * 0.5 * RNG.uniform(0.92, 1.06), math.cos(a) * long * 0.5 * RNG.uniform(0.92, 1.06)  # noqa: F821
            y = -droop * (2.0 * x / wide) ** 2
            low.append(self.m.bm.verts.new(V(at) + t @ V((x, y - thick * 0.5, z))))
            top.append(self.m.bm.verts.new(V(at) + t @ V((x * 0.8, y * 0.6 + thick * 0.35, z * 0.8))))
        peak = self.m.bm.verts.new(V(at) + t @ V((0.0, thick * 0.75, -long * 0.04)))
        under = self.m.bm.verts.new(V(at) + t @ V((0.0, -thick * 0.5, 0.0)))
        new = self.m.bm.faces.new
        faces = []
        for k in range(n):
            j = (k + 1) % n
            faces += [new((low[k], low[j], top[j], top[k])), new((top[k], top[j], peak)), new((low[j], low[k], under))]
        self.m._tag(faces, mat)
        return self

    def box(self, mat, at, size, turn=None):
        """A box with its middle there (width, height, depth)."""
        turn = turn or Matrix.Identity(4)  # noqa: F821
        c = [self.m.bm.verts.new(V(at) + turn @ V((x * size[0] * 0.5, y * size[1] * 0.5, z * size[2] * 0.5)))
             for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        self.m._tag([self.m.bm.faces.new([c[i] for i in f]) for f in
                     ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))], mat)
        return self

    def beam(self, mat, a, b, r0, r1, n=6):
        strut(self.m, mat, a, b, r0, r1, n=n)  # noqa: F821
        return self

    def done(self):
        bmesh.ops.recalc_face_normals(self.m.bm, faces=self.m.bm.faces)  # noqa: F821
        bmesh.ops.transform(self.m.bm, matrix=TO_BLENDER, verts=self.m.bm.verts)  # noqa: F821
        obj = self.m.finish(origin=to_blender(self.joint))  # noqa: F821
        self.obj = obj
        if self.parent:
            obj.parent = self.parent.obj
            obj.location = V(to_blender(self.joint)) - V(to_blender(self.parent.joint))  # noqa: F821
        return self


def build():
    body = Part("Body", (0.0, 2.6, 0.0))
    # A belly slung between the legs, and the back over it.
    body.rock(HIDE, (0.0, 2.55, -0.2), (4.0, 2.3, 7.6), rough=0.06)
    body.rock(HIDE, (0.0, 2.7, 3.1), (2.6, 1.9, 2.6), rough=0.08)
    # Plates from the tail to the front, each lying over the one behind it.
    for i, (z, y, wide, long, tilt) in enumerate(((-4.6, 2.75, 3.2, 2.4, 26), (-3.3, 3.45, 5.0, 2.9, 13), (-1.6, 3.95, 6.0, 3.1, 5),
                                                  (0.2, 4.15, 6.3, 3.2, -1), (1.9, 3.95, 5.7, 3.0, -8), (3.3, 3.5, 4.3, 2.6, -18))):
        body.plate(PLATE if i % 2 else PLATE_DARK, (0.0, y, z), wide, long, 0.95, -tilt, RNG.uniform(-2.0, 2.0), droop=1.05)
    # Skirts: smaller plates down her sides.
    for s in (-1, 1):
        for i, z in enumerate((-3.1, -1.3, 0.6, 2.4)):
            body.plate(PLATE_DARK if i % 2 else PLATE, (s * (2.62 - 0.1 * abs(i - 1.5)), 2.75, z), 1.9, 2.0, 0.5, 0.0, s * -58.0, n=6, droop=0.2)
        # Grass where dust has gathered on her.
        for z, w in ((-3.5, 1.3), (-1.9, 1.6), (0.4, 1.2), (2.3, 1.5)):
            x = RNG.uniform(1.8, 2.1)
            body.rock(GRASS, (s * x, 3.98 - 0.13 * abs(z), z), (w * 1.1, 0.7, w * 1.5), n=14, rough=0.25,
                      turn=Matrix.Rotation(math.radians(s * -24.0), 4, "Z"))  # noqa: F821
    tail = V((0.0, 2.3, -5.4))
    body.beam(HIDE, (0.0, 2.5, -4.4), tail, 0.75, 0.3, 6)
    body.done()

    # What she carries: planks across, baskets, a rolled tent, a cloth on four poles.
    load = Part("Load", (0.0, 4.75, 0.0), body)
    for i in range(6):
        load.box(WOOD_DARK if i % 2 else WOOD, (0.0, 4.86, -2.1 + i * 0.78), (3.9, 0.16, 0.7))
    for s in (-1, 1):
        load.box(WOOD_DARK, (s * 1.98, 5.12, -0.15), (0.14, 0.14, 4.7))
        for z in (-2.35, -0.15, 2.05):
            load.box(WOOD_DARK, (s * 1.98, 5.0, z), (0.16, 0.5, 0.16))
        for z in (-2.2, 0.35):
            load.beam(WOOD_DARK, (s * 1.7, 4.9, z), (s * 1.62, 7.35, z), 0.08, 0.07, 5)
        # Bags on ropes down her sides.
        load.rock(CLOTH if s > 0 else SACK, (s * 2.75, 4.05, -0.9), (0.95, 1.3, 1.3), n=14)
        load.rock(SACK if s > 0 else CLOTH, (s * 2.7, 4.1, 0.8), (0.85, 1.1, 1.1), n=14)
    # The cloth hangs a little between its poles.
    rows = []
    for k in range(5):
        z = -2.6 + k * 0.84
        rows.append([load.m.bm.verts.new((x, 7.45 - 0.32 * (1.0 - (x / 1.95) ** 2) * (1.0 - abs(k - 2) * 0.18) - 0.05 * abs(k - 2), z)) for x in (-1.95, -0.98, 0.0, 0.98, 1.95)])
    faces = []
    for a, b in zip(rows, rows[1:]):
        faces += [load.m.bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])) for i in range(4)]
    under = [[load.m.bm.verts.new(v.co - V((0.0, 0.07, 0.0))) for v in row] for row in rows]
    for a, b in zip(under, under[1:]):
        faces += [load.m.bm.faces.new((a[i + 1], a[i], b[i], b[i + 1])) for i in range(4)]
    # Its edges, so that it is closed and every side of it shows.
    for a, b in ((rows, under),):
        for i in range(4):
            faces += [load.m.bm.faces.new((a[0][i], b[0][i], b[0][i + 1], a[0][i + 1])),
                      load.m.bm.faces.new((a[-1][i + 1], b[-1][i + 1], b[-1][i], a[-1][i]))]
        for i in range(len(a) - 1):
            faces += [load.m.bm.faces.new((a[i + 1][0], b[i + 1][0], b[i][0], a[i][0])),
                      load.m.bm.faces.new((a[i][-1], b[i][-1], b[i + 1][-1], a[i + 1][-1]))]
    load.m._tag(faces, CLOTH)
    for x, z, r in ((-1.2, 1.5, 0.75), (-0.35, 1.75, 0.62), (1.25, 1.45, 0.8), (0.95, -2.0, 0.7)):
        drum(load.m, SACK, x, z, 4.94, 4.94 + r, r * 0.42, r * 0.52, 7)  # noqa: F821
    load.beam(CLOTH, (-1.35, 5.18, -2.1), (0.3, 5.18, -2.1), 0.26, 0.26, 7)
    bmesh.ops.translate(load.m.bm, verts=load.m.bm.verts, vec=(0.0, -0.22, 0.0))  # noqa: F821
    load.done()

    head = Part("Head", (0.0, 2.45, 4.0), body)
    # A long low wedge with a plate over it like a shovel, and four small eyes in two rows.
    head.rock(HIDE, (0.0, 2.1, 5.0), (1.9, 1.5, 2.6), rough=0.08)
    head.rock(HIDE, (0.0, 1.5, 6.1), (1.45, 0.9, 1.6), rough=0.08)
    head.plate(PLATE, (0.0, 2.75, 5.1), 2.5, 2.7, 0.6, 20.0, 0.0, n=8, droop=0.5)
    head.plate(PLATE_DARK, (0.0, 2.02, 6.35), 1.8, 1.7, 0.45, 32.0, 0.0, n=7, droop=0.35)
    for s in (-1, 1):
        for x, y, z, r in ((0.98, 2.05, 5.75, 0.2), (0.9, 1.75, 6.2, 0.15)):
            head.rock(EYE, (s * x, y, z), (r * 1.6, r * 1.6, r * 1.6), n=10, rough=0.0)
        # What she sorts her food with.
        head.beam(HIDE, (s * 0.45, 1.25, 6.55), (s * 0.28, 0.55, 7.0), 0.2, 0.09, 5)
    head.done()
    for s, side in ((-1, "R"), (1, "L")):
        feeler = Part(f"Feeler{side}", (s * 0.55, 2.45, 6.1), head)
        points = [V((s * 0.55, 2.45, 6.1)), V((s * 0.95, 3.25, 6.9)), V((s * 1.45, 3.45, 8.0)), V((s * 1.9, 2.95, 9.0))]
        for i, (a, b) in enumerate(zip(points, points[1:])):
            feeler.beam(PLATE_DARK, a, b, 0.13 - 0.03 * i, 0.10 - 0.03 * i, 5)
        feeler.done()

    for i, z in enumerate((2.7, -0.2, -3.0)):
        for s, side in ((-1, "R"), (1, "L")):
            hip = (s * 1.65, 2.75, z)
            knee = (s * 2.55, 1.55, z + 0.15)
            leg = Part(f"Leg{side}{i + 1}", hip, body)
            leg.beam(HIDE, hip, knee, 0.78, 0.62, 7)
            leg.plate(PLATE_DARK if i % 2 else PLATE, (s * 2.55, 2.25, z + 0.1), 1.35, 1.5, 0.5, 0.0, s * -52.0, n=6, droop=0.2)
            leg.done()
            foot = Part(f"Foot{side}{i + 1}", knee, leg)
            foot.beam(HIDE, knee, (s * 2.7, 0.35, z), 0.6, 0.66, 7)
            drum(foot.m, PLATE, s * 2.7, z, 0.0, 0.5, 0.86, 0.72, 7)  # noqa: F821
            for a in (-35, 0, 35):
                t = math.radians(a)  # noqa: F821
                at = V((s * 2.7 + math.sin(t) * 0.8, 0.16, z + math.cos(t) * 0.8))  # noqa: F821
                foot.rock(PLATE_DARK, at, (0.42, 0.42, 0.5), n=10)
            foot.done()


reset()  # noqa: F821
HIDE = material("rock", shade=0.8)  # noqa: F821
PLATE = material("rock_light")  # noqa: F821
PLATE_DARK = material("rock_light", shade=0.82)  # noqa: F821
GRASS = material("grass")  # noqa: F821
WOOD = material("crem", name="Env_Wood")  # noqa: F821
WOOD_DARK = material("crem", shade=0.8)  # noqa: F821
CLOTH = material("cloth")  # noqa: F821
SACK = material("day_low", shade=0.8)  # noqa: F821
EYE = material("storm")  # noqa: F821
RNG = random.Random(4)  # noqa: F821
build()
export_glb(os.path.join(MODELS, "auntie.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "auntie", "auntie.blend"))  # noqa: F821
inspect("auntie", "front", target=(0.0, 0.6, 3.4), width=14.0, yaw=28.0, pitch=-8.0, size=(720, 560))  # noqa: F821
inspect("auntie", "side", target=(0.0, 0.6, 3.4), width=16.0, yaw=-82.0, pitch=-12.0, size=(720, 560))  # noqa: F821
