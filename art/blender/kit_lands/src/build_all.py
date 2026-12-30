# Blender 5.2. Builds what stands far behind each map of Braize on the four-kit run (P2-96) and exports
# game/art/models/kit_lands.glb. One landmark a map, by the map's name: something it was once, and nobody can say what
# (Art Direction: accretion). Every one has nine lights in it (The Nine).
#
# <map>: its stone. <map>_1 to <map>_9: one light each with the stone it falls on. All of them have their origin at the
# landmark's foot, in its middle; it looks toward +z, where he is. Materials the code reads: Land_Stone, Land_Light.
# COLOR_0's red is a stone's own shade, its blue how much of the part's light falls there.
# Modelled in Godot's frame (godot_frame.py), in metres.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "stones.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 5200
V = Vector  # noqa: F821
SIN, COS = math.sin, math.cos  # noqa: F821
# How far a light reaches over the stone round it.
REACH = 5.0


def turn(x, y, z):
    return Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X") @ Matrix.Rotation(math.radians(z), 4, "Z")  # noqa: F821


class Piece(Part):  # noqa: F821
    """A part of a landmark. lit: which of the nine lights is its own."""

    def __init__(self, land, lit=0):
        super().__init__(f"{land}_{lit}" if lit else land, (0.0, 0.0, 0.0))

    def slab(self, at, size, tone=1.0, turned=None, rough=0.05, worn=0.12, mat=None):
        """A block somebody could have cut and the ages have not left alone."""
        turned = turned or Matrix.Identity(4)  # noqa: F821
        points = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for axis in range(3):
                        p = [sx * 0.5, sy * 0.5, sz * 0.5]
                        p[axis] *= 1.0 - 2.0 * worn * RNG.uniform(0.3, 1.0)
                        q = V([p[i] * size[i] * (1.0 - rough * RNG.uniform(0.0, 1.0)) for i in range(3)])
                        points.append(self.m.bm.verts.new(V(at) + turned @ q))
        made = bmesh.ops.convex_hull(self.m.bm, input=points)  # noqa: F821
        inside = [v for v in made["geom_interior"] if isinstance(v, bmesh.types.BMVert)]  # noqa: F821
        bmesh.ops.delete(self.m.bm, geom=inside, context="VERTS")  # noqa: F821
        faces = [f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid]  # noqa: F821
        self.m._tag(faces, mat or STONE, self._tone(tone))
        return self

    def beam(self, a, b, wide, deep, tone=1.0, rough=0.06, worn=0.08, mat=None):
        """A block from here to there."""
        a, b = V(a), V(b)
        up = (b - a).normalized()
        side = up.cross(V((0.0, 0.0, 1.0)))
        side = side.normalized() if side.length > 0.01 else V((1.0, 0.0, 0.0))
        out = side.cross(up).normalized()
        turned = Matrix((side, up, out)).transposed().to_4x4()  # noqa: F821
        return self.slab((a + b) * 0.5, (wide, (b - a).length, deep), tone, turned, rough, worn, mat)

    def column(self, a, b, r, tone=1.0, n=9, thinner=0.94):
        """A nine-sided column from here to there."""
        a, b = V(a), V(b)
        axis = (b - a).normalized()
        side = axis.cross(V((0.3, 0.2, 1.0))).normalized()
        up = side.cross(axis).normalized()
        spin = RNG.uniform(0.0, TAU)  # noqa: F821
        rings = [[self.m.bm.verts.new(p + (side * COS(spin + TAU * k / n) + up * SIN(spin + TAU * k / n)) * w  # noqa: F821
                                      + (axis * RNG.uniform(-0.12, 0.12) * r if end else V((0.0, 0.0, 0.0)))) for k in range(n)]
                 for p, w, end in ((a, r, 0), (b, r * thinner, 1))]
        new = self.m.bm.faces.new
        faces = [new((rings[0][k], rings[0][(k + 1) % n], rings[1][(k + 1) % n], rings[1][k])) for k in range(n)]
        middle = self.m.bm.verts.new(b)
        faces += [new((rings[1][k], rings[1][(k + 1) % n], middle)) for k in range(n)]
        self.m._tag(faces, STONE, self._tone(tone))
        return self

    def light(self, a, b, wide, deep=0.6):
        """A strip of the cold light that comes out of the ground everywhere here."""
        return self.beam(a, b, wide, deep, 1.0, 0.15, 0.2, LIGHT)

    def done(self):
        """How much of its own light falls on each corner of its stone goes into the blue."""
        super().done()
        mesh = self.obj.data
        light = mesh.materials.find(LIGHT.name)
        middles = [p.center.copy() for p in mesh.polygons if p.material_index == light]
        if light < 0 or not middles:
            return self
        colors = mesh.color_attributes["COLOR_0"].data
        for p in mesh.polygons:
            for loop in p.loop_indices:
                at = mesh.vertices[mesh.loops[loop].vertex_index].co
                falls = 1.0 if p.material_index == light else math.exp(-min((at - m).length for m in middles) / REACH)
                c = colors[loop].color
                colors[loop].color = (c[0], 0.0, falls, 1.0)
        return self


