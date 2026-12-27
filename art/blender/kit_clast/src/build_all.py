# Blender 5.2. Builds the four-kit run's Thunderclast (P2-48) and exports game/art/models/kit_clast.glb.
#
# A giant that got up out of the ground: boulders and splinters of the map's own nine-sided columns round a core that
# shows red wherever two stones don't meet. Nothing is painted on: a crack is a gap between stones. It goes on bent
# legs, with a mane of splinters and hands as big as Taln.
#
# Every part is its own object, its origin at the joint it turns about, under the part it hangs from, so the game
# (KitClast) bends it. Two materials the code reads: Clast_Stone and Clast_Crack. COLOR_0's red is a stone's own
# shade. Modelled in Godot's frame (godot_frame.py): origin on the ground between its feet, its front toward +Z.
import os

from mathutils.bvhtree import BVHTree

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 6000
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


def mirrored(p, side):
    return (p[0] * side, p[1], p[2])


def build():
    """Bent legs, a chest like a cliff, a mane of splinters, hands that drag."""
    hips = Part("Hips", (0.0, 4.2, -0.5))
    hips.core((0.0, 3.5, -0.5), (0.0, 5.2, -0.4), 0.9, 1.1)
    hips.rock((0.0, 4.15, -0.75), (2.9, 1.5, 2.1), 0.8)
    hips.rock((0.0, 3.55, 0.35), (1.5, 1.5, 1.0), 1.0)
    for s in (-1, 1):
        hips.rock((s * 1.1, 4.35, 0.1), (1.35, 1.2, 1.5), 0.95)
        hips.shard((s * 1.2, 4.6, -1.2), (s * 1.9, 3.2, -2.3), 0.4, 0.8)
    hips.done()

    chest = Part("Chest", (0.0, 5.0, -0.4), hips)
    # The core, and the stones round it with gaps between.
    chest.core((0.0, 4.9, -0.2), (0.0, 6.5, 0.35), 1.1, 1.95, 9)
    chest.core((0.0, 6.5, 0.35), (0.0, 7.9, 0.35), 1.95, 1.3, 9)
    for s in (-1, 1):
        chest.rock((s * 1.15, 7.2, 1.3), (2.05, 1.5, 1.7), 1.12, turn(0, 12, s * -12))  # noqa: F821
        chest.rock((s * 0.85, 5.95, 1.45), (1.5, 0.95, 1.2), 1.0, turn(0, 0, s * 8))  # noqa: F821
        chest.rock((s * 0.62, 5.1, 1.0), (1.1, 0.85, 1.1), 0.92)
        chest.rock((s * 2.05, 6.0, 0.3), (1.3, 1.9, 2.0), 0.86, turn(0, 0, s * -14))  # noqa: F821
        chest.rock((s * 1.35, 7.0, -1.0), (2.4, 2.6, 1.9), 0.78)
        chest.rock((s * 2.45, 8.0, -0.1), (2.2, 1.7, 2.3), 1.05, turn(0, 0, s * -18))  # noqa: F821
    chest.rock((0.0, 5.7, -1.2), (2.2, 2.0, 1.4), 0.74)
    # The mane: rows of splinters over its back and shoulders, longest in the middle.
    for row, (y, z, long, r) in enumerate(((8.3, 0.2, 1.7, 0.42), (8.35, -0.65, 2.5, 0.5), (7.6, -1.5, 2.2, 0.5), (6.6, -1.9, 1.7, 0.44))):
        count = 7 if row < 2 else 6
        for i in range(count):
            u = (i / (count - 1) - 0.5) * 2.0
            wide = 2.7 - row * 0.25
            foot = (u * wide, y - abs(u) ** 2 * 0.8, z - 0.15 * abs(u))
            lean = V((u * 0.75, 1.0 - 0.18 * row, -0.45 - 0.42 * row)).normalized()
            size = long * (1.0 - 0.42 * abs(u)) * RNG.uniform(0.8, 1.2)
            chest.shard(foot, V(foot) + lean * size, r * RNG.uniform(0.8, 1.15), RNG.uniform(0.75, 1.05))
    chest.done()

    head = Part("Head", (0.0, 7.55, 1.5), chest)
    head.core((0.0, 7.6, 1.2), (0.0, 7.55, 2.9), 0.75, 0.85)
    # An arrowhead: brow plates down to a beak, a jaw under it, and the red between.
    head.rock((0.0, 8.35, 2.6), (1.5, 0.95, 1.7), 1.15, turn(0, 24, 0))  # noqa: F821
    head.shard((0.0, 8.3, 3.1), (0.0, 6.55, 4.0), 0.52, 1.2, n=4, waist=0.35)
    for s in (-1, 1):
        head.shard((s * 1.0, 8.55, 2.5), (s * 0.28, 7.05, 3.65), 0.42, 1.08, n=4, waist=0.3)
        head.rock((s * 1.2, 7.75, 2.2), (0.75, 1.5, 1.3), 0.95, turn(0, 0, s * 14))  # noqa: F821
        head.shard((s * 0.8, 6.95, 2.2), (s * 0.18, 6.25, 3.5), 0.3, 0.9, n=4, waist=0.4)
        # The ruff: splinters all the way round the face.
        for a, long in ((62, 1.5), (36, 1.35), (10, 1.15), (-18, 1.0), (-44, 0.8)):
            t = math.radians(a)  # noqa: F821
            foot = V((s * math.cos(t) * 1.15, 7.7 + math.sin(t) * 1.0, 2.0))  # noqa: F821
            tip = foot + V((s * math.cos(t), math.sin(t) * 0.95, -0.5)).normalized() * long * RNG.uniform(0.85, 1.2)  # noqa: F821
            head.shard(foot, tip, 0.3, RNG.uniform(0.8, 1.1))
    head.shard((0.0, 8.7, 2.1), (0.0, 10.5, 1.3), 0.36, 1.0)
    head.rock((0.0, 6.85, 2.1), (1.3, 0.7, 1.5), 0.85)
    for s in (-1, 1):
        head.slit(s * 0.72, 7.85, 0.95, 0.3, 28)
    head.done()

    for s, side in ((-1, "R"), (1, "L")):
        q = lambda *p: mirrored(p, s)  # noqa: E731
        upper = Part(f"Arm{side}", q(2.95, 7.75, 0.1), chest)
        upper.core(q(2.9, 7.8, 0.1), q(4.0, 5.1, 0.35), 0.62, 0.46)
        upper.rock(q(3.3, 7.75, 0.1), (1.7, 1.75, 1.8), 1.05)
        upper.rock(q(3.6, 6.55, 0.2), (1.35, 1.35, 1.35), 0.9)
        upper.rock(q(3.95, 5.6, 0.3), (1.15, 0.8, 1.15), 0.98)
        for k, (dy, long) in enumerate(((0.55, 1.7), (0.0, 1.4), (-0.6, 1.1))):
            foot = q(3.75, 7.95 + dy, -0.2 - 0.3 * k)
            upper.shard(foot, V(foot) + V((s * 0.75, 0.75 - 0.2 * k, -0.35)).normalized() * long, 0.36, 0.9)
        upper.done()
        fore = Part(f"Fore{side}", q(4.05, 5.0, 0.35), upper)
        fore.core(q(4.05, 5.1, 0.35), q(4.0, 2.6, 1.15), 0.5, 0.55)
        fore.rock(q(4.05, 4.55, 0.45), (1.25, 0.95, 1.35), 0.92)
        fore.rock(q(4.1, 3.55, 0.8), (1.7, 1.35, 1.75), 1.02)
        fore.rock(q(4.0, 2.75, 1.1), (1.35, 0.7, 1.4), 0.9)
        # A cuff of splinters, open toward the elbow.
        for k in range(6):
            t = math.radians(-70 + 50 * k)  # noqa: F821
            foot = V(q(4.1, 3.2, 0.85)) + V((s * math.cos(t) * 0.6, 0.0, -math.sin(t) * 0.6))  # noqa: F821
            fore.shard(foot, foot + V((s * math.cos(t) * 0.62, 1.0, -math.sin(t) * 0.62)).normalized() * RNG.uniform(1.4, 2.0), 0.34, RNG.uniform(0.8, 1.1))  # noqa: F821
        fore.done()
        hand = Part(f"Hand{side}", q(4.0, 2.45, 1.2), fore)
        hand.core(q(4.0, 2.5, 1.2), q(3.95, 1.7, 1.45), 0.42, 0.5)
        hand.rock(q(3.95, 1.95, 1.35), (1.55, 1.0, 1.3), 1.0)
        for k, (x, z) in enumerate(((3.35, 1.75), (3.8, 1.95), (4.3, 1.85), (4.65, 1.45))):
            hand.rock(q(x, 1.45, z), (0.5, 0.75, 0.5), 0.95, n=10)
            hand.shard(q(x, 1.25, z + 0.02), q(x * 0.985, 0.25, z + 0.3), 0.23, 1.1, n=4, waist=0.3)
        hand.shard(q(3.25, 1.95, 1.0), q(2.75, 1.0, 1.35), 0.26, 1.1, n=4, waist=0.4)
        hand.done()

        thigh = Part(f"Thigh{side}", q(1.25, 4.1, -0.35), hips)
        thigh.core(q(1.25, 4.1, -0.35), q(1.8, 2.3, 0.55), 0.62, 0.5)
        thigh.rock(q(1.45, 3.65, -0.1), (1.6, 1.4, 1.7), 0.92, turn(0, -22, s * -8))  # noqa: F821
        thigh.rock(q(1.72, 2.75, 0.4), (1.3, 0.95, 1.4), 1.02)
        thigh.done()
        shin = Part(f"Shin{side}", q(1.8, 2.25, 0.5), thigh)
        shin.core(q(1.8, 2.3, 0.5), q(1.75, 0.6, -0.15), 0.46, 0.42)
        shin.shard(q(1.8, 2.0, 0.9), q(1.85, 3.0, 1.25), 0.34, 1.05, n=4, waist=0.35)
        shin.rock(q(1.8, 1.85, 0.4), (1.15, 0.9, 1.15), 0.98)
        shin.rock(q(1.78, 1.05, 0.05), (1.3, 1.1, 1.3), 0.88)
        shin.done()
        foot = Part(f"Foot{side}", q(1.75, 0.55, -0.15), shin)
        foot.rock(q(1.75, 0.38, 0.1), (1.6, 0.85, 1.9), 0.95)
        for x in (1.25, 1.75, 2.25):
            foot.shard(q(x, 0.4, 0.75), q(x * 1.02, 0.08, 1.75), 0.28, 1.05, n=4, waist=0.35)
        foot.shard(q(1.75, 0.4, -0.6), q(1.8, 0.1, -1.4), 0.26, 0.9, n=4)
        foot.done()


reset()  # noqa: F821
STONE = material("ground_mid", name="Clast_Stone")  # noqa: F821
CRACK = material("threat", glow=2.0, name="Clast_Crack")  # noqa: F821
RNG = random.Random(9)  # noqa: F821
build()
export_glb(os.path.join(MODELS, "kit_clast.glb"), list(bpy.data.objects), BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "kit_clast", "kit_clast.blend"))  # noqa: F821
inspect("kit_clast", "front", target=(0.0, 0.0, 5.2), width=13.5, yaw=0.0, pitch=-6.0, size=(640, 640))  # noqa: F821
inspect("kit_clast", "side", target=(0.0, 0.0, 5.2), width=13.5, yaw=-48.0, pitch=-12.0, size=(640, 640))  # noqa: F821
