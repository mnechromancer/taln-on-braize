"""Shared Blender helpers (Blender 5.2). Build scripts run through `blendini build` or `blendini run` get this module
on sys.path:  import blendini_kit as k

What it checks before an export is set per game in the repo's gametools.toml:

    [lint]
    backface_culling = true   every material culls back faces, so Godot doesn't render both sides (default true)
    origin_at_base = true     each exported root has its origin at the lowest point of its geometry (default true)
    cell_footprint = false    footprints snap to a 1 m grid: the footprint (whole metres) is centred on the origin and
                              its edges sit on integer coordinates (default false; for games built on a cell grid)
    max_triangles = 0         an upper bound for the whole file, 0 for none (default 0)

Units are always metric at scale 1.0 (1 Blender unit = 1 m). With cell_footprint on, set a custom property
footprint = (w, d)  on a root to state its footprint; otherwise it is the geometry's extent rounded up. Set
off_grid = True  on a root to skip the origin and footprint checks for it.

A script can override the file for itself:  k.LINT.update(cell_footprint=True)
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

TOL = 1e-3  # 1 mm

LINT = {"backface_culling": True, "origin_at_base": True, "cell_footprint": False, "max_triangles": 0}


def _load_lint():
    """[lint] from the repo's gametools.toml (entry.sh exports its path as BLENDINI_CONF), over the defaults."""
    path = os.environ.get("BLENDINI_CONF")
    if not path or not os.path.isfile(path):
        return
    try:
        import tomllib
        with open(path, "rb") as f:
            found = tomllib.load(f).get("lint", {})
    except Exception as e:  # a broken config must not pass silently as "no rules"
        print(f"blendini_kit: could not read [lint] from {path}: {e}")
        raise
    unknown = sorted(set(found) - set(LINT))
    if unknown:
        print(f"blendini_kit: unknown [lint] keys ignored: {', '.join(unknown)}")
    LINT.update({k: v for k, v in found.items() if k in LINT})


_load_lint()


# ---------- scene and materials ----------

def reset_scene():
    """Empty the file and set metric units at 1 BU = 1 m."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    us = bpy.context.scene.unit_settings
    us.system = 'METRIC'
    us.scale_length = 1.0
    us.length_unit = 'METERS'


def _srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def flat_material(name, rgb, roughness=0.9):
    """A flat named colour (sRGB, 0..1) with backface culling on. Reuses an existing material of that name."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_backface_culling = True
    # rgb is sRGB, as a colour picker or hex code gives it; Blender's colour inputs are scene-linear.
    lin = tuple(_srgb_to_linear(c) for c in rgb)
    mat.diffuse_color = (*lin, 1.0)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is not None:
        bsdf.inputs['Base Color'].default_value = (*lin, 1.0)
        bsdf.inputs['Roughness'].default_value = roughness
    return mat


# ---------- geometry measurement ----------

def _subtree(obj):
    out = [obj]
    for c in obj.children:
        out.extend(_subtree(c))
    return out


def world_bounds(obj):
    """World-space AABB of the evaluated meshes of obj and its descendants, or None if there are none."""
    dg = bpy.context.evaluated_depsgraph_get()
    lo = Vector((math.inf,) * 3)
    hi = Vector((-math.inf,) * 3)
    found = False
    for o in _subtree(obj):
        if o.type != 'MESH':
            continue
        ev = o.evaluated_get(dg)
        mw = ev.matrix_world
        for v in ev.data.vertices:
            p = mw @ v.co
            lo = Vector(map(min, lo, p))
            hi = Vector(map(max, hi, p))
            found = True
    return (lo, hi) if found else None


def snap_origin_to_base(obj, center=None):
    """Move obj's origin to the base of its own mesh without moving the geometry in the world. The origin goes to
    `center` (x, y) when given, which should be the centre of the asset's whole-cell footprint; otherwise to the
    centre of the geometry's bounds."""
    assert obj.type == 'MESH'
    b = world_bounds(obj)
    if b is None:
        return
    lo, hi = b
    cx, cy = center if center is not None else ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2)
    target = Vector((cx, cy, lo.z))
    local = obj.matrix_world.inverted() @ target
    obj.data.transform(Matrix.Translation(-local))
    obj.matrix_world.translation = target


def footprint_of(obj, lo, hi):
    fp = obj.get('footprint')
    if fp is not None:
        return int(fp[0]), int(fp[1])
    return max(1, math.ceil(hi.x - lo.x - TOL)), max(1, math.ceil(hi.y - lo.y - TOL))


