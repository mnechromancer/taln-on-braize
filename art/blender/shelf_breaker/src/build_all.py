# Blender 5.2. Builds the Shelf's breaker (P3-03) and exports game/art/models/shelf_breaker.glb.
#
# A unique architectural silhouette (Art Direction, Silhouette language: 3.0+ x Taln, no shared base shape): three
# legs, each bent at two knuckles (nine segments in all), bowing out and then in to hold a stepped crown that is
# wider at the top than the bottom, tilted 4 degrees, with a spike hanging from it toward the middle of the site.
# The site's trigger ring (4.5 m) stays open underneath: the feet stand at 6.6 m and the spike stops 3.4 m up, so
# Taln (about 2 m) walks in under it.
#
# Breaker_Seam is the one material code reads: the knuckle collars, the crown's seams and the spike's bands. The
# BreakerSite recolours it by state. Everything else is ground base. Modelled in Godot's frame (godot_frame.py):
# origin on the floor at the site's centre.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821

BUDGET = 30000

reset()  # noqa: F821
BASE = material("ground_base")  # noqa: F821
SEAM = material("voidlight_core", glow=3.0, name="Breaker_Seam")  # noqa: F821

m = Mesh("ShelfBreaker")  # noqa: F821
rng = random.Random(83)  # noqa: F821

# The crown: three drums, each wider than the one below (top-heavy, wrong), with a seam between them, and nine teeth
# round the top rim. Built upright round (0, 0); tilted with the spike afterwards.
CROWN = [(8.0, 8.9, 2.2, 2.6, 0.0), (9.1, 10.0, 2.9, 3.2, 0.2), (10.18, 10.7, 3.55, 3.4, 0.4)]
crown_faces_start = len(m.bm.faces)
for y0, y1, r0, r1, spin in CROWN:
    drum(m, BASE, 0.0, 0.0, y0, y1, r0, r1, spin=spin)  # noqa: F821
drum(m, SEAM, 0.0, 0.0, 8.86, 9.14, 2.62, 2.95, spin=0.1)  # noqa: F821
drum(m, SEAM, 0.0, 0.0, 9.96, 10.22, 3.24, 3.6, spin=0.3)  # noqa: F821
for k in range(9):
    a = TAU * (k + 0.5) / 9 + 0.4  # noqa: F821
    at = (math.sin(a) * 3.05, 10.6, math.cos(a) * 3.05)  # noqa: F821
    tip = (math.sin(a) * 3.35, 10.6 + rng.uniform(1.0, 1.9), math.cos(a) * 3.35)  # noqa: F821
    strut(m, BASE, at, tip, 0.32, 0.04, n=5, spin=a)  # noqa: F821

# The spike, hanging from the crown's underside, banded by two seams.
SPIKE = [(8.05, 1.7), (6.7, 1.15), (5.3, 0.66), (3.4, 0.07)]
rings = [ngon(0.0, 0.0, y, r, 9, 0.25) for y, r in SPIKE]  # noqa: F821
loft(m, list(reversed(rings)), [BASE] * 3, top=BASE, bottom=BASE)  # noqa: F821
drum(m, SEAM, 0.0, 0.0, 6.6, 6.82, 1.22, 1.12, spin=0.25)  # noqa: F821
drum(m, SEAM, 0.0, 0.0, 5.2, 5.42, 0.74, 0.62, spin=0.25)  # noqa: F821

# Tilt crown and spike together 4 degrees about a line through the crown's foot.
hung = list(m.bm.verts)
tilt = Matrix.Translation((0.0, 8.4, 0.0)) @ turn(20.0, 4.0, 0.0) @ Matrix.Translation((0.0, -8.4, 0.0))  # noqa: F821
bmesh.ops.transform(m.bm, matrix=tilt, verts=hung)  # noqa: F821

# Three legs, 120 degrees apart, each a foot and three segments bending at two knuckles (collars with a seam ring).
LEG = [(6.6, 0.0), (7.0, 3.3), (5.4, 6.6), (2.3, 8.45)]  # (distance from the centre, height) along the leg
RADII = [0.78, 0.64, 0.52, 0.44]
FEET = []
for leg in range(3):
    a = math.radians(90.0 + 120.0 * leg)  # noqa: F821
    out = (math.sin(a), math.cos(a))  # noqa: F821
    points = [(out[0] * d, y, out[1] * d) for d, y in LEG]
    FEET.append(points[0])
    drum(m, BASE, points[0][0], points[0][2], -0.2, 0.7, 1.15, 0.85, spin=a)  # noqa: F821
    for i in range(3):
        strut(m, BASE, points[i], points[i + 1], RADII[i], RADII[i + 1], spin=a)  # noqa: F821
    for i in (1, 2):
        p, q, r = (Vector(points[j]) for j in (i - 1, i, i + 1))  # noqa: F821
        axis = ((q - p).normalized() + (r - q).normalized()).normalized()
        strut(m, BASE, q - axis * 0.42, q + axis * 0.42, RADII[i] + 0.2, RADII[i] + 0.2, spin=a)  # noqa: F821
        strut(m, SEAM, q - axis * 0.08, q + axis * 0.08, RADII[i] + 0.26, RADII[i] + 0.26, spin=a)  # noqa: F821

m.drift(0.04, seed=89)  # noqa: F821
obj = finish_piece(m)  # noqa: F821
for i, foot in enumerate(FEET):
    out = Vector((foot[0], 0.0, foot[2])).normalized() * 0.12  # noqa: F821  the leg leans out as it rises
    collider(f"Collider_Foot{i}", obj, (foot[0] + out.x, 0.0, foot[2] + out.z), 0.42, 2.4)  # noqa: F821

objects = list(bpy.data.objects)  # noqa: F821
export_glb(os.path.join(MODELS, "shelf_breaker.glb"), objects, BUDGET)  # noqa: F821
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "shelf_breaker", "shelf_breaker.blend"))  # noqa: F821

inspect("shelf_breaker", "front", target=(0.0, 0.0, 6.0), width=20.0, yaw=0.0, pitch=-8.0, size=(720, 720))  # noqa: F821
inspect("shelf_breaker", "game_angle", target=(0.0, 0.0, 5.0), width=22.0, yaw=0.0, pitch=-40.0, size=(720, 720))  # noqa: F821
