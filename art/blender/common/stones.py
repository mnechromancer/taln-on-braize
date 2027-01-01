# Boulders, splinters and what burns between them. exec this after helpers.py and godot_frame.py; the script that does
# says what STONE, CRACK and RNG are before it makes a Part. Used by kit_clast (the Thunderclast) and kit_fort (the
# Fortresses). COLOR_0's red is a stone's own shade.

from mathutils.bvhtree import BVHTree

V = Vector  # noqa: F821
# How much bigger than its given size a rock is made, so the stones overlap, and how much thinner the core.
BULK = 1.32
CORE = 0.62


class Part:
    """One stiff piece of the body. Shapes are given where they stand in the whole body, not from the joint."""

    def __init__(self, name, joint, parent=None):
        self.name, self.joint, self.parent = name, V(joint), parent
        self.m = Mesh(name)  # noqa: F821

    def _tone(self, tone):
        return (tone * RNG.uniform(0.86, 1.14), 0.0, 0.0, 1.0)

    def rock(self, at, size, tone=1.0, turn=None, n=20, mat=None, rough=0.2):
        """A boulder: the hull of points thrown over an egg of this size (whole width, height, depth)."""
        turn = turn or Matrix.Identity(4)  # noqa: F821
        points = []
        for i in range(n):
            y = 1.0 - 2.0 * (i + 0.5) / n
            a = i * 2.39996 + RNG.uniform(-0.35, 0.35)
            r = math.sqrt(max(0.0, 1.0 - y * y))  # noqa: F821
            p = V((math.cos(a) * r, y, math.sin(a) * r)) * RNG.uniform(1.0 - rough, 1.0 + rough * 0.4)  # noqa: F821
            points.append(self.m.bm.verts.new(V(at) + turn @ V((p.x * size[0], p.y * size[1], p.z * size[2])) * 0.5 * BULK))
        made = bmesh.ops.convex_hull(self.m.bm, input=points)  # noqa: F821
        inside = [v for v in made["geom_interior"] if isinstance(v, bmesh.types.BMVert)]  # noqa: F821
        bmesh.ops.delete(self.m.bm, geom=inside, context="VERTS")  # noqa: F821
        faces = [f for f in made["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid]  # noqa: F821
        self.m._tag(faces, mat or STONE, self._tone(tone))
        return self

    def shard(self, foot, tip, r, tone=1.0, n=5, mat=None, waist=0.55):
        """A splinter of a column: straight for a while, then to a point that isn't quite in the middle."""
        foot, tip = V(foot), V(tip)
        axis = (tip - foot).normalized()
        side = axis.cross(V((0.3, 0.1, 1.0)) if abs(axis.z) < 0.9 else V((1.0, 0.0, 0.0))).normalized()
        up = side.cross(axis).normalized()
        spin = RNG.uniform(0.0, TAU)  # noqa: F821
        rings = []
        for along, wide in ((0.0, 0.85), (waist, 1.0)):
            ring = []
            for k in range(n):
                t = spin + TAU * k / n  # noqa: F821
                w = r * wide * RNG.uniform(0.82, 1.12)
                ring.append(self.m.bm.verts.new(foot.lerp(tip, along + RNG.uniform(-0.06, 0.06) * (along > 0.0))
                                                + (side * math.cos(t) + up * math.sin(t)) * w))  # noqa: F821
            rings.append(ring)
        end = self.m.bm.verts.new(tip)
        new = self.m.bm.faces.new
        faces = [new(list(reversed(rings[0])))]
        for k in range(n):
            j = (k + 1) % n
            faces.append(new((rings[0][k], rings[0][j], rings[1][j], rings[1][k])))
            faces.append(new((rings[1][k], rings[1][j], end)))
        self.m._tag(faces, mat or STONE, self._tone(tone))
        return self

    def bow(self, points, r0, r1, tone=1.0, n=5):
        """A rib: a beam along these places, thinner toward its end."""
        points = [V(p) for p in points]
        rings = []
        for i, p in enumerate(points):
            ahead = points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]
            axis = ahead.normalized()
            side = axis.cross(V((0.0, 1.0, 0.05))).normalized()
            up = side.cross(axis).normalized()
            r = r0 + (r1 - r0) * i / (len(points) - 1)
            rings.append([self.m.bm.verts.new(p + (side * math.cos(TAU * k / n) * 0.8 + up * math.sin(TAU * k / n))  # noqa: F821
                                              * r * RNG.uniform(0.85, 1.12)) for k in range(n)])
        new = self.m.bm.faces.new
        faces = [new(list(reversed(rings[0]))), new(rings[-1])]
        for a, b in zip(rings, rings[1:]):
            faces += [new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k])) for k in range(n)]
        self.m._tag(faces, STONE, self._tone(tone))
        return self

    def core(self, a, b, r0, r1, n=7):
        """What burns inside: it only shows between the stones."""
        self.m._tag([f for f in _strut_faces(self.m, a, b, r0 * CORE, r1 * CORE, n)], CRACK, (1.0, 0.0, 0.0, 1.0))
        return self

    def slit(self, x, y, long, thick, roll):
        """An eye: a sliver of the light inside, lying on whatever stone is in front there. Its inner end is the low one."""
        at = V((x, y, 9.0))
        hit, normal, _face, _far = BVHTree.FromBMesh(self.m.bm).ray_cast(at, V((0.0, 0.0, -1.0)))
        if normal.z < 0.0:
            normal = -normal
        # Half way between the stone's own slope and straight ahead, so it is seen from the front.
        normal = (normal.normalized() + V((0.0, 0.0, 1.0))).normalized()
        s = 1.0 if x > 0.0 else -1.0
        along = V((s * math.cos(math.radians(roll)), math.sin(math.radians(roll)), 0.0))  # noqa: F821
        along = (along - normal * along.dot(normal)).normalized()
        across = normal.cross(along)
        out = hit + normal * 0.07
        new = self.m.bm.verts.new
        rim = [new(out + along * long * 0.6), new(out + along * long * 0.1 + across * thick * 0.5),
               new(out - along * long * 0.4), new(out + along * long * 0.05 - across * thick * 0.5)]
        ridge, back = new(out + normal * 0.09), new(hit - normal * 0.25)
        faces = [self.m.bm.faces.new((rim[k], rim[(k + 1) % 4], end)) for k in range(4) for end in (ridge, back)]
        self.m._tag(faces, CRACK, (1.0, 0.0, 0.0, 1.0))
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


def _strut_faces(m, a, b, r0, r1, n):
    before = set(m.bm.faces)
    strut(m, CRACK, a, b, r0, r1, n=n)  # noqa: F821
    return [f for f in m.bm.faces if f not in before]
