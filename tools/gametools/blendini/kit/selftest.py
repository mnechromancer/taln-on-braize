# Kit self-test:  blendini run <gametools>/blendini/kit/selftest.py   (exits 1 on failure)
# Sets its own lint rules, so it gives the same answer whatever the repo's gametools.toml says.
import bpy, sys
import blendini_kit as k

k.LINT.update(backface_culling=True, origin_at_base=True, cell_footprint=True, max_triangles=0)
k.reset_scene()
props = bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
print("gltf props present:", [p for p in ["use_visible", "export_yup", "export_apply", "export_cameras", "export_lights", "export_format", "export_extras"] if p in props])

stone = k.flat_material("Stone", (0.5, 0.5, 0.5))
# A 2 x 1 m block, 1.5 m tall, placed on the grid.
bpy.ops.mesh.primitive_cube_add(size=1.0)
o = bpy.context.active_object
o.scale = (2.0, 1.0, 1.5)
bpy.ops.object.transform_apply(scale=True)
o.data.materials.append(stone)
o.location = (3.0, 0.5, 0.75)
k.snap_origin_to_base(o)
good = k.report()
print("errors on good block:", good)

# A second block that breaks three rules: culling off, origin not at its base, footprint off the grid.
bad = k.flat_material("Bad", (1, 0, 0))
bad.use_backface_culling = False
bpy.ops.mesh.primitive_cube_add(size=1.0, location=(10.3, 0.5, 0.5))
b = bpy.context.active_object
b.data.materials.append(bad)
with_cells = k.report()
print("errors with bad block, cell rules on:", len(with_cells))

# The same file under rules for a game without a cell grid: only culling and the origin remain.
k.LINT.update(cell_footprint=False)
without_cells = k.report()
print("errors with bad block, cell rules off:", len(without_cells))

ok = good == [] and len(with_cells) == 3 and len(without_cells) == 2
print("selftest", "passed" if ok else "FAILED")
sys.exit(0 if ok else 1)