# --- the twelve --------------------------------------------------------------------------

def stones():
    """The Shelf: a piece of the ground as big as a hill, stood on its side with its columns still on it."""
    body = Piece("stones")
    lean = turn(0.0, -14.0, -9.0)
    for k, (y, high, off) in enumerate(((7, 22, 0), (24, 20, 1.6), (40, 20, -1.2), (56, 17, 2.4), (68, 12, 0.6))):
        body.slab(lean @ V((22.0 + off, y, 0.0)), (15.0 - k * 1.1, high, 46.0 - k * 5.0), 0.9 + 0.05 * (k % 3), lean, 0.1, 0.16)
    # What broke off when it turned over.
    for x, z, w, a in ((44, 6, 17, 28), (-6, 16, 12, -12), (54, -14, 14, 40), (-36, 6, 9, 15)):
        body.slab((x, 1.0, z), (w, 7.0, w * 0.8), 0.85, turn(RNG.uniform(-14, 14), a, RNG.uniform(-16, 16)), 0.12, 0.2)
    body.done()
    long = (17, 31, 24, 41, 27, 46, 33, 22, 13)
    for k in range(9):
        piece = Piece("stones", k + 1)
        y = 7.0 + k * 7.3
        z = (k * 4 % 9 - 4) * 2.6
        root = lean @ V((15.0, y, z))
        end = lean @ V((15.0 - long[k], y + RNG.uniform(-1.0, 1.0), z))
        piece.column(root, end, 3.3 + 0.5 * (k * 5 % 3), 0.95 + 0.04 * (k % 4))
        # The crack it stands in.
        for s in (-1.0, 1.0):
            piece.light(lean @ V((14.6, y + 3.9 * s, z + 5.0)), lean @ V((14.6, y + 4.3 * s, z - 5.0)), 1.1, 1.6)
        piece.light(lean @ V((13.9, y - 4.0, z + 5.2)), lean @ V((13.9, y + 4.0, z + 5.2)), 1.2, 1.2)
        piece.done()


def view():
    """The Long Watch: nine that bend over the edge and look down."""
    body = Piece("view")
    for k in range(9):
        a = math.radians(-66 + 16.5 * k)  # noqa: F821
        at = V((SIN(a) * 78.0, 0.0, -COS(a) * 42.0 + 30.0))
        for n in range(3):
            body.rock(at + V((RNG.uniform(-6, 6), 1.5, RNG.uniform(-4, 5))), (11, 7, 9), 0.85, turn(0, RNG.uniform(0, 180), 0), n=11)  # noqa: F821
    body.done()
    for k in range(9):
        piece = Piece("view", k + 1)
        a = math.radians(-66 + 16.5 * k)  # noqa: F821
        foot = V((SIN(a) * 78.0, -2.0, -COS(a) * 42.0 + 30.0))
        into = V((-SIN(a) * 0.62, 0.0, 0.78)).normalized()
        tall = 52.0 + (k * 5 % 9) * 3.6
        bent = 30.0 + (k * 7 % 9) * 2.4
        line = [foot + V((0.0, tall * h, 0.0)) + into * bent * w for h, w in ((0.0, 0.0), (0.26, -0.16), (0.52, -0.16), (0.75, 0.04), (0.92, 0.36), (0.98, 0.7), (0.9, 1.0))]
        rows = ((6.4, 5.2), (5.2, 4.4), (4.4, 3.4))
        piece.bow(line[:3], *rows[0], 0.92 + 0.04 * (k % 3), n=6)
        piece.bow(line[2:5], rows[1][0], rows[2][0], 0.98 + 0.04 * (k % 3), n=6)
        # To a point, like everything that reaches here.
        piece.bow(line[4:], 3.5, 0.5, 1.04, n=6)
        # Lit along the inside of the bend.
        for a0, b0, wide in ((2, 3, 1.5), (3, 4, 1.7), (4, 5, 1.4)):
            low = V((0.0, -1.0, 0.0)) * (0.6 * a0) + into * (4.6 - 0.9 * a0 + 1.4)
            piece.light(line[a0].lerp(line[b0], 0.06) + low, line[a0].lerp(line[b0], 0.96) + low, wide, 1.6)
        piece.done()


