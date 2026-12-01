extends SceneTree
## P3-02 (the pixel render: internal resolution and its whole-number scale,
## the mirror camera in its SubViewport, the orthographic rig and the pixel
## snap, the environment shader and its global uniforms) checks, run headless
## at a fixed 60 fps. Prints PASS/FAIL per check and exits with the number of
## failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p3_02_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const GRAYBOX := "res://scenes/graybox_station.tscn"
const CHECKS_META := "user://checks_meta.json"
const RENDER := "res://data/tuning/render_tuning.tres"

var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_scale()
	_check_snap()
	await _check_scene(SLICE)
	await _check_scene(GRAYBOX)
	print("")
	print("MANUAL  rendered captures at 270 and 360 lines, ortho and perspective, walking and with 400 enemies (P3-05).")
	print("")
	meta.wipe()
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check_scale() -> void:
	var cases: Array = [[Vector2i(1920, 1080), 360, 3, Vector2i(640, 360)], [Vector2i(1152, 648), 360, 2, Vector2i(576, 324)],
			[Vector2i(1280, 720), 360, 2, Vector2i(640, 360)], [Vector2i(2560, 1440), 360, 4, Vector2i(640, 360)],
			[Vector2i(3840, 2160), 360, 6, Vector2i(640, 360)], [Vector2i(800, 400), 360, 1, Vector2i(800, 400)],
			[Vector2i(1920, 1080), 270, 4, Vector2i(480, 270)], [Vector2i(1366, 768), 360, 2, Vector2i(683, 384)]]
	var off: Array[String] = []
	for c: Array in cases:
		var s: int = RenderTuning.scale_for(c[0].y, c[1])
		var size: Vector2i = RenderTuning.internal_size_for(c[0], c[1])
		if s != c[2] or size != c[3]:
			off.append("%s @%d -> x%d %s" % [c[0], c[1], s, size])
	_check("The whole-number scale brings the internal height nearest the target, and the internal size covers the window",
			off.is_empty(), "off: %s" % [off])


func _check_snap() -> void:
	var texel: float = 0.05
	var basis := Basis.from_euler(Vector3(deg_to_rad(-60.0), deg_to_rad(33.0), 0.0))
	var xf := Transform3D(basis, Vector3(12.34, 9.87, -3.21))
	var a: Dictionary = PixelView.snap(xf, texel)
	var b: Basis = basis.orthonormalized()
	var on_grid: bool = is_zero_approx(fposmod(a.origin.dot(b.x) / texel + 0.5, 1.0) - 0.5) \
			and is_zero_approx(fposmod(a.origin.dot(b.y) / texel + 0.5, 1.0) - 0.5)
	var again: Dictionary = PixelView.snap(Transform3D(basis, a.origin), texel)
	var nudged: Dictionary = PixelView.snap(Transform3D(basis, a.origin + b.x * texel * 0.3), texel)
	var depth_kept: bool = is_equal_approx(a.origin.dot(b.z), xf.origin.dot(b.z))
	_check("The snap moves the camera onto the pixel grid in its own plane (depth kept), by at most half a pixel; a snapped camera stays put; a 0.3-pixel nudge snaps back with a -0.3 offset",
			on_grid and depth_kept and absf(a.offset.x) <= 0.5 and absf(a.offset.y) <= 0.5
			and (again.offset as Vector2).is_zero_approx() and (again.origin as Vector3).is_equal_approx(a.origin)
			and (nudged.origin as Vector3).is_equal_approx(a.origin) and is_equal_approx(nudged.offset.x, -0.3),
			"offset %s, again %s, nudged %s" % [a.offset, again.offset, nudged.offset])


