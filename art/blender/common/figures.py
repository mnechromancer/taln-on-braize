# Shapes for figures that walk (P2-44): Taln, the enemies, the Summoner's army. A build_all.py runs this with exec after
# helpers.py. Everything above "Into Blender" is plain Python, so a figure can also be built without Blender.
#
# A Figure is a list of lumps, each a closed shape in one ink (a colour name) on one body part. Its coordinates are the
# game's, not Blender's: Y is up, it faces -Z, its own left is -X, metres, origin on the floor.
import math
import random

# Which part of the body a face belongs to. The number travels in COLOR_0's alpha as (15 - number) / 15, so a model
# without parts (alpha 1) is all body. Whatever makes the figure walk turns each part about its joint.
PARTS = ["body", "thighL", "thighR", "shinL", "shinR", "armL", "armR", "foreL", "foreR", "head", "cloth"]
SIDES = ((-1, "L"), (1, "R"))


def _add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _unit(a):
    return _mul(a, 1.0 / (math.sqrt(_dot(a, a)) or 1.0))


def _turn(p, by):
    """p turned by (x, y, z) radians: z first, then x, then y."""
    x, y, z = p
    c, s = math.cos(by[2]), math.sin(by[2])
    x, y = x * c - y * s, x * s + y * c
    c, s = math.cos(by[0]), math.sin(by[0])
    y, z = y * c - z * s, y * s + z * c
    c, s = math.cos(by[1]), math.sin(by[1])
    return (x * c + z * s, y, -x * s + z * c)