def gates():
    """The Gates: nine frames, one in another, each turned a little further."""
    body = Piece("gates")
    for s in (-1.0, 1.0):
        body.slab((s * 58.0, 13.0, -18.0), (34.0, 30.0, 40.0), 0.8, turn(0, s * 8.0, s * 3.0), 0.12, 0.2)
        body.slab((s * 84.0, 7.0, -8.0), (30.0, 18.0, 34.0), 0.75, turn(0, s * -10.0, 0), 0.14, 0.2)
    body.done()
    for k in range(9):
        piece = Piece("gates", k + 1)
        size = 1.0 - k * 0.082
        turned = turn(0.0, 0.0, (k * 4 % 9 - 4) * 1.5)
        z = -9.0 * k + 6.0
        foot, top, high = 37.0 * size, 25.0 * size, 66.0 * size
        thick = 7.4 * size
        put = lambda x, y: turned @ V((x, y, 0.0)) + V((0.0, 0.0, z))  # noqa: E731
        for s in (-1.0, 1.0):
            piece.beam(put(s * foot, -3.0), put(s * top, high), thick, 5.0, 0.9 + 0.05 * (k % 3))
            piece.light(put(s * (foot - thick * 0.62), 2.0), put(s * (top - thick * 0.6), high - thick * 0.7), 0.9, 1.6)
        piece.beam(put(-top - thick * 0.9, high), put(top + thick * 0.9, high + (k % 2) * 1.4 - 0.7), thick * 1.1, 6.0, 1.02)
        piece.done()


def field():
    """The Quiet Field: a wheel that lies half in the ground. Nothing here could have turned it."""
    body = Piece("field")
    middle = V((0.0, 13.0, 0.0))
    turned = turn(-31.0, 24.0, 9.0)
    r = 36.0
    put = lambda a, w, d=0.0: middle + turned @ V((SIN(a) * w, COS(a) * w, d))  # noqa: E731
    segments = 27
    for k in range(segments):
        if k in (3, 4, 5, 6, 20, 21):
            continue
        # The end that is left hanging has sunk.
        a, b = TAU * k / segments, TAU * (k + 1.06) / segments  # noqa: F821
        sunk = 2.4 if k in (7, 19) else 0.0
        body.beam(put(a, r - sunk), put(b, r), 6.0 + (k * 4 % 5) * 0.8, 7.5, 0.85 + 0.07 * (k * 5 % 4), 0.08, 0.1)
    body.slab(middle, (12.0, 12.0, 13.0), 0.9, turned, 0.1, 0.24)
    # The two that are gone from it.
    body.beam((47.0, 0.5, 19.0), (55.0, 3.0, 23.0), 6.4, 7.5, 0.95)
    body.beam((62.0, 0.0, 12.0), (68.0, 1.0, 20.0), 6.2, 7.0, 0.9)
    body.beam((39.0, 0.0, 27.0), (45.0, 7.0, 31.0), 6.6, 7.2, 1.0)
    body.beam((-52.0, 0.0, 14.0), (-60.0, 2.0, 21.0), 6.0, 7.4, 0.88)
    body.done()
    for k in range(9):
        piece = Piece("field", k + 1)
        a = TAU * (k + 0.35) / 9  # noqa: F821
        short = {1: 0.5, 2: 0.78, 6: 0.66}.get(k, 1.0)
        piece.beam(put(a, 5.0), put(a, (r - 2.0) * short), 3.6, 3.8, 0.95 + 0.05 * (k % 3), 0.08, 0.06)
        piece.light(put(a, 8.0, 2.1), put(a, (r - 5.0) * short, 2.1), 1.1, 0.9)
        piece.done()


