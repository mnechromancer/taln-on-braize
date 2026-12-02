# Blender 5.2. Builds the Shelf's kit (P3-03) and exports one .glb per piece into game/art/models/kit/.
#
# Every piece is modelled in Godot's frame (x east, y up, z south: the frame build_braize_slice.gd places the CSG in),
# so its numbers read straight against the CSG it dresses, then turned into Blender's Z-up frame just before it
# becomes an object. The export turns it back (export_yup), so what is written here is what Godot sees.
#
# Each piece encloses the CSG it dresses: every face sits a few centimetres outside the CSG's and only drifts further
# out, so the CSG keeps collision while its faces stay hidden and nothing z-fights. Walkable tops sit 2.5-5 cm above
# the CSG's. The crags and the pillar carry Collider_* empties: the builder puts a nine-sided CSG cylinder there
# (radius = the empty's x scale, height = its y scale in Godot) so they block like the rest of the raised ground.
import os

exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821

exec(open(os.path.join(SRC, "..", "..", "common", "godot_frame.py"), encoding="utf-8").read())  # noqa: F821

KIT_DIR = os.path.join(MODELS, "kit")  # noqa: F821
BUDGET = 2000

reset()  # noqa: F821
BASE = material("ground_base")  # noqa: F821
SEAM = material("well_glow", glow=1.0)  # noqa: F821


# --- Ridge blocks -------------------------------------------------------------------------------------------------
# Ridge I is a 12 m x 2 m CSG wall; the blocks tile it every 4 m and are 4.2 m long, so neighbours overlap 10 cm each
# way. A block leans a few degrees but both faces stay outside the CSG slab at every height: the face it leans away
# from starts out further at the foot.

def slab(name, seed, half_len, half_thick, rows, lean_deg, margin, crest=None, cols=2):
    """A wall-like block along x, thick along z, front (+z, the Shelf's side) and back faces lofted through `rows`
    (height, (bulge min, bulge max), extra front bulge). Bulges push faces outward only."""
    rng = random.Random(seed)
    height = rows[-1][0]
    s = math.tan(math.radians(lean_deg))  # > 0 leans north (-z)
    lean_front = max(0.0, s * height)
    lean_back = max(0.0, -s * height)
    xs = [-half_len]
    for c in range(1, cols):
        xs.append(-half_len + 2.0 * half_len * c / cols + rng.uniform(-0.25, 0.25) * half_len / cols)
    xs.append(half_len)
    end_drift = [rng.uniform(0.0, 0.04) for _ in rows]
    rings = []
    for r, (y, (b0, b1), plinth) in enumerate(rows):
        front, back = [], []
        for i, x in enumerate(xs):
            if i == 0:
                x -= end_drift[r]
            elif i == len(xs) - 1:
                x += end_drift[r]
            front.append((x, y, half_thick + margin + lean_front - s * y + rng.uniform(b0, b1) + plinth))
            back.append((x, y, -half_thick - margin - lean_back - s * y - rng.uniform(b0, b1)))
        rings.append(front + list(reversed(back)))
    m = Mesh(name)
    verts = loft(m, rings, [BASE] * (len(rings) - 1), bottom=BASE, top=None if crest else BASE)
    if crest:
        n = len(xs)
        top = verts[-1]
        front, back = top[:n], list(reversed(top[n:]))
        ridge = [m.bm.verts.new(((f.co.x + b.co.x) / 2.0, height + rng.uniform(*crest),
                                 (f.co.z + b.co.z) / 2.0 + rng.uniform(-0.25, 0.25))) for f, b in zip(front, back)]
        faces = []
        for i in range(n - 1):
            faces.append(m.bm.faces.new((front[i], front[i + 1], ridge[i + 1], ridge[i])))
            faces.append(m.bm.faces.new((ridge[i], ridge[i + 1], back[i + 1], back[i])))
        faces.append(m.bm.faces.new((front[0], ridge[0], back[0])))
        faces.append(m.bm.faces.new((back[-1], ridge[-1], front[-1])))
        m._tag(faces, BASE)
    return finish_piece(m)


