extends SceneTree
## P3-04 (Taln and the swarm walker as models; the first 2D pixel layer: the
## mote, the Stoneward dust burst, the siege ring and Well pool decals) checks,
## run headless at a fixed 60 fps. Prints PASS/FAIL per check and exits with
## the number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p3_04_checks.gd

const GRAYBOX := "res://scenes/graybox_station.tscn"
const SLICE := "res://scenes/braize_slice.tscn"
const CHECKS_META := "user://checks_meta.json"
const PALETTE := "res://data/art/palette.tres"
const RENDER := "res://data/tuning/render_tuning.tres"
const TALN_GLB := "res://art/models/taln.glb"
const TALN_BODY := "res://art/models/taln_body.res"
const TALN_GEM := "res://art/models/taln_gem.res"
const WALKER_GLB := "res://art/models/ash_walker.glb"
const WALKER_MESH := "res://art/models/ash_walker_mesh.res"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const MOTE_MATERIAL := "res://data/motes/mote_material.tres"
const MOTE_MESH := "res://data/motes/mote_mesh.tres"
const SHEETS: Array[StringName] = [&"mote", &"dust_burst", &"siege_ring", &"well_pool"]
## Taln's own signal hues (Art Direction: warmth is his; the vessel is Ashynite).
const TALN_SIGNALS: Array[StringName] = [&"stoneward_dark", &"stoneward_light", &"ashynite"]