def two():
    """The Parting: a mountain in two halves, and what still goes from one to the other."""
    body = Piece("two")
    for s in (-1.0, 1.0):
        lean = turn(0.0, 0.0, s * -7.0)
        for k, (y, wide, high, deep) in enumerate(((9, 58, 24, 54), (28, 46, 22, 44), (45, 34, 20, 34), (60, 21, 18, 25), (72, 10, 14, 15))):
            into = 7.0 + wide * 0.5 + RNG.uniform(-0.6, 0.6)
            body.slab(lean @ V((s * into, y - 2.0 + (1.6 if s > 0 else -1.6) * (k % 2), RNG.uniform(-2, 2))), (wide, high, deep), 0.82 + 0.06 * ((k * 2 + (s > 0)) % 4),
                      lean @ turn(0.0, RNG.uniform(-7, 7), 0.0), 0.14, 0.26)
    for x in (-74.0, -62.0, 66.0, 81.0):
        body.rock((x, 3.0, 14.0), (19, 13, 16), 0.8, turn(0, x, 0), n=14)
    body.done()
    for k in range(9):
        piece = Piece("two", k + 1)
        y = 6.0 + k * 7.4
        tilt = (k * 4 % 9 - 4) * 1.3
        z = 9.0 - k * 1.1
        gap = 7.0 + y * 0.12 + 5.0
        piece.column((-gap, y - tilt, z), (gap, y + tilt, z), 1.5, 1.05, n=5)
        piece.light((-gap * 0.62, y - tilt * 0.62 - 1.6, z + 0.4), (gap * 0.62, y + tilt * 0.62 - 1.6, z + 0.4), 1.0, 1.0)
        piece.done()


def descent():
    """Ninefold Descent: nine steps down to where he stands, each higher than a house."""
    body = Piece("descent")
    for x in (-128.0, 128.0):
        body.rock((x, 8.0, -20.0), (34, 32, 40), 0.75, turn(0, x, 0), n=16)
    body.done()
    for k in range(9):
        piece = Piece("descent", k + 1)
        r, top, count = 34.0 + k * 11.0, 5.5 + k * 6.6, 9
        for i in range(count):
            a0 = math.radians(-78 + 156.0 * i / count + (k * 4 % 9) * 1.4)  # noqa: F821
            a1 = math.radians(-78 + 156.0 * (i + 1) / count + (k * 4 % 9) * 1.4)  # noqa: F821
            p, q = V((SIN(a0) * r, 0.0, -COS(a0) * r * 0.6 + 22.0)), V((SIN(a1) * r, 0.0, -COS(a1) * r * 0.6 + 22.0))
            drop = RNG.uniform(0.0, 1.3)
            low = max(top - 13.0, -2.0)
            along = q - p
            mid = (p + q) * 0.5
            spun = turn(0.0, -math.degrees(math.atan2(along.z, along.x)), 0.0)  # noqa: F821
            high = top - drop - low
            piece.slab(mid + V((0.0, low + high * 0.5, -4.5)), (along.length * 1.04, high, 11.0), 0.84 + 0.05 * ((i + k) % 4), spun, 0.05, 0.05)
            if i % 2 == k % 2 or i == 4:
                toward = V((-SIN((a0 + a1) * 0.5), 0.0, COS((a0 + a1) * 0.5) * 0.8)).normalized() * 1.4
                piece.light(p.lerp(q, 0.08) + toward + V((0.0, top - 6.4, 0.0)), p.lerp(q, 0.92) + toward + V((0.0, top - 6.4, 0.0)), 0.8, 0.9)
        piece.done()


def three():
    """The Muster: stones in nine squares, as somebody would line them up. One is missing here and there."""
    body = Piece("three")
    up, back = 18.0, 24.0
    for k in range(3):
        high = 11.0 + k * up
        body.slab((0.0, high * 0.5 - 2.0, -back * k - 10.0), (212.0 - k * 16.0, high, 26.0), 0.7, turn(0, 0, 0.5 * (k - 1)), 0.03, 0.02)
    body.done()
    for k in range(9):
        piece = Piece("three", k + 1)
        row, across = k // 3, k % 3 - 1
        lean = (k * 4 % 9 - 4) * 1.6
        for i in range(9):
            for j in range(3):
                if (i * 7 + j * 4 + k * 5) % 23 == 0:
                    continue
                x = across * (64.0 - row * 4.5) + (i - 4) * 5.6
                foot = V((x, 8.4 + row * up, -back * row - 2.0 - j * 6.4))
                tall = 12.0 + RNG.uniform(-0.8, 0.8)
                tip = foot + V((math.sin(math.radians(lean)) * tall, tall, 0.4))  # noqa: F821
                piece.column(foot, tip, 1.6, 0.95 + 0.06 * ((i + j) % 3), n=5, thinner=0.72)
        # Along the edge they stand on.
        y, x = 7.4 + row * up, across * (64.0 - row * 4.5)
        piece.light((x - 25.0, y, -back * row + 3.4), (x + 25.0, y, -back * row + 3.4), 1.3, 1.0)
        piece.done()


