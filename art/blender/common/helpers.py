# Shared by every build_all.py in art/blender/: palette materials, a small mesh builder, vertex-colour masks, glTF
# export and preview renders. Each asset's build_all.py runs this file with exec, so everything here lands in its
# namespace. SRC (the asset's src/ folder) comes from `blendini build`.
import json
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(SRC, "..", "..", "..", ".."))  # noqa: F821  src -> asset -> blender -> art -> repo
MODELS = os.path.join(ROOT, "game", "art", "models")
TAU = math.tau

with open(os.path.join(ROOT, "art", "palette.json"), encoding="utf-8") as _f:
    _PALETTE = json.load(_f)
PALETTE = {**_PALETTE["environment"], **_PALETTE["taln"], **_PALETTE["roshar"], **_PALETTE["signal"]}
# Skin is Taln's alone, but like the environment it never glows.
ENVIRONMENT_ROLES = set(_PALETTE["environment"]) | set(_PALETTE["taln"]) | set(_PALETTE["roshar"])


def reset():
    """Starts from an empty file. Call it first in build_all.py, before any material is made."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def linear(hex_colour, shade=1.0):
    """A palette hex as Blender wants it: linear RGB (Blender's colour inputs are linear; the hexes are sRGB). A shade
    under 1 darkens it as it shows on the screen."""
    h = hex_colour.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0 * shade
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def _camel(role):
    return "".join(part.capitalize() for part in role.split("_"))


def material(role, glow=0.0, rough=1.0, name=None, shade=1.0):
    """A flat material in one palette role. Environment roles are named Env_<Role>, signal roles Sig_<Role>; a glow
    above 0 makes it emissive in its own colour. Only signal roles may glow (Art Direction, Palette system), except
    the Well's glow, which lights seams from below. A shade under 1 is the same colour that much darker, and is in the
    name as a percentage: Env_Bone_74."""
    if role not in PALETTE:
        raise ValueError(f"'{role}' is not a palette role: {sorted(PALETTE)}")
    if glow > 0.0 and role in ENVIRONMENT_ROLES and role != "well_glow":
        raise ValueError(f"environment role '{role}' may not glow")
    if not 0.0 < shade <= 1.0:
        raise ValueError(f"a shade is a share of a palette colour, not {shade}")
    part = "" if shade == 1.0 else f"_{round(shade * 100)}"
    name = name or f"{'Env' if role in ENVIRONMENT_ROLES else 'Sig'}_{_camel(role)}{part}"
    existing = bpy.data.materials.get(name)
    if existing:
        return existing
    colour = linear(PALETTE[role], shade)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    node.inputs["Base Color"].default_value = (*colour, 1.0)
    node.inputs["Metallic"].default_value = 0.0
    node.inputs["Roughness"].default_value = rough
    if glow > 0.0:
        node.inputs["Emission Color"].default_value = (*colour, 1.0)
        node.inputs["Emission Strength"].default_value = glow
    return mat


class Mesh:
    """Collects shapes, each with its own material and optional vertex-colour mask, into one flat-shaded mesh."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.materials = []
        self._masks = {}  # face -> (r, g, b, a); faces without one get (0, 0, 0, 1)

    def _tag(self, faces, mat, mask=None):
        if mat not in self.materials:
            self.materials.append(mat)
        index = self.materials.index(mat)
        for face in faces:
            face.material_index = index
            if mask is not None:
                self._masks[face] = mask
        return list(faces)

    def _faces_of(self, verts):
        return {face for vert in verts for face in vert.link_faces}

    def cube(self, mat, size, at=(0.0, 0.0, 0.0), turn=None, mask=None):
        """A box of `size` (x, y, z) centred on `at`, then turned."""
        matrix = Matrix.Translation(at) @ (turn or Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1.0))
        made = bmesh.ops.create_cube(self.bm, size=1.0, matrix=matrix)
        return self._tag(self._faces_of(made["verts"]), mat, mask)

    def prism(self, mat, radius, height, sides=9, at=(0.0, 0.0, 0.0), radius_top=None, turn=None, mask=None, spin=0.0):
        """An n-sided column standing on its base at `at` (nine sides by default: the Nine). A smaller radius_top tapers it."""
        top = radius if radius_top is None else radius_top
        matrix = Matrix.Translation(at) @ (turn or Matrix.Identity(4)) @ Matrix.Rotation(spin, 4, "Z") \
            @ Matrix.Translation((0.0, 0.0, height / 2.0))
        made = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=sides, radius1=radius,
                                     radius2=top, depth=height, matrix=matrix)
        return self._tag(self._faces_of(made["verts"]), mat, mask)

    def ball(self, mat, radius, subdivisions=1, at=(0.0, 0.0, 0.0), squash=(1.0, 1.0, 1.0), mask=None):
        matrix = Matrix.Translation(at) @ Matrix.Diagonal((*squash, 1.0))
        made = bmesh.ops.create_icosphere(self.bm, subdivisions=subdivisions, radius=radius, matrix=matrix)
        return self._tag(self._faces_of(made["verts"]), mat, mask)

    def poly_extrude(self, mat, outline, height, at_z=0.0, mask=None):
        """A flat outline of (x, y) points, counter-clockwise seen from above, pulled up by `height` into a solid."""
        bottom = [self.bm.verts.new((x, y, at_z)) for x, y in outline]
        top = [self.bm.verts.new((x, y, at_z + height)) for x, y in outline]
        faces = [self.bm.faces.new(list(reversed(bottom))), self.bm.faces.new(top)]
        n = len(outline)
        for i in range(n):
            j = (i + 1) % n
            faces.append(self.bm.faces.new((bottom[i], bottom[j], top[j], top[i])))
        return self._tag(faces, mat, mask)

    def lathe(self, mat, profile, segments, matrix=None, mask=None):
        """Turns a list of (radius, z) points around Z. Going up the outside of a shape keeps its faces facing out."""
        matrix = matrix or Matrix.Identity(4)
        rows = []
        for radius, z in profile:
            if radius < 1e-6:
                rows.append([self.bm.verts.new(matrix @ Vector((0.0, 0.0, z)))] * segments)
                continue
            rows.append([self.bm.verts.new(matrix @ Vector((radius * math.cos(TAU * i / segments),
                                                             radius * math.sin(TAU * i / segments), z)))
                         for i in range(segments)])
        faces = []
        for low, high in zip(rows, rows[1:]):
            for i in range(segments):
                j = (i + 1) % segments
                corners = []
                for vert in (low[i], low[j], high[j], high[i]):
                    if vert not in corners:
                        corners.append(vert)
                if len(corners) >= 3:
                    faces.append(self.bm.faces.new(corners))
        return self._tag(faces, mat, mask)

    def drift(self, amount, seed, faces=None):
        """Repetition with drift: nudges vertices by up to `amount` metres, the same way every build (seeded)."""
        rng = random.Random(seed)
        self.bm.verts.index_update()
        verts ={v for f in faces for v in f.verts} if faces else set(self.bm.verts)
        for vert in sorted(verts, key=lambda v: v.index):
            vert.co += Vector((rng.uniform(-amount, amount), rng.uniform(-amount, amount), rng.uniform(-amount, amount)))

    def finish(self, parent=None, origin=(0.0, 0.0, 0.0)):
        """Makes the object, flat-shaded, with the masks in COLOR_0 if any shape set one."""
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        if self._masks:
            # Float colours, so a mask value reaches the game as written (byte colours are stored sRGB-encoded and
            # the export converts them).
            layer = self.bm.loops.layers.float_color.new("COLOR_0")
            for face in self.bm.faces:
                mask = self._masks.get(face, (0.0, 0.0, 0.0, 1.0))
                for loop in face.loops:
                    loop[layer] = mask
        bmesh.ops.translate(self.bm, verts=self.bm.verts, vec=-Vector(origin))
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for poly in mesh.polygons:
            poly.use_smooth = False
        if self._masks:
            # The glTF export writes the *render* colour attribute as COLOR_0; a new attribute is neither active nor
            # the render one until told.
            mesh.color_attributes.active_color_name = "COLOR_0"
            mesh.color_attributes.render_color_index = mesh.color_attributes.active_color_index
        for mat in self.materials:
            mesh.materials.append(mat)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = origin
        if parent:
            obj.parent = parent
        return obj