func _check_scene(path: String) -> void:
	var tuning: RenderTuning = load(RENDER)
	var station: GrayboxStation = (load(path) as PackedScene).instantiate()
	root.add_child(station)
	await _frames(3)
	var name: String = path.get_file().get_basename()
	var view: PixelView = station.get_node_or_null("PixelView")
	var rig: CameraRig = station.get_node("CameraRig")
	_check("%s: a PixelView mirrors the rig" % name, view != null and view.rig == rig and view.tuning == tuning,
			"%s" % [view])
	if view == null:
		station.queue_free()
		await _frames(2)
		return
	var hud: Node = station.get_node("Hud")
	var world_ok: bool = view.viewport != null and view.viewport.world_3d == root.find_world_3d()
	var hud_outside: bool = not view.viewport.is_ancestor_of(hud)
	var layer: CanvasLayer = view.display.get_parent() as CanvasLayer
	_check("%s: the world renders once, in the SubViewport (the window's 3D off); the image sits under the HUD, which stays outside at native resolution" % name,
			world_ok and root.disable_3d and hud_outside and layer.layer < (hud as CanvasLayer).layer
			and view.display.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
			"world %s, 3D off %s, layer %d" % [world_ok, root.disable_3d, layer.layer])
	var window: Vector2i = Vector2i(root.get_visible_rect().size)
	var m: int = view.margin()
	_check("%s: the SubViewport is the internal size plus the snap margin; the image is that times the scale" % name,
			view.internal_size == RenderTuning.internal_size_for(window, tuning.target_internal_height)
			and view.viewport.size == view.internal_size + Vector2i(2 * m, 2 * m)
			and view.display.size.is_equal_approx(Vector2(view.viewport.size * view.scale_factor)),
			"window %s -> %s x%d, viewport %s" % [window, view.internal_size, view.scale_factor, view.viewport.size])
	var source: Camera3D = rig.view_camera()
	var ortho: bool = tuning.projection == RenderTuning.CameraProjection.ORTHO_SNAPPED
	var arm: SpringArm3D = rig.get_node("PitchPivot/SpringArm3D")
	var expected: Camera3D.ProjectionType = Camera3D.PROJECTION_ORTHOGONAL if ortho else Camera3D.PROJECTION_PERSPECTIVE
	_check("%s: the rig's camera is %s; an orthographic size matches the perspective view at the arm's length" % [name,
			"orthographic" if ortho else "perspective"],
			source.projection == expected and rig.orthographic == ortho
			and (not ortho or is_equal_approx(source.size, CameraRig.ortho_size(arm.spring_length, source.fov))),
			"size %.2f for arm %.1f m, fov %.0f" % [source.size, arm.spring_length, source.fov])
	var texel: float = source.size / float(view.internal_size.y) if ortho else 0.0
	var moved: float = view.camera.global_position.distance_to(source.global_position)
	_check("%s: the pixel camera mirrors the rig's (same facing, within a pixel of its position, the margin's extra size)" % name,
			view.camera.global_basis.is_equal_approx(source.global_basis) and view.camera.projection == source.projection
			and (not ortho or moved <= texel * 0.75)
			and (not ortho or is_equal_approx(view.camera.size, texel * (view.internal_size.y + 2 * m))),
			"moved %.4f m (texel %.4f), offset %s" % [moved, texel, view.snap_offset])
	_check("%s: the environment shader's globals come from RenderTuning" % name,
			view.pushed_globals.size() == 7 and view.pushed_globals[&"braize_light_steps"] == tuning.light_steps
			and is_equal_approx(view.pushed_globals[&"braize_seam_cell"], tuning.seam_cell)
			and (view.pushed_globals[&"braize_seam_color"] as Color).is_equal_approx(tuning.palette.color(tuning.seam_role))
			and ProjectSettings.has_setting("shader_globals/braize_light_steps"), "%s" % [view.pushed_globals.keys()])
	var ground: StationGround = station.get_node("StationGround")
	var chunk_mat: ShaderMaterial = null
	for child in ground.get_children():
		if child is MeshInstance3D:
			chunk_mat = (child as MeshInstance3D).material_override as ShaderMaterial
			break
	var raised: CSGCombiner3D = station.get_node("RaisedGeometry")
	var raised_mat: ShaderMaterial = raised.material_override as ShaderMaterial
	var palette: Palette = tuning.palette
	_check("%s: the ground and raised geometry use braize_flat, ground base unlit and ground mid where lit; seams on the ground only" % name,
			chunk_mat != null and chunk_mat.shader.resource_path == "res://shaders/braize_flat.gdshader"
			and (chunk_mat.get_shader_parameter("base") as Color).is_equal_approx(palette.color(&"ground_base"))
			and (chunk_mat.get_shader_parameter("albedo") as Color).is_equal_approx(palette.color(&"ground_mid"))
			and chunk_mat.get_shader_parameter("seams") == true
			and raised_mat != null and (raised_mat.get_shader_parameter("base") as Color).is_equal_approx(palette.color(&"ground_base"))
			and raised_mat.get_shader_parameter("seams") == false, "")
	station.queue_free()
	await _frames(2)
	_check("%s: freeing the station turns the window's 3D back on" % name, not root.disable_3d, "")