def stair():
    """The Unlettered Stair: it goes up as far as it goes, and then it doesn't."""
    body = Piece("stair")
    for k in range(9):
        x, top = -62.0 + k * 14.0, 8.0 + k * 7.6
        if k > 1:
            for z in (-7.0, 7.0):
                body.column((x + RNG.uniform(-1, 1), -2.0, z), (x, top - 6.0, z), 3.0 + 0.3 * (k % 3), 0.75 + 0.05 * (k % 3))
    # Where it would have gone on.
    for x, y, z, w, a in ((78, 4, 6, 15, 22), (92, 3, -8, 12, -30), (71, 2, 18, 9, 50), (103, 2, 8, 8, 10)):
        body.slab((x, y, z), (w, 7.5, 13.0), 0.85, turn(RNG.uniform(-24, 24), a, RNG.uniform(-34, 34)), 0.12, 0.16)
    body.done()
    for k in range(9):
        piece = Piece("stair", k + 1)
        x, top = -62.0 + k * 14.0, 8.0 + k * 7.6
        thick = 9.0 if k > 1 else top + 2.0
        turned = turn(0.0, 0.0, 0.0 if k < 7 else -3.5 * (k - 6))
        piece.slab((x, top - thick * 0.5, 0.0), (15.4, thick, 25.0 - (k * 5 % 4)), 0.92 + 0.05 * (k % 3), turned, 0.05, 0.06)
        piece.light((x - 7.4, top - 6.6, 12.9), (x + 7.0, top - 6.6, 12.9), 0.9, 0.9)
        piece.light((x - 7.9, top - 6.8, 10.0), (x - 7.9, top - 0.8, 10.0), 0.9, 0.9)
        piece.done()


def count():
    """Where He Kept the Count: nine strokes in a wall as high as a hill. They aren't his."""
    body = Piece("count")
    x = -71.0
    for k in range(10):
        wide = 11.5 + (k * 4 % 9) * 0.45
        high = 40.0 + (k * 5 % 9) * 2.6
        body.slab((x + wide * 0.5, high * 0.5 - 2.0, RNG.uniform(-1.2, 1.2)), (wide, high, 13.0), 0.84 + 0.05 * (k * 3 % 4), turn(0, RNG.uniform(-3, 3), RNG.uniform(-0.8, 0.8)), 0.05, 0.05)
        x += wide + 2.9
    body.slab((0.0, 16.0, -7.0), (142.0, 36.0, 6.0), 0.55, None, 0.03, 0.03)
    for x, w in ((-86, 14), (88, 17), (-64, 7), (30, 6)):
        body.rock((x, 1.5, 13.0 if abs(x) < 80 else 2.0), (w, w * 0.7, w), 0.8, turn(0, x, 0), n=13)
    body.done()
    x = -71.0
    for k in range(9):
        wide = 11.5 + (k * 4 % 9) * 0.45
        x += wide + 2.9
        piece = Piece("count", k + 1)
        high = 30.0 + (k * 7 % 9) * 1.5
        low = 5.0 + (k * 2 % 9) * 0.5
        lean = RNG.uniform(-0.7, 0.7)
        piece.light((x - 1.45 - lean, low, 5.6), (x - 1.45 + lean, high, 5.6), 2.6, 1.6)
        # The edges of the stones beside it, for the light to fall on.
        for s in (-1.0, 1.0):
            piece.beam((x - 1.45 + s * 2.5, -1.0, 5.4), (x - 1.45 + s * 2.5, high + 5.0, 5.4), 1.8, 2.6, 0.95)
        piece.done()