var palette: Palette
var render: RenderTuning
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	Meta.state().redirect(CHECKS_META)
	Meta.state().wipe()
	# The gate build's kit carries Settle, which plays the dust.
	Cycle.director().tuning.default_aspect = load("res://data/aspects/gate_build.tres")
	palette = load(PALETTE)
	render = load(RENDER)
	_check_taln_model()
	_check_walker_model()
	_check_sheets()
	_check_mote()
	await _check_taln_in_scene()
	await _check_agony_mask()
	await _check_walker_custom_data()
	await _check_dust()
	await _check_decals()
	print("")
	print("MANUAL  rendered captures of Taln at Agony 0, 25, 50, 75 and 100%, and the swarm at 400 (P3-04).")
	print("")
	Meta.state().wipe()
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _triangles(mesh: Mesh) -> int:
	var count: int = 0
	for i in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(i)
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		count += ((indices as PackedInt32Array).size() if indices != null
				else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return count


## The palette role a colour is (within a step of 8 bits), or &"" if none. shade: the share of it the material's name says.
func _role_of(color: Color, shade: float = 1.0) -> StringName:
	for group: Dictionary in [palette.environment, palette.signals, palette.taln]:
		for role: StringName in group:
			var c: Color = (group[role] as Color) * shade
			if absf(c.r - color.r) < 1.5 / 255.0 and absf(c.g - color.g) < 1.5 / 255.0 and absf(c.b - color.b) < 1.5 / 255.0:
				return role
	return &""


## Each surface's material as [name, role, glows]; role &"" if off-palette.
func _materials(mesh: Mesh) -> Array:
	var out: Array = []
	for i in mesh.get_surface_count():
		var mat: StandardMaterial3D = mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null:
			out.append(["(none)", &"", false])
			continue
		# Env_Bone_74 is bone at 74%.
		var last: String = mat.resource_name.get_slice("_", mat.resource_name.get_slice_count("_") - 1)
		out.append([mat.resource_name, _role_of(mat.albedo_color, last.to_float() / 100.0 if last.is_valid_int() else 1.0), mat.emission_enabled])
	return out


## Off-palette surfaces, glowing environment roles (only the Well's glow may),
## and signal hues outside `allowed`.
func _colour_faults(mesh: Mesh, allowed: Array[StringName]) -> Array[String]:
	var faults: Array[String] = []
	for m: Array in _materials(mesh):
		var role: StringName = m[1]
		if role == &"":
			faults.append("%s off-palette" % m[0])
		elif palette.taln.has(role) and allowed != TALN_SIGNALS:
			faults.append("%s is Taln's own" % m[0])
		elif palette.is_signal(role) and role not in allowed:
			faults.append("%s carries %s" % [m[0], role])
		elif not palette.is_signal(role) and m[2] and role != &"well_glow":
			faults.append("%s glows in an environment role" % m[0])
	return faults


func _mask_colours(mesh: Mesh) -> Dictionary:
	var seen: Dictionary = {}
	for i in mesh.get_surface_count():
		var colors: Variant = mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
		if colors == null:
			continue
		for c: Color in colors:
			seen[Color(roundf(c.r), roundf(c.g), roundf(c.b))] = true
	return seen


func _node_position(glb: String, node_name: String) -> Variant:
	var scene: Node = (load(glb) as PackedScene).instantiate()
	var found: Node = scene.find_child(node_name, true, false)
	var at: Variant = (found as Node3D).position if found is Node3D else null
	scene.free()
	return at


# --- the models ---------------------------------------------------------------

func _check_taln_model() -> void:
	var body: ArrayMesh = load(TALN_BODY)
	var gem: ArrayMesh = load(TALN_GEM)
	var tris: int = _triangles(body) + _triangles(gem)
	var box: AABB = body.get_aabb()
	_check("Taln's model loads within his budget (≤ 20,000 triangles), origin on the floor, about Taln's height",
			body != null and gem != null and tris <= 20000 and absf(box.position.y) < 0.05 and box.size.y > 1.6
			and box.size.y < 2.1, "%d triangles, %s" % [tris, box])
	var faults: Array[String] = _colour_faults(body, TALN_SIGNALS) + _colour_faults(gem, TALN_SIGNALS)
	_check("Taln's materials are palette colours; his signal hues are his own (Stoneward warmth, the Ashynite vessel), never threat",
			faults.is_empty(), "faults %s; %s" % [faults, _materials(body).map(func(m: Array) -> String: return "%s=%s" % [m[0], m[1]])])
	var vessel: Array = _materials(body).filter(func(m: Array) -> bool: return m[1] == &"ashynite")
	_check("His grandmother's vessel seeps green: an emissive Ashynite surface", vessel.size() == 1 and vessel[0][2],
			"%s" % [vessel])
	var masks: Dictionary = _mask_colours(body)
	var wanted: Array[Color] = [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1), Color(0, 0, 0), Color(1, 1, 1)]
	_check("Taln's Ember mask is in COLOR_0: joint seams, spreading and bright cracks, plain armour and never-lit parts",
			wanted.all(func(c: Color) -> bool: return masks.has(c)) and masks.size() == wanted.size(), "%s" % [masks.keys()])
	var gem_at: Variant = _node_position(TALN_GLB, "Gem")
	_check("The peakspren gem is its own node, on the chest plate, on his front (Godot -Z, the way he walks)",
			gem_at != null and (gem_at as Vector3).z < -0.2 and (gem_at as Vector3).y > 1.0 and (gem_at as Vector3).y < 1.6,
			"Gem at %s" % [gem_at])