RIDGE_ROWS = [(0.0, (0.0, 0.06), 0.0), (2.6, (0.05, 0.3), 0.0), (5.9, (0.05, 0.35), 0.0), (9.1, (0.05, 0.3), 0.0),
              (12.05, (0.0, 0.08), 0.0)]
# Variant C: a plinth 0.55 m proud of the face up to 5 m, then a step too tall to climb.
RIDGE_ROWS_STEP = [(0.0, (0.0, 0.05), 0.55), (2.6, (0.05, 0.2), 0.55), (5.0, (0.0, 0.05), 0.55),
                   (5.08, (0.0, 0.05), 0.0), (8.6, (0.05, 0.3), 0.0), (12.05, (0.0, 0.08), 0.0)]

PIECES = []  # (glb name, objects)


def piece(glb, obj, *children):
    PIECES.append((glb, [obj, *children]))


piece("ridge_a", slab("RidgeA", 11, 2.1, 1.0, RIDGE_ROWS, 2.5, 0.08, crest=(0.25, 0.75), cols=3))
piece("ridge_b", slab("RidgeB", 23, 2.1, 1.0, RIDGE_ROWS, -2.5, 0.08, crest=(0.2, 0.6), cols=3))
piece("ridge_c", slab("RidgeC", 37, 2.1, 1.0, RIDGE_ROWS_STEP, 1.0, 0.08, crest=(0.35, 0.9), cols=3))

# --- Wall block ---------------------------------------------------------------------------------------------------
# 3 m tall, 1 m thick, 2 m long (+5 cm each end): six tile ShelfWallA, five ShelfWallB. The top's eaves sit 3 cm up
# and its crest 5-9 cm: neighbours overlap at their ends, and a flat top there would z-fight with the next one's.
piece("wall_block", slab("WallBlock", 41, 1.05, 0.5,
                         [(0.0, (0.0, 0.02), 0.0), (1.4, (0.03, 0.12), 0.0), (3.03, (0.0, 0.0), 0.0)],
                         2.5, 0.05, crest=(0.02, 0.06), cols=2))


# --- Plateau and ledge --------------------------------------------------------------------------------------------

def offset_outline(corners, per_edge):
    """Splits a convex outline into per_edge pieces per side. Each point comes with the direction that moves the
    sides next to it outward by exactly 1 m: the side's normal, or at a corner the normals' sum over (1 + their dot)."""
    n = len(corners)
    cx = sum(c[0] for c in corners) / n
    cz = sum(c[1] for c in corners) / n
    normals = []
    for i in range(n):
        a, b = corners[i], corners[(i + 1) % n]
        nx, nz = b[1] - a[1], -(b[0] - a[0])
        length = math.hypot(nx, nz)
        nx, nz = nx / length, nz / length
        mid = ((a[0] + b[0]) / 2.0 - cx, (a[1] + b[1]) / 2.0 - cz)
        if nx * mid[0] + nz * mid[1] < 0.0:
            nx, nz = -nx, -nz
        normals.append((nx, nz))
    out = []
    for i in range(n):
        p, q = normals[i - 1], normals[i]
        k = 1.0 + p[0] * q[0] + p[1] * q[1]
        out.append((corners[i], ((p[0] + q[0]) / k, (p[1] + q[1]) / k)))
        a, b = corners[i], corners[(i + 1) % n]
        for s in range(1, per_edge):
            t = s / per_edge
            out.append(((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), q))
    return out