def gaps():
    """No station's: a way over something, down in the middle."""
    body = Piece("gaps")
    for s in (-1.0, 1.0):
        body.slab((s * 82.0, 18.0, 0.0), (30.0, 44.0, 34.0), 0.8, turn(0, s * 6.0, s * -3.0), 0.12, 0.18)
        body.slab((s * 104.0, 10.0, -4.0), (34.0, 26.0, 38.0), 0.76, turn(0, s * -9.0, 0.0), 0.12, 0.2)
    for s in (-1.0, 0.0, 1.0):
        body.column((s * 34.0, -2.0, -2.0), (s * 34.0 + s, 24.0 - abs(s) * -8.0, -2.0), 4.6, 0.8)
    body.done()
    for k in range(9):
        piece = Piece("gaps", k + 1)
        x = (k - 4) * 15.4
        y = 27.0 + (abs(k - 4) ** 1.5) * 1.7
        tilt = (k - 4) * 3.6 + (k * 4 % 9 - 4) * 2.4
        turned = turn((k * 7 % 9 - 4) * 1.6, 0.0, tilt)
        piece.slab((x, y, 0.0), (15.2, 5.2, 21.0), 0.95 + 0.05 * (k % 3), turned, 0.06, 0.08)
        piece.light(V((x, y, 0.0)) + turned @ V((-6.8, -3.0, 10.4)), V((x, y, 0.0)) + turned @ V((6.8, -3.0, 10.4)), 0.9, 1.0)
        piece.done()