func _check_walker_model() -> void:
	var mesh: ArrayMesh = load(WALKER_MESH)
	var taln_height: float = (load(TALN_BODY) as ArrayMesh).get_aabb().size.y
	var box: AABB = mesh.get_aabb()
	var ratio: float = box.size.y / taln_height
	var tris: int = _triangles(mesh)
	_check("The walker loads within the swarm budget (≤ 1,500 triangles) at 0.5-0.9 x Taln's height, origin on the floor, narrow",
			tris <= 1500 and ratio >= 0.5 and ratio <= 0.9 and absf(box.position.y) < 0.05 and box.size.x < 0.8,
			"%d triangles, %.2f x Taln, %s" % [tris, ratio, box])
	var faults: Array[String] = _colour_faults(mesh, [&"threat"])
	_check("The walker's materials are palette colours: environment for its body, threat (the enemy's alone) for its eyes",
			faults.is_empty(), "faults %s" % [faults])
	var ash: SwarmType = load(ASH_WALKER)
	var mat: ShaderMaterial = ash.material as ShaderMaterial
	var masks: Dictionary = _mask_colours(mesh)
	var eyes_front: bool = true
	var eye_count: int = 0
	for i in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(i)
		var colors: Variant = arrays[Mesh.ARRAY_COLOR]
		if colors == null:
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v in verts.size():
			if (colors as PackedColorArray)[v].r > 0.5:
				eye_count += 1
				var p: Vector3 = verts[v]
				var band_bottom: float = mat.get_shader_parameter(&"eye_band_bottom") if mat.get_shader_parameter(&"eye_band_bottom") != null else 1.0
				eyes_front = eyes_front and p.z > 0.0 and p.y > band_bottom - 0.1 and p.y < 1.2
	_check("ash_walker.tres draws the model with the swarm shader: eyes from the COLOR_0 mask, on its front (+Z) at the eye band, no base offset",
			ash.mesh == load(WALKER_MESH) and mat != null and mat.shader.resource_path == "res://shaders/swarm_enemy.gdshader"
			and mat.get_shader_parameter(&"eye_from_mask") == true and is_zero_approx(float(mat.get_shader_parameter(&"base_offset")))
			and masks.has(Color(1, 0, 0)) and eye_count > 0 and eyes_front,
			"mesh %s, %d eye vertices, front %s" % [ash.mesh.resource_path if ash.mesh else "none", eye_count, eyes_front])
	var commander: SwarmType = load("res://data/swarm/ash_commander.tres")
	var hunter: SwarmType = load("res://data/swarm/notice_hunter.tres")
	_check("The commander and the hunter keep their placeholders", commander.mesh is CylinderMesh and hunter.mesh is CylinderMesh,
			"%s, %s" % [commander.mesh, hunter.mesh])


# --- the pixel layer ----------------------------------------------------------

func _check_sheets() -> void:
	var allowed: Dictionary = {}
	for group: Dictionary in [palette.environment, palette.signals]:
		for role: StringName in group:
			var c: Color = group[role]
			allowed[Color8(c.r8, c.g8, c.b8)] = role
	for asset: StringName in SHEETS:
		var path: String = PixelSheet.DIR + String(asset) + ".png"
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		image.convert(Image.FORMAT_RGBA8)
		var bad: Array[String] = []
		var roles: Dictionary = {}
		for y in image.get_height():
			for x in image.get_width():
				var c: Color = image.get_pixel(x, y)
				if c.a8 == 0:
					continue
				var key := Color8(c.r8, c.g8, c.b8)
				if c.a8 != 255 or not allowed.has(key):
					if bad.size() < 3:
						bad.append("(%d,%d) %s a%d" % [x, y, key.to_html(false), c.a8])
					continue
				roles[allowed[key]] = true
		var sheet := PixelSheet.new(asset)
		var one_row: bool = image.get_height() == sheet.frame_size.y \
				and image.get_width() == sheet.frame_size.x * sheet.frame_count()
		for i in sheet.frame_count():
			one_row = one_row and sheet.frames[i] == Rect2i(i * sheet.frame_size.x, 0, sheet.frame_size.x, sheet.frame_size.y)
		var import_ok: bool = _import_ok(path)
		var signals: Array = roles.keys().filter(func(r: StringName) -> bool: return palette.is_signal(r))
		_check("%s: palette colours only, every pixel at full or zero alpha; frames in one row as its JSON says; imported lossless, nearest, no mipmaps"
				% asset, bad.is_empty() and not roles.is_empty() and one_row and import_ok,
				"%dx%d, %d frames, signals %s%s%s" % [image.get_width(), image.get_height(), sheet.frame_count(), signals,
				"" if bad.is_empty() else ", bad %s" % [bad], "" if import_ok else ", import settings off"])
	var mote_roles: Array = _sheet_roles(&"mote", allowed)
	var pool_roles: Array = _sheet_roles(&"well_pool", allowed)
	var dust_roles: Array = _sheet_roles(&"dust_burst", allowed)
	var ring_roles: Array = _sheet_roles(&"siege_ring", allowed)
	_check("Signal hues where they belong: the mote's is Honor; the Well pool none; the dust's Stoneward (Taln's tree); the breaker's ring threat (the enemy's) and nothing else",
			mote_roles.filter(palette.is_signal) == [&"honor"] and pool_roles.filter(palette.is_signal).is_empty()
			and dust_roles.filter(palette.is_signal).all(func(r: StringName) -> bool: return String(r).begins_with("stoneward"))
			and ring_roles.filter(palette.is_signal) == [&"threat"]
			and not (mote_roles + pool_roles + dust_roles).has(&"threat"),
			"mote %s, pool %s, dust %s, ring %s" % [mote_roles, pool_roles, dust_roles, ring_roles])