# ---------- conventions ----------

def _exported_roots():
    return [o for o in bpy.context.scene.objects
            if o.parent is None and o.visible_get() and any(x.type == 'MESH' for x in _subtree(o))]


def _is_int(v):
    return abs(v - round(v)) <= TOL


def conventions():
    """Returns (errors, notes): lists of strings. Errors block export."""
    errors, notes = [], []
    us = bpy.context.scene.unit_settings
    if us.system != 'METRIC' or abs(us.scale_length - 1.0) > 1e-6:
        errors.append(f"units: need METRIC at scale 1.0, have {us.system} at {us.scale_length}")

    mats = set()
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for root in _exported_roots():
        for o in _subtree(root):
            if o.type != 'MESH':
                continue
            for slot in o.material_slots:
                if slot.material:
                    mats.add(slot.material)
            me = o.evaluated_get(dg).data
            me.calc_loop_triangles()
            tris += len(me.loop_triangles)
            if any(abs(s - 1.0) > 1e-6 for s in o.scale) and o.parent is None:
                notes.append(f"{o.name}: unapplied scale {tuple(round(s, 4) for s in o.scale)} (export applies it)")

        if root.get('off_grid'):
            notes.append(f"{root.name}: off_grid, origin and footprint not checked")
            continue
        b = world_bounds(root)
        lo, hi = b
        org = root.matrix_world.translation
        if LINT["origin_at_base"] and abs(lo.z - org.z) > TOL:
            errors.append(f"{root.name}: origin z {org.z:.3f} is not at the base ({lo.z:.3f})")
        if LINT["cell_footprint"]:
            w, d = footprint_of(root, lo, hi)
            if lo.x < org.x - w / 2 - TOL or hi.x > org.x + w / 2 + TOL or lo.y < org.y - d / 2 - TOL or hi.y > org.y + d / 2 + TOL:
                errors.append(f"{root.name}: geometry x {lo.x:.3f}..{hi.x:.3f}, y {lo.y:.3f}..{hi.y:.3f} leaves its "
                              f"{w}x{d} m footprint centred on the origin ({org.x:.3f}, {org.y:.3f})")
            if not (_is_int(org.x - w / 2) and _is_int(org.y - d / 2)):
                errors.append(f"{root.name}: {w}x{d} m footprint at origin ({org.x:.3f}, {org.y:.3f}) is off the cell grid")
            notes.append(f"{root.name}: footprint {w}x{d} m, height {hi.z - lo.z:.2f} m")
        else:
            notes.append(f"{root.name}: size {hi.x - lo.x:.2f} x {hi.y - lo.y:.2f} m, height {hi.z - lo.z:.2f} m")

    if LINT["backface_culling"]:
        for m in sorted(mats, key=lambda m: m.name):
            if not m.use_backface_culling:
                errors.append(f"material {m.name}: backface culling is off")
    if LINT["max_triangles"] and tris > LINT["max_triangles"]:
        errors.append(f"{tris} triangles is over the limit of {LINT['max_triangles']}")
    notes.append(f"{tris} triangles in {len(mats)} materials")
    return errors, notes


def report():
    errors, notes = conventions()
    for n in notes:
        print("  info ", n)
    for e in errors:
        print("  ERROR", e)
    return errors


def lint_or_exit():
    print(f"blendini lint {bpy.data.filepath}")
    if report():
        sys.exit(1)


# ---------- export ----------

def export_glb(path=None, force=False):
    """Check conventions, then write a .glb (next to the .blend unless path is given). Y-up, modifiers applied."""
    if path is None:
        path = os.path.splitext(bpy.data.filepath)[0] + '.glb'
    print(f"blendini export {bpy.data.filepath or '(unsaved)'} -> {path}")
    if report() and not force:
        print("blendini: conventions failed; fix them or pass 'force'")
        sys.exit(1)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format='GLB',
        use_visible=True,
        export_yup=True,
        export_apply=True,
        export_cameras=False,
        export_lights=False,
        export_extras=True,   # custom properties (footprint) reach Godot as node metadata "extras"
        # A mesh's active colour attribute becomes COLOR_0 even when its material does not read it in a way the
        # exporter recognises (a tint or a mask for a Godot shader). Meshes without one are unchanged.
        export_vertex_color='ACTIVE',
        export_active_vertex_color_when_no_material=True,
    )
    print(f"wrote {path}")
    return path


def save_blend(path):
    bpy.ops.wm.save_as_mainfile(filepath=path)
    print(f"wrote {path}")