def empty(name, at=(0.0, 0.0, 0.0), parent=None):
    """A named point with no mesh: a marker the game looks up (Marker_*), or a parent for parts."""
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = at
    obj.parent = parent
    return obj


def triangles(objects=None):
    total = 0
    for obj in objects or bpy.data.objects:
        if obj.type == "MESH":
            total += sum(len(p.vertices) - 2 for p in obj.data.polygons)
    return total


def save_and_export(asset, budget, glb_name=None, each=False):
    """Saves the .blend beside the sources and exports every object as one .glb into game/art/models. Refuses to
    export over the triangle budget (`each`: the budget is for every object by itself, for a set of figures)."""
    bpy.context.view_layer.update()
    objects = list(bpy.data.objects)
    count = triangles(objects)
    most = max(triangles([obj]) for obj in objects) if each else count
    if most > budget:
        raise RuntimeError(f"{asset}: {most} triangles, over its budget of {budget}")
    os.makedirs(MODELS, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    path = os.path.join(MODELS, f"{glb_name or asset}.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_extras=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "blender", asset, f"{asset}.blend"))
    print(f"{asset}: {count} triangles (budget {budget}), {os.path.getsize(path) // 1024} KB -> {path}")


def preview(asset, name, location, target, light_at=None, lens=50.0, size=(640, 360)):
    """A quick Cycles picture beside the sources, lit the Braize way: black world, one warm point light where Taln's
    would be, and whatever the model's own glow gives. For checking the model without Godot."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = os.path.join(ROOT, "art", "blender", asset, f"{name}_preview.png")

    camera = bpy.data.cameras.new("preview_camera")
    camera.lens = lens
    camera_object = bpy.data.objects.new("preview_camera", camera)
    scene.collection.objects.link(camera_object)
    camera_object.location = location
    camera_object.rotation_euler = (Vector(target) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera_object

    scene.world = bpy.data.worlds.new("preview_world")
    scene.world.use_nodes = True
    sky = linear(PALETTE["sky"])
    next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (*sky, 1.0)

    added = [camera_object]
    light = bpy.data.lights.new("preview_taln_light", "POINT")
    light.color = linear(PALETTE["stoneward_light"])
    light.energy = 400.0
    light_object = bpy.data.objects.new("preview_taln_light", light)
    scene.collection.objects.link(light_object)
    light_object.location = light_at or (location[0] * 0.5, location[1] * 0.5, 2.0)
    added.append(light_object)

    bpy.ops.render.render(write_still=True)
    for obj in added:
        bpy.data.objects.remove(obj)
    print(f"preview -> {scene.render.filepath}")