def round_():
    """No station's: what a well would be lined with, if somebody had dug one as wide as a town. It goes round the whole
    map, which lies at the bottom of it: its origin is the map's middle, not its own foot like the others'."""
    body = Piece("round")
    inner, courses, course = 121.0, (7, 5, 8, 5, 6, 8, 4, 7, 6), 9.4

    def put(a, r, y=0.0):
        return V((SIN(a) * r, y, -COS(a) * r))

    def stone(piece, a, r, y, wide, high, deep, tone, lean=0.0):
        """One of its blocks: eight corners, so that so many of them cost little."""
        turned = Matrix.Rotation(-a, 4, "Y") @ Matrix.Rotation(lean, 4, "X")  # noqa: F821
        corners = [V((sx * wide * 0.5, sy * high * 0.5, sz * deep * 0.5)) * RNG.uniform(0.955, 1.0) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        points = [piece.m.bm.verts.new(put(a, r, y) + turned @ c) for c in corners]
        made = bmesh.ops.convex_hull(piece.m.bm, input=points)  # noqa: F821
        piece.m._tag([f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid], STONE, piece._tone(tone))  # noqa: F821

    # What fell in between them, and dust over its foot.
    for k in range(9):
        a = math.radians(20.0 + 40.0 * k)
        for n in range(4):
            wide = 7.0 + (k * 4 + n * 5) % 9
            body.rock(put(a + RNG.uniform(-0.075, 0.075), inner - 7.0 - n * 3.2, wide * 0.18), (wide, wide * 0.7, wide * 0.9), 0.78, turn(RNG.uniform(-20, 20), RNG.uniform(0, 180), 0), n=11)
    body.done()
    for k in range(9):
        piece = Piece("round", k + 1)
        middle = math.radians(40.0 * k)
        across = math.radians(5.6)
        top = courses[k]
        laid = set()
        for row in range(top):
            back = row * 0.9
            for n in range(6):
                # Every other row is moved by half a stone, and there are fewer of them the higher it goes.
                a = middle + (n - 2.5 + (0.24 if row % 2 else -0.24)) * across
                off = abs(n - 2.5)
                gone = off > 2.0 and row >= top - 3 + (k + n) % 2 or off > 1.0 and row >= top - 1 or off < 2.0 and (row * 7 + n * 4 + k) % 19 == 0 and row > 1
                # Nothing at the ends lies on nothing.
                if gone or off > 1.0 and row and (row - 1, n) not in laid:
                    continue
                laid.add((row, n))
                stone(piece, a, inner + 4.5 + back + RNG.uniform(-0.7, 0.9), course * (row + 0.5) - 1.0, 11.6, course * 0.985, 9.0, 0.84 + 0.06 * ((row * 2 + n) % 4))
        # Where the water ran down, once. It steps aside at every other row.
        for row in range(top - 1):
            a = middle + (0.012 if row % 2 else -0.012)
            low, high = put(a, inner - 1.2 + row * 0.9, course * row), put(a, inner - 1.2 + row * 0.9, course * (row + 1) - 0.8)
            piece.light(low, high, 2.6 - 0.12 * row, 1.6)
            for s in (-1.0, 1.0):
                stone(piece, a + s * 0.026, inner - 1.6 + row * 0.9, course * (row + 0.5) - 1.0, 2.4, course * 0.96, 3.4, 1.0)
        piece.done()


def turns():
    """No station's: nine millstones on one another, and nobody could say what they ground. Each has a piece out of it,
    and no two of those are over each other."""
    body = Piece("turns")
    middles, y = [], -2.0
    for k in range(9):
        r = [37.0, 31.0, 34.5, 27.0, 31.0, 23.5, 27.5, 19.0, 22.0][k]
        high = [9.0, 6.4, 8.2, 6.0, 7.6, 6.2, 7.0, 5.6, 6.6][k]
        off = V((SIN(k * 2.3) * 1.5 + k * 0.75, 0.0, COS(k * 1.7) * 1.2))
        middles.append((off, y, r, high))
        y += high + 0.35
    # What they went round on.
    body.column((2.0, 0.0, 0.0), (7.5, y + 15.0, 0.0), 4.2, 0.82)
    body.column((7.0, y + 9.0, -9.0), (8.0, y + 10.6, 13.0), 2.3, 0.9)
    # Three that are down already: one on its edge against the others, one flat, one in two.
    body.column((-50.0, 21.0, 6.0), (-57.0, 24.0, 8.5), 23.0, 0.86, 18)
    body.column((55.0, -1.0, 12.0), (55.6, 5.2, 12.0), 21.0, 0.9, 18)
    for s in (-1.0, 1.0):
        body.slab((82.0 + s * 9.0, 3.0, -4.0 + s * 3.0), (15.0, 7.0, 30.0), 0.84, turn(s * 9.0, 28.0, s * -7.0), 0.1, 0.24)
    body.done()
    for k, (off, y, r, high) in enumerate(middles):
        piece = Piece("turns", k + 1)
        many = 12
        gone = math.radians((k * 4 % 9 - 4) * 13.0)
        lean = turn((k * 7 % 9 - 4) * 0.5, 0.0, (k * 5 % 9 - 4) * 0.5)
        put = lambda a, w, up: off + V((0.0, y, 0.0)) + lean @ V((SIN(a) * w, up, COS(a) * w))  # noqa: E731, B023
        for n in range(1, many):
            a, b = gone + TAU * (n - 0.5) / many, gone + TAU * (n + 0.5) / many  # noqa: F821
            out = r * RNG.uniform(0.965, 1.0)
            tops = [high * RNG.uniform(0.97, 1.0) for _ in range(2)]
            corners = [put(c, w, up) for c, top in ((a, tops[0]), (b, tops[1])) for w in (r * 0.2, out) for up in (0.0, top)]
            made = bmesh.ops.convex_hull(piece.m.bm, input=[piece.m.bm.verts.new(c) for c in corners])  # noqa: F821
            piece.m._tag([f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid], STONE, piece._tone(0.84 + 0.05 * (n * 5 % 4)))  # noqa: F821
        # Where the piece is out, what is inside shines.
        piece.light(put(gone, r * 0.7, 0.3), put(gone, r * 0.7, high - 0.3), r * 0.3, 2.0)
        piece.done()


ALL = {"stones": stones, "view": view, "gates": gates, "field": field, "two": two, "descent": descent, "three": three, "stair": stair, "count": count, "gaps": gaps, "round": round_, "turns": turns}
reset()  # noqa: F821
STONE = material("ground_mid", name="Land_Stone")  # noqa: F821
LIGHT = material("well_glow", glow=1.0, name="Land_Light")  # noqa: F821
for number, (called, build) in enumerate(ALL.items()):
    RNG = random.Random(960 + number)  # noqa: F821
    build()
export_glb(os.path.join(MODELS, "kit_lands.glb"), list(bpy.data.objects), BUDGET * len(ALL))  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_lands", "kit_lands.blend"))  # noqa: F821
for called in ALL:
    for one in bpy.data.objects:
        one.hide_render = one.name != called and not one.name.startswith(called + "_")
    inspect("kit_lands", called, target=(0.0, 0.0, 32.0), width=190.0, yaw=-8.0, pitch=-4.0, size=(960, 480))  # noqa: F821