func _sheet_roles(asset: StringName, allowed: Dictionary) -> Array:
	var image := Image.load_from_file(ProjectSettings.globalize_path(PixelSheet.DIR + String(asset) + ".png"))
	image.convert(Image.FORMAT_RGBA8)
	var roles: Dictionary = {}
	for y in image.get_height():
		for x in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.a8 == 255:
				roles[allowed.get(Color8(c.r8, c.g8, c.b8), &"?")] = true
	return roles.keys()


func _import_ok(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path + ".import") != OK:
		return false
	return cfg.get_value("params", "compress/mode", -1) == 0 and cfg.get_value("params", "mipmaps/generate", true) == false \
			and cfg.get_value("params", "detect_3d/compress_to", -1) == 0


func _check_mote() -> void:
	var mat: ShaderMaterial = load(MOTE_MATERIAL)
	var sheet := PixelSheet.new(&"mote")
	_check("The mote is the 4-frame Honor sprite, billboarded by mote.gdshader on a quad, its layout and timing from the sheet's JSON",
			load(MOTE_MESH) is QuadMesh and sheet.frame_count() == 4 and mat.shader.resource_path == "res://shaders/mote.gdshader"
			and mat.get_shader_parameter(&"sheet") == sheet.texture and mat.get_shader_parameter(&"frames") == sheet.frame_count()
			and Vector2(mat.get_shader_parameter(&"frame_px")) == Vector2(sheet.frame_size)
			and is_equal_approx(float(mat.get_shader_parameter(&"fps")), sheet.fps),
			"%d frames of %s at %.1f fps" % [sheet.frame_count(), sheet.frame_size, sheet.fps])


# --- in the game ----------------------------------------------------------------

func _fresh(scene: String) -> Node:
	var station: Node = (load(scene) as PackedScene).instantiate()
	root.add_child(station)
	await _ticks(3)
	return station


func _check_taln_in_scene() -> void:
	var station: Node = await _fresh(GRAYBOX)
	var taln: Taln = station.get_node("Taln")
	var collider: CollisionShape3D = taln.get_node("CollisionShape3D")
	var shape: CapsuleShape3D = collider.shape as CapsuleShape3D
	_check("Taln's collision is unchanged: the tuned capsule, standing on the floor",
			shape != null and is_equal_approx(shape.radius, taln.tuning.capsule_radius)
			and is_equal_approx(shape.height, taln.tuning.capsule_height)
			and collider.position.is_equal_approx(Vector3(0.0, taln.tuning.capsule_height / 2.0, 0.0))
			and is_equal_approx(taln.tuning.capsule_radius, 0.45) and is_equal_approx(taln.tuning.capsule_height, 2.0),
			"radius %.2f, height %.2f at %s" % [shape.radius, shape.height, collider.position])
	var body: MeshInstance3D = taln.get_node("Body")
	var gem: ToaumaGem = taln.get_node("Body/Gem")
	var gem_at: Variant = _node_position(TALN_GLB, "Gem")
	_check("Taln's Body is the model on the floor (the capsule mesh is gone); the gem node toauma_gem.gd drives sits where the model puts it",
			body.mesh == load(TALN_BODY) and body.position.is_zero_approx() and gem.mesh == load(TALN_GEM)
			and gem_at != null and gem.position.is_equal_approx(gem_at) and gem.material_override is StandardMaterial3D,
			"Body %s at %s, Gem at %s (model %s)" % [body.mesh.resource_path, body.position, gem.position, gem_at])
	station.queue_free()
	await _frames(2)


