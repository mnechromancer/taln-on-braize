# Modelling in Godot's frame. exec this after helpers.py: it builds on Mesh, empty and the palette materials.
#
# Pieces that dress the game's CSG (the Braize kit, the breakers) are easiest to model in the frame the builders
# place the CSG in: x east, y up, z south. A Mesh is built that way, then finish_piece() turns it a quarter turn about
# X into Blender's Z-up frame; the glTF export (export_yup) turns it back, so the numbers written in a build script
# are the numbers Godot sees.

TO_BLENDER = Matrix.Rotation(math.pi / 2.0, 4, "X")  # noqa: F821  Godot (x, y, z) -> Blender (x, -z, y)


def to_blender(p):
    return (p[0], -p[2], p[1])


def loft(m, rings, band_mats, top=None, bottom=None):
    """Joins rings of points (each the same length, going round the shape) with quads, one material per band between
    two rings, and closes the ends with flat caps (top/bottom: a material, or None to leave that end open)."""
    verts = [[m.bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    for k in range(len(rings) - 1):
        lo, hi = verts[k], verts[k + 1]
        m._tag([m.bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i])) for i in range(n)], band_mats[k])
    if bottom is not None:
        m._tag([m.bm.faces.new(list(reversed(verts[0])))], bottom)
    if top is not None:
        m._tag([m.bm.faces.new(verts[-1])], top)
    return verts


def ngon(cx, cz, y, r, n=9, spin=0.0, shift=(0.0, 0.0)):
    """A ring of n points round (cx, cz) at height y, moved by shift (x, z). With spin 0 a nonagon's corners sit where
    the CSG plateaus' do (between faces; face k points 40k degrees from +Z toward +X)."""
    out = []
    for k in range(n):
        a = spin + TAU * (k + 0.5) / n  # noqa: F821
        out.append((cx + shift[0] + math.sin(a) * r, y, cz + shift[1] + math.cos(a) * r))  # noqa: F821
    return out


def drum(m, mat, cx, cz, y0, y1, r0, r1, n=9, spin=0.0, lean=(0.0, 0.0), top=True):
    """A tapered n-sided drum standing from y0 to y1, its top ring shifted by `lean` (x, z)."""
    rings = [ngon(cx, cz, y0, r0, n, spin), ngon(cx, cz, y1, r1, n, spin, lean)]
    return loft(m, rings, [mat], top=mat if top else None, bottom=mat)


def strut(m, mat, a, b, r0, r1, n=9, spin=0.0):
    """An n-sided tapered beam from point a to point b (Godot frame), radius r0 at a and r1 at b."""
    a, b = Vector(a), Vector(b)  # noqa: F821
    axis = (b - a).normalized()
    side = axis.cross(Vector((0.0, 0.0, 1.0)) if abs(axis.z) < 0.9 else Vector((1.0, 0.0, 0.0))).normalized()  # noqa: F821
    up = side.cross(axis).normalized()
    rings = []
    for centre, r in ((a, r0), (b, r1)):
        ring = []
        for k in range(n):
            t = spin + TAU * (k + 0.5) / n  # noqa: F821
            ring.append(tuple(centre + (side * math.cos(t) + up * math.sin(t)) * r))  # noqa: F821
        rings.append(ring)
    return loft(m, rings, [mat], top=mat, bottom=mat)


def turn(yaw=0.0, pitch=0.0, roll=0.0):
    """A rotation in Godot's frame, in degrees: yaw about y, then pitch about x, then roll about z."""
    return Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(pitch), 4, "X") \
        @ Matrix.Rotation(math.radians(roll), 4, "Z")  # noqa: F821


def finish_piece(m, parent=None):
    """Turns the Godot-frame mesh into Blender's frame and makes the object (flat-shaded, see Mesh.finish)."""
    bmesh.ops.transform(m.bm, matrix=TO_BLENDER, verts=m.bm.verts)  # noqa: F821
    return m.finish(parent=parent)


def collider(name, parent, at, radius, height):
    """A Collider_* empty at `at` (Godot frame): where a builder stands a nine-sided CSG cylinder with this radius and
    height, so the piece blocks like the rest of the raised ground. In Godot the empty's x scale is the radius and its
    y scale the height."""
    e = empty(name, to_blender(at), parent)  # noqa: F821
    e.empty_display_type = "CIRCLE"
    e.scale = (radius, radius, height)  # Blender (x, y, z) is Godot (x, z, y)
    return e


def export_glb(path, objects, budget):
    """Exports just these objects as one .glb, refusing to go over the triangle budget."""
    count = triangles(objects)  # noqa: F821
    if count > budget:
        raise RuntimeError(f"{os.path.basename(path)}: {count} triangles, over its budget of {budget}")  # noqa: F821
    os.makedirs(os.path.dirname(path), exist_ok=True)  # noqa: F821
    bpy.ops.object.select_all(action="DESELECT")  # noqa: F821
    for obj in objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,  # noqa: F821
                              export_apply=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print(f"{os.path.basename(path)}: {count} triangles (budget {budget}) -> {path}")  # noqa: F821
    return count


def inspect(asset, name, target, width, yaw=-30.0, pitch=-25.0, size=(960, 480), sun=4.0):
    """A modelling picture, not a game one: an orthographic camera `width` metres across, looking at `target`
    (Blender frame) from `yaw` degrees round and `pitch` degrees down, with a raking sun so every facet shows. The
    game has no sun (Art Direction, Lighting); this is only for reading shapes. Written beside the sources as
    <name>_preview.png."""
    scene = bpy.context.scene  # noqa: F821
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = os.path.join(ROOT, "art", "blender", asset, f"{name}_preview.png")  # noqa: F821
    camera = bpy.data.cameras.new("inspect_camera")  # noqa: F821
    camera.type = "ORTHO"
    camera.ortho_scale = width
    camera.clip_end = 1000.0
    cam = bpy.data.objects.new("inspect_camera", camera)  # noqa: F821
    scene.collection.objects.link(cam)
    direction = Matrix.Rotation(math.radians(yaw), 3, "Z") @ Matrix.Rotation(math.radians(pitch), 3, "X") \
        @ Vector((0.0, 1.0, 0.0))  # noqa: F821
    cam.location = Vector(target) - direction * 200.0  # noqa: F821
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.world = bpy.data.worlds.new("inspect_world")  # noqa: F821
    scene.world.use_nodes = True
    sky = linear(PALETTE["sky"])  # noqa: F821
    next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (*sky, 1.0)
    light = bpy.data.lights.new("inspect_sun", "SUN")  # noqa: F821
    light.energy = sun
    sun_obj = bpy.data.objects.new("inspect_sun", light)  # noqa: F821
    scene.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = (math.radians(50.0), 0.0, math.radians(yaw + 35.0))  # noqa: F821
    bpy.ops.render.render(write_still=True)  # noqa: F821
    for obj in (cam, sun_obj):
        bpy.data.objects.remove(obj)  # noqa: F821
    print(f"inspect -> {scene.render.filepath}")