class Figure:
    """joints: the height and depth (y, z) of hip, knee, shoulder, elbow, neck and cloth, twelve numbers."""

    def __init__(self, name, joints, seed=1):
        self.name = name
        self.joints = list(joints)
        self.lumps = []  # (ink, part, [faces]); a face is a list of points
        self.part = "body"
        self._rng = random.Random(seed)

    def on(self, part):
        """What follows belongs to this part."""
        if part not in PARTS:
            raise ValueError(f"'{part}' is not a body part: {PARTS}")
        self.part = part
        return self

    def triangles(self):
        return sum(len(face) - 2 for _, _, faces in self.lumps for face in faces)

    def _lump(self, ink, faces):
        self.lumps.append((ink, self.part, faces))

    def hull(self, ink, points, jitter=0.004):
        """The tight skin round a handful of points. A little jitter keeps four of them off one plane."""
        pts = [tuple(q + self._rng.uniform(-jitter, jitter) for q in p) for p in points]
        count = len(pts)
        middle = _mul((sum(p[0] for p in pts), sum(p[1] for p in pts), sum(p[2] for p in pts)), 1.0 / count)
        faces = []
        for i in range(count):
            for j in range(i + 1, count):
                for k in range(j + 1, count):
                    normal = _cross(_sub(pts[j], pts[i]), _sub(pts[k], pts[i]))
                    above = below = False
                    for m in range(count):
                        if m in (i, j, k):
                            continue
                        d = _dot(normal, _sub(pts[m], pts[i]))
                        above |= d > 1e-12
                        below |= d < -1e-12
                        if above and below:
                            break
                    if above and below:
                        continue
                    out = _dot(normal, _sub(pts[i], middle)) > 0
                    faces.append([pts[i], pts[j], pts[k]] if out else [pts[i], pts[k], pts[j]])
        self._lump(ink, faces)

    def block(self, ink, at, size, top=(1.0, 1.0), turn=(0.0, 0.0, 0.0)):
        """A box centred on `at`, its top face scaled by `top`."""
        x, y, z = (q / 2.0 for q in size)
        c = []
        for up, (kx, kz) in ((-1, (1.0, 1.0)), (1, top)):
            for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                c.append(_add(_turn((sx * x * kx, up * y, sz * z * kz), turn), at))
        sides = ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0))
        self._lump(ink, [[c[i] for i in side] for side in sides])

    def tube(self, ink, path, sides=6, flat=1.0):
        """Rings along a path of (x, y, z, radius[, flat]); flat squeezes a ring front to back."""
        points = [p[:3] for p in path]
        rings = []
        for i, p in enumerate(path):
            along = _unit(_sub(points[min(i + 1, len(points) - 1)], points[max(i - 1, 0)]))
            u = _unit(_cross((0, 0, 1) if abs(along[2]) < 0.92 else (0, 1, 0), along))
            v = _cross(along, u)
            squeeze = p[4] if len(p) > 4 else flat
            ring = []
            for q in range(sides):
                a = q * math.tau / sides
                ring.append(_add(p[:3], _add(_mul(u, math.cos(a) * p[3]), _mul(v, math.sin(a) * p[3] * squeeze))))
            rings.append(ring)
        faces = [rings[0][::-1], rings[-1]]
        for low, high in zip(rings, rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                faces.append([low[i], low[j], high[j], high[i]])
        self._lump(ink, faces)

    def limb(self, ink, a, b, radius_a, radius_b, sides=6):
        self.tube(ink, [(*a, radius_a), (*b, radius_b)], sides)

    def thread(self, ink, points, radius=0.02):
        self.tube(ink, [(*p, radius) for p in points], 4)

    def spike(self, ink, a, b, radius, bend=(0.0, 0.0, 0.0), sides=4):
        middle = _add(_mul(_add(a, b), 0.5), bend)
        self.tube(ink, [(*a, radius), (*middle, radius * 0.62), (*b, 0.004)], sides)

    def shell(self, ink, rows, start, end, steps=5, thick=0.03, inside=None):
        """A curved plate round an upright axis: rows of (y, rx, rz, cx, cz) from top to bottom, from angle start to end.
        Angle 0 is the front (-Z), a quarter turn is its right (+X). `inside` gives the inner face an ink of its own."""
        angles = [start + (end - start) * i / steps for i in range(steps + 1)]
        outer = [[(cx + math.sin(a) * rx, y, cz - math.cos(a) * rz) for a in angles] for y, rx, rz, cx, cz in rows]
        inner = [[(cx + math.sin(a) * (rx - thick), y, cz - math.cos(a) * (rz - thick)) for a in angles]
                 for y, rx, rz, cx, cz in rows]
        last = len(rows) - 1

        def sheet(grid, flip):
            faces = []
            for r in range(last):
                for i in range(steps):
                    face = [grid[r][i], grid[r][i + 1], grid[r + 1][i + 1], grid[r + 1][i]]
                    faces.append(face[::-1] if flip else face)
            return faces

        edge = [(0, i) for i in range(steps + 1)] + [(r, steps) for r in range(1, last + 1)] \
            + [(last, i) for i in range(steps - 1, -1, -1)] + [(r, 0) for r in range(last - 1, 0, -1)]
        rim = [[outer[r][i], inner[r][i], inner[q][j], outer[q][j]]
               for (r, i), (q, j) in zip(edge, edge[1:] + edge[:1])]
        # One closed shape, so its faces turn out together; the inner sheet may be another colour.
        self._lump(ink, sheet(outer, False) + rim + [(inside or ink, face) for face in sheet(inner, True)])

    def strip(self, ink, points, width, thick=0.02, out=(0.0, 0.0, 1.0)):
        """A flat band along points: cloth, hair, straps. `out` is the way its flat side looks."""
        frames = []
        for i, p in enumerate(points):
            along = _unit(_sub(points[min(i + 1, len(points) - 1)], points[max(i - 1, 0)]))
            u = _unit(_cross(along, out))
            v = _unit(_cross(u, along))
            w = width[i] if isinstance(width, (list, tuple)) else width
            frames.append([_add(p, _add(_mul(u, a * w / 2.0), _mul(v, b * thick / 2.0)))
                           for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        faces = [frames[0][::-1], frames[-1]]
        for low, high in zip(frames, frames[1:]):
            for i in range(4):
                j = (i + 1) % 4
                faces.append([low[i], low[j], high[j], high[i]])
        self._lump(ink, faces)

    def rock(self, ink, at, size, seed, points=9):
        """A field stone: points on a squashed ball, and their tight skin."""
        rng = random.Random(seed)
        out = []
        for i in range(points + 3):
            height = 1 - 2 * (i + 0.5) / (points + 3)
            a = i * 2.4 + seed
            reach = math.sqrt(1 - height * height)
            wide = rng.uniform(0.88, 1.1)
            out.append((at[0] + math.cos(a) * reach * size[0] / 2 * wide, at[1] + height * size[1] / 2 * wide,
                        at[2] + math.sin(a) * reach * size[2] / 2 * wide))
        self.hull(ink, out, 0.002)


def mirrored(k, points):
    """The same points on the side k (-1 its left, 1 its right)."""
    return [(k * x, y, z) for x, y, z in points]


def both(points):
    """Points and their mirror image, for one shape across the middle."""
    return mirrored(-1, points) + mirrored(1, points)


# --- Into Blender ----------------------------------------------------------------------------------------------------

def figure_object(figure, inks, name=None, faces_z=False, origin=(0.0, 0.0, 0.0), only=None, leave=()):
    """Makes the figure one flat-shaded object. inks: ink -> material, or (material, (r, g, b)) where the ink is also a
    mask in COLOR_0; the alpha is the body part (PARTS). It faces Godot's -Z, or +Z with faces_z, as the swarm does.
    `only` and `leave` pick inks. The joints go along as custom properties, which the export writes as glTF extras."""
    mesh = Mesh(name or figure.name)  # noqa: F821  from helpers.py
    way = -1.0 if faces_z else 1.0
    for ink, part, faces in figure.lumps:
        if ink in leave or (only and ink not in only):
            continue
        verts = {}

        def corner(p):
            key = (round(p[0], 5), round(p[1], 5), round(p[2], 5))
            if key not in verts:
                # The game's (x, y, z) is Blender's (x, -z, y).
                verts[key] = mesh.bm.verts.new((p[0] * way, -p[2] * way, p[1]))
            return verts[key]

        share = (15 - PARTS.index(part)) / 15.0
        for face in faces:
            own, points = face if isinstance(face, tuple) else (ink, face)
            corners = []
            for p in points:
                v = corner(p)
                if v not in corners:
                    corners.append(v)
            if len(corners) < 3 or mesh.bm.faces.get(corners):
                continue
            mat, mask = inks[own] if isinstance(inks[own], tuple) else (inks[own], (0.0, 0.0, 0.0))
            mesh._tag([mesh.bm.faces.new(corners)], mat, (*mask, share))
    obj = mesh.finish(origin=(origin[0] * way, -origin[2] * way, origin[1]))
    obj["joints"] = [float(q) for q in figure.joints]
    obj["front"] = -way
    return obj