func _check_agony_mask() -> void:
	var station: Node = await _fresh(GRAYBOX)
	var taln: Taln = station.get_node("Taln")
	var body: AgonyBody = taln.get_node("AgonyBody")
	var model: MeshInstance3D = taln.get_node("Body")
	var shaded: bool = model.mesh.get_surface_count() > 0
	for i in model.mesh.get_surface_count():
		var m: ShaderMaterial = model.get_surface_override_material(i) as ShaderMaterial
		shaded = shaded and m != null and m.shader.resource_path == "res://shaders/taln_body.gdshader"
	var catalysis: Catalysis = station.get_node("Catalysis")
	# Held, so a full meter doesn't open the Welcome window under the check.
	catalysis.hold(&"checks", true)
	var stages: Array = []
	var energies: Array = []
	for share: float in [0.1, 0.3, 0.55, 0.8, 1.0]:
		taln.agony.value = share * taln.agony.tuning.meter_max
		taln.agony.is_locked = share >= 1.0
		await _frames(2)
		stages.append(model.get_instance_shader_parameter(&"ember_stage"))
		energies.append(model.get_instance_shader_parameter(&"ember_energy"))
	_check("Every surface of Taln's model draws with taln_body.gdshader; AgonyBody drives its ember per instance: stage 0-4 with the meter, energy rising",
			shaded and stages == [0, 1, 2, 3, 4]
			and energies[0] == 0.0 and energies[4] > energies[3] and energies[3] > energies[1] and body.step() == 4,
			"stages %s, energies %s" % [stages, energies.map(func(e: float) -> String: return "%.2f" % e)])
	taln.agony.empty()
	catalysis.hold(&"checks", false)
	station.queue_free()
	await _frames(2)


## Instance i's custom data (phase, flash, age, rooted) from the MultiMesh's
## buffer: a 3x4 transform, then the four custom floats.
func _custom(mm: MultiMesh, i: int) -> Color:
	var buffer: PackedFloat32Array = mm.buffer
	var at: int = i * 16 + 12
	return Color(buffer[at], buffer[at + 1], buffer[at + 2], buffer[at + 3]) if buffer.size() >= at + 4 else Color(0, 0, 0, 0)


func _check_walker_custom_data() -> void:
	var station: Node = await _fresh(GRAYBOX)
	var swarm: SwarmServer = station.get_node("SwarmServer")
	(station.get_node("SpawnDirector") as SpawnDirector).paused = true
	var ash: SwarmType = load(ASH_WALKER)
	var taln: Taln = station.get_node("Taln")
	var slot: int = swarm.spawn(ash, taln.global_position + Vector3(6.0, 0.0, 6.0), 1.0, 1.0)
	swarm.spawn(ash, taln.global_position + Vector3(-6.0, 0.0, 6.0), 1.0, 1.0)
	await _ticks(20)
	var mmi: MultiMeshInstance3D = null
	for child in swarm.get_children():
		if child is MultiMeshInstance3D and (child as MultiMeshInstance3D).multimesh.mesh == ash.mesh:
			mmi = child
	var ok: bool = mmi != null and mmi.multimesh.use_custom_data and mmi.material_override == ash.material
	var before: Color = _custom(mmi.multimesh, 0) if ok else Color()
	swarm.apply_damage_in_radius(taln.global_position + Vector3(6.0, 0.0, 6.0), 1.5, 1.0, Damage.Type.KINETIC)
	swarm.apply_root_in_cone(taln.global_position + Vector3(6.0, 0.0, 5.0), Vector3(0.0, 0.0, 1.0), 360.0, 3.0, 2.0)
	await _ticks(2)
	await _frames(1)
	var after: Color = Color()
	if ok:
		for i in mmi.multimesh.visible_instance_count:
			var c: Color = _custom(mmi.multimesh, i)
			if c.g > after.g:
				after = c
	_check("The walker's MultiMesh still carries custom data: phase, a hit flash, age since spawn, rooted",
			ok and before.b > 0.0 and after.g > 0.0 and after.a > 0.0 and swarm.is_enemy_alive(slot),
			"before %s, after a hit and a root %s" % [before, after])
	station.queue_free()
	await _frames(2)