def raised_block(name, corners, height, per_edge, seed, margin=0.05, top=0.03, bulge=(0.03, 0.2), seam=0.12,
                 seam_out=0.03):
    """A flat-topped block over a convex CSG outline: a Well seam glowing round its foot, sides faceted by a bulged
    middle row, top `top` above the CSG's and flat (it is walked on)."""
    rng = random.Random(seed)
    outline = offset_outline(corners, per_edge)
    bulges = [rng.uniform(*bulge) for _ in outline]

    def ring(y, d):
        return [(p[0] + v[0] * d(i), y, p[1] + v[1] * d(i)) for i, (p, v) in enumerate(outline)]

    rings = [ring(0.0, lambda i: margin + seam_out), ring(seam, lambda i: margin + seam_out),
             ring(seam, lambda i: margin), ring(height * 0.48, lambda i: margin + bulges[i]),
             ring(height + top, lambda i: margin)]
    m = Mesh(name)
    loft(m, rings, [SEAM, BASE, BASE, BASE], top=BASE, bottom=BASE)
    return finish_piece(m)


NONAGON = [(math.sin(TAU * (k + 0.5) / 9) * 12.0, math.cos(TAU * (k + 0.5) / 9) * 12.0) for k in range(9)]
piece("plateau", raised_block("Plateau", NONAGON, 1.5, 2, 53))
piece("ledge_block", raised_block("LedgeBlock", [(5.0, 5.0), (5.0, -5.0), (-5.0, -5.0), (-5.0, 5.0)], 3.0, 3, 59,
                                  bulge=(0.03, 0.25)))

# --- Ramp ---------------------------------------------------------------------------------------------------------
# 20 degrees, 1.5 m rise, 4 m wide (+5 cm each side), running down toward +x; origin on the floor at the middle of the
# slope's footprint. The slope sits 2.5 cm over the CSG's; scaled x2 along x and y it dresses the ledge's 3 m ramp
# (5 cm over). Its back runs 30 cm into what it climbs, 1.25 cm lower than the top it meets, so the two never share a
# plane.
RAMP_ANGLE = math.radians(20.0)
RAMP_RISE = 1.5
RAMP_LEN = RAMP_RISE / math.tan(RAMP_ANGLE)


def ramp(name):
    over, under, back, half_w = 0.025, 0.0125, 0.3, 2.05
    toe = (RAMP_RISE + over) / math.tan(RAMP_ANGLE)
    profile = [(-back, 0.0), (toe, 0.0), (0.0, RAMP_RISE + over), (0.0, RAMP_RISE + under), (-back, RAMP_RISE + under)]
    rings = [[(x - RAMP_LEN / 2.0, y, z) for x, y in profile] for z in (-half_w, half_w)]
    m = Mesh(name)
    loft(m, rings, [BASE], top=BASE, bottom=BASE)
    return finish_piece(m)


piece("ramp_20", ramp("Ramp20"))


# --- Crags: accretion ---------------------------------------------------------------------------------------------
# Things the core pulled in, half-legible: a leaning stump with a sunken block and a slab against it; a stack of
# nine-sided drums, steps too tall, with an arc of something buried on edge. Well seams glow in their fractures.

def crag_a():
    m = Mesh("CragA")
    lean = (0.11, 0.05)  # per metre of height: about 7 degrees
    heights = [0.0, 1.6, 3.2, 4.6]
    radii = [1.75, 1.55, 1.2, 0.75]
    rings = [ngon(0.0, 0.0, y, r, 9, 0.2, (lean[0] * y, lean[1] * y)) for y, r in zip(heights, radii)]
    loft(m, rings, [BASE] * 3, top=BASE, bottom=BASE)
    m.drift(0.12, seed=61)
    m.cube(BASE, (2.2, 1.8, 2.0), at=(1.45, 0.35, -0.7), turn=turn(25.0, 30.0, 12.0))
    m.cube(BASE, (0.5, 3.6, 1.7), at=(-1.45, 1.3, 0.5), turn=turn(-15.0, 8.0, 24.0))
    # A fracture down the stump's south face, the Well showing through.
    m.cube(SEAM, (0.12, 2.2, 0.5), at=(0.35, 1.5, 1.55), turn=turn(10.0, -5.0, 6.0))
    obj = finish_piece(m)
    return obj, collider("Collider_Stump", obj, (0.12, 0.0, 0.05), 0.85, 2.8)


def crag_b():
    m = Mesh("CragB")
    # Each drum starts a little inside the one below, so drift never opens a slit between them.
    drum(m, BASE, 0.0, 0.0, 0.0, 1.3, 2.6, 2.3, spin=0.1)
    drum(m, BASE, 0.45, -0.3, 1.12, 2.8, 2.0, 1.7, spin=0.45, lean=(0.15, -0.1))
    drum(m, BASE, 0.3, -0.25, 2.62, 4.3, 1.3, 1.05, spin=0.8, lean=(-0.2, 0.1))
    # Seams where the drums meet.
    drum(m, SEAM, 0.0, 0.0, 1.22, 1.34, 2.36, 2.36, spin=0.1)
    drum(m, SEAM, 0.6, -0.4, 2.74, 2.86, 1.78, 1.78, spin=0.45)
    m.drift(0.08, seed=67)
    # An arc of something buried on edge, leaning on the stack.
    for k in range(5):
        a = math.radians(-20.0 + k * 28.0)
        at = (2.3 + math.cos(a) * 2.0, -0.3 + math.sin(a) * 2.0, 1.4)
        m.cube(BASE, (0.42, 1.0, 0.5), at=at, turn=turn(-20.0, 0.0, math.degrees(a) + 8.0))
    obj = finish_piece(m)
    base = collider("Collider_Base", obj, (0.0, 0.0, 0.0), 2.0, 1.25)
    return obj, base, collider("Collider_Stack", obj, (0.45, 0.0, -0.3), 1.35, 2.4)


piece("crag_a", *crag_a())
piece("crag_b", *crag_b())


# --- Pillar: one of nine ------------------------------------------------------------------------------------------
# A nine-sided shaft leaning 2.5 degrees under a capital too big for it, turned off the shaft's facets.

def pillar():
    m = Mesh("Pillar")
    s = math.tan(math.radians(2.5))
    rings = [ngon(0.0, 0.0, 0.0, 0.66, 9), ngon(0.0, 0.0, 0.1, 0.66, 9), ngon(0.0, 0.0, 0.1, 0.56, 9),
             ngon(0.0, 0.0, 3.2, 0.53, 9, 0.0, (s * 3.2, 0.0)), ngon(0.0, 0.0, 6.1, 0.46, 9, 0.0, (s * 6.1, 0.0))]
    loft(m, rings, [SEAM, BASE, BASE, BASE], top=BASE, bottom=BASE)
    m.drift(0.035, seed=71)
    cap = (s * 6.0, 0.0)
    rings = [ngon(cap[0], 0.0, 5.95, 0.5, 9, 0.35), ngon(cap[0], 0.0, 5.95, 0.9, 9, 0.35),
             ngon(cap[0], 0.0, 6.85, 0.82, 9, 0.35, (0.05, 0.0))]
    loft(m, rings, [BASE, BASE], top=BASE, bottom=BASE)
    obj = finish_piece(m)
    return obj, collider("Collider_Shaft", obj, (0.15, 0.0, 0.0), 0.3, 5.6)


piece("pillar", *pillar())


# --- Export, one .glb per piece, then lay them out for the .blend and the picture ---------------------------------

bpy.context.view_layer.update()
x = 0.0
for glb, objects in PIECES:
    export_glb(os.path.join(KIT_DIR, f"{glb}.glb"), objects, BUDGET)
    root = objects[0]
    width = root.dimensions.x
    root.location.x = x + width / 2.0
    x += width + 2.0
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", "shelf_kit", "shelf_kit.blend"))

inspect("shelf_kit", "lineup", target=(x / 2.0, 0.0, 5.0), width=x + 4.0, size=(1600, 420))