func _check_dust() -> void:
	var station: Node = await _fresh(GRAYBOX)
	var taln: Taln = station.get_node("Taln")
	var settle: Settle = taln.loadout.get_behavior(&"settle")
	var dir := Vector3(0.0, 0.0, -1.0)
	settle._fire(taln.global_position, dir, false, 1.0)
	await _frames(1)
	var books: Array = settle.get_children().filter(func(n: Node) -> bool: return n is PixelFlipbook)
	var book: PixelFlipbook = books[0] if books.size() == 1 else null
	var at_ok: bool = book != null and book.global_position.is_equal_approx(taln.global_position + dir * settle.dust_reach)
	var sheet := PixelSheet.named(&"dust_burst")
	await create_timer(sheet.duration() + 0.2).timeout
	_check("Settle's cast plays the Stoneward dust burst once where the slam meets the ground, then frees it",
			at_ok and not sheet.loop and not is_instance_valid(book),
			"%d flipbook(s), at %s, %d frames at %.0f fps" % [books.size(), at_ok, sheet.frame_count(), sheet.fps])
	station.queue_free()
	await _frames(2)


func _check_decals() -> void:
	var station: Node = await _fresh(GRAYBOX)
	var pool: WellPool = station.get_node("WellPool1")
	var disc: Decal = pool.get_node("Disc") as Decal
	var pool_sheet := PixelSheet.named(&"well_pool")
	var pool_side: float = pool_sheet.frame_size.x * render.decal_texel
	_check("The Well pool is the well_pool sheet as a ground decal, its texels at the internal pixel scale across the pool",
			disc != null and disc.texture_albedo != null and disc.texture_emission != null
			and is_equal_approx(disc.size.x, pool.tuning.pool_radius * 2.0) and absf(pool_side - pool.tuning.pool_radius * 2.0) < 0.06,
			"decal %s, sheet %s px x %.2f m = %.2f m" % [disc.size if disc else Vector3.ZERO, pool_sheet.frame_size, render.decal_texel, pool_side])
	var half: float = pool.tuning.pool_capacity * 0.5
	pool.drain(half)
	_check("A draining pool shrinks and dims its decal", disc.scale.x < 1.0 and disc.modulate.r < 1.0,
			"scale %.2f, modulate %.2f" % [disc.scale.x, disc.modulate.r])
	station.queue_free()
	await _frames(2)
	var slice: Node = await _fresh(SLICE)
	var sites: Array[Node] = slice.find_children("*", "BreakerSite", true, false)
	var site: BreakerSite = sites[0] as BreakerSite if not sites.is_empty() else null
	var ring: Decal = site.get_node("Ring") as Decal if site else null
	var ring_sheet := PixelSheet.named(&"siege_ring")
	var ring_side: float = ring_sheet.frame_size.x * render.decal_texel
	var shown: Array = []
	if ring:
		for state: BreakerSite.State in [BreakerSite.State.WAITING, BreakerSite.State.SIEGE, BreakerSite.State.FALLEN]:
			site.set_state(state)
			shown.append(ring.texture_albedo == ring_sheet.frame_texture(state))
	_check("The breaker site's ring is the siege_ring sheet as a ground decal, one frame per state, at the internal pixel scale",
			ring != null and ring_sheet.frame_count() == 3 and shown == [true, true, true]
			and is_equal_approx(ring.size.x, site.tuning.site_radius * 2.0) and absf(ring_side - site.tuning.site_radius * 2.0) < 0.06,
			"states shown %s, sheet %s px x %.2f m = %.2f m" % [shown, ring_sheet.frame_size, render.decal_texel, ring_side])
	_check("Decals sample nearest (project setting)", ProjectSettings.get_setting("rendering/textures/decals/filter") == 0,
			"%s" % ProjectSettings.get_setting("rendering/textures/decals/filter"))
	slice.queue_free()
	await _frames(2)
