class_name KitPlace
extends Node3D
## How the four-kit run's place looks (spec v1.56): the light out of the cracks,
## columns for its stones, and the ice he looks up through from under the map.
## Presentation only; nothing here stops anybody or is asked about anything.
##
## Each of the three goes back to what the run had before by KitPlaceTuning, or
## for one run with `--look=plain` after `--` on the command line. show_as()
## changes it in play.

const STEPS := 200
const ICE_AT := -0.07
const SHADE_AT := 0.03
const GLOBALS: Array[StringName] = [&"kit_foe_a", &"kit_foe_b", &"kit_foe_c", &"kit_foe_d"]
## How far the haze, the ice and what is drawn on them go past the map.
const HAZE_PAST := Vector2(60.0, 78.0)
const ICE_PAST := Vector2(350.0, 220.0)
## The columns round the map, in lengths of about this many metres.
const LENGTH := 39.0
## Open water past the map's near edge.
## Farther than any map goes.
const EVERYWHERE := 500.0
## How much of the air's color the land beyond the map has, by day.
const LAND_IN_AIR := 0.55
const WATER_BEHIND: Array[KitMapLayout.Goal] = [KitMapLayout.Goal.OTHER, KitMapLayout.Goal.LAKE]

@export var tuning: KitPlaceTuning = preload("res://data/tuning/kits/kit_place_tuning.tres")
@export var run: KitRun

var light: KitPlaceTuning.Light
var stones: KitPlaceTuning.Stones
var under: KitPlaceTuning.Under
## Haze, glow, dark corners and shadows.
var fine: bool
## Metres to a pixel of stone and ground.
var texel: float
var marks: KitMarks
## What this map of Braize looks like and no other does (P2-96), or null.
var land: KitLand
## What stands far behind it, or null.
var landmark: KitLandmark
## Every column on the map, and every one round it.
var on_map: Array[KitDress.Column] = []
var round_it: Array[KitDress.Column] = []
var loose: Array[KitDress.Column] = []
## Where the ground is dark under somebody, as last drawn.
var shaded: Array[Vector3] = []
## What the shaders were last told, by name (the headless renderer can't be asked).
var pushed: Dictionary[StringName, Variant] = {}

var _dressed: Node3D
## The pillars' columns, all drawn at once, and which of them are whose: the first, and how many.
var _pillars: MultiMeshInstance3D
var _pillar_columns: Array[KitDress.Column] = []
var _columns_of: Dictionary[KitStone, Vector2i] = {}
var _fallen: Dictionary[KitStone, KitFallen] = {}
var _rng := RandomNumberGenerator.new()
var _ice: MeshInstance3D
var _ice_material: ShaderMaterial
var _steps: MultiMesh
var _steps_node: MultiMeshInstance3D
var _shades: MultiMesh
var _shades_node: MultiMeshInstance3D
var _haze: FogVolume
var _env: Environment
var _picture: PixelView
var _specks: GPUParticles3D
var _lines: int
## The share of them the picture has now: bigger pixels, fewer lines.
var _share: float = 1.0
var _was: Dictionary[StringName, Variant] = {}
var _taln_light: OmniLight3D
var _foe_lights: Dictionary[KitFoeStone, OmniLight3D] = {}
## Roshar's: the sun, and how much nearer the edge of it is for what he has given up.
var _sun: DirectionalLight3D
var _forgotten: float = 1.0


func _ready() -> void:
	# After the camera has moved, before PixelView copies it.
	process_priority = 500
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if run.layout.place:
		tuning = run.layout.place
	PlaySettings.read()
	if not tuning.day and not OS.get_cmdline_user_args().has("--look=plain"):
		land = run.layout.land
	light = tuning.light
	stones = tuning.stones
	under = tuning.under
	fine = tuning.fine and PlaySettings.is_fine()
	_share = PlaySettings.share_of_lines()
	texel = tuning.texel
	_lines = tuning.lines
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--texel="):
			texel = word.get_slice("=", 1).to_float()
		elif word.begins_with("--lines="):
			_lines = word.get_slice("=", 1).to_int()
	if OS.get_cmdline_user_args().has("--look=plain"):
		light = KitPlaceTuning.Light.EVEN
		stones = KitPlaceTuning.Stones.BOXES
		under = KitPlaceTuning.Under.OPEN
	if OS.get_cmdline_user_args().has("--look=fast"):
		fine = false
	_build_ice()
	_build_haze()
	_build_steps()
	_build_shades()
	_build_specks()
	# The run finds its stones and makes the environment its own in its _ready, after this.
	_set_up.call_deferred()


func _exit_tree() -> void:
	# Every other scene draws with these at nothing.
	_push(&"kit_below", 0.0)
	_push(&"kit_texel", 0.0)
	_push(&"kit_finer", 1.0)
	_push(&"kit_day", 0.0)
	_push(&"kit_storm", Vector4.ZERO)
	_push(&"kit_him", Vector4.ZERO)
	for name_of: StringName in GLOBALS:
		_push(name_of, Vector4(0.0, 0.0, 1.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"kit_marks", null)


func _set_up() -> void:
	if not is_inside_tree():
		return
	for node: Node in run.find_children("*", "PixelView", true, false):
		_picture = node as PixelView
	var world: WorldEnvironment = run.get_node_or_null("WorldEnvironment")
	if world:
		_env = world.environment
		var sky := ShaderMaterial.new()
		sky.shader = preload("res://shaders/kit_sky.gdshader")
		sky.set_shader_parameter("night", _by_air(KitLook.PALETTE.color(tuning.sky_role)))
		if tuning.day:
			sky.set_shader_parameter("low", _by_air(KitLook.PALETTE.color(tuning.edge_role)))
			sky.set_shader_parameter("land", _by_air(KitLook.PALETTE.color(tuning.ground_role).lerp(KitLook.PALETTE.color(tuning.edge_role), LAND_IN_AIR)))
			sky.set_shader_parameter("clouds", true)
			sky.set_shader_parameter("stars", tuning.stars)
			sky.set_shader_parameter("storm", KitLook.PALETTE.color(&"storm"))
		_env.sky = Sky.new()
		_env.sky.sky_material = sky
		_was = {&"ambient": _env.ambient_light_energy, &"fog": _env.fog_density, &"fog_color": _env.fog_light_color}
	_taln_light = run.taln().get_node_or_null("TalnLight")
	if _taln_light:
		_was[&"taln_energy"] = _taln_light.light_energy
		_was[&"taln_range"] = _taln_light.omni_range
	for stone in run.all_stones():
		var lamp := OmniLight3D.new()
		lamp.light_color = KitLook.foe_light()
		lamp.light_energy = tuning.foe_energy
		lamp.omni_range = tuning.foe_range * (1.4 if stone.is_breaker else 1.0)
		lamp.position = Vector3(0.0, stone.height * 0.6, stone.radius + 1.6)
		stone.add_child(lamp)
		_foe_lights[stone] = lamp
	if tuning.day:
		_forgotten = 1.0 + tuning.fog_a_memory * Meta.state().forgotten().size()
		_sun = DirectionalLight3D.new()
		_sun.light_color = _by_air(KitLook.PALETTE.color(tuning.sun_role))
		_sun.light_energy = tuning.sun
		_sun.shadow_enabled = fine
		_sun.directional_shadow_max_distance = 90.0
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		add_child(_sun)
		_sun.look_at_from_position(tuning.sun_from, Vector3.ZERO)
	marks = KitMarks.new(run.map_rect.grow(6.0))
	# Once: a picture handed over in every frame makes the engine rebuild whatever looks at it.
	RenderingServer.global_shader_parameter_set(&"kit_marks", marks.picture)
	_push(&"kit_marks_on", Vector4(marks.map.position.x, marks.map.position.y, marks.map.size.x, marks.map.size.y))
	run.landed_hard.connect(_on_landed_hard)
	run.shots.came_down.connect(_on_came_down)
	run.pillars.broke.connect(_on_pillar_broke)
	run.pillars.landed.connect(_on_pillar_landed)
	run.pillars.grew.connect(_on_pillar_grew)
	_build_columns()
	show_as(light, stones, under)


## A color of the place in its own light: a night has less of it.
func _by_air(color: Color) -> Color:
	return Color(color.r * tuning.air, color.g * tuning.air, color.b * tuning.air)


## The storm over a place by day, as the shaders want it: how far west it is,
## how dark, how wet the ground, and how near it is to coming (0 to 1 each).
func show_storm(front: float, dark: float, wet: float, coming: float) -> void:
	_push(&"kit_storm", Vector4(front, dark, wet, coming))


## A day goes by over it (KitDays): 0 as it was, 0.5 the middle of the night, 1 the next day.
func turn_the_day(share: float) -> void:
	var night: float = sin(PI * share)
	show_storm(-EVERYWHERE, night, 0.0, 0.0)
	if _sun:
		_sun.light_energy = tuning.sun * (1.0 - night)
		_sun.look_at_from_position(tuning.sun_from.rotated(Vector3.FORWARD, (share - roundf(share)) * PI * 0.8), Vector3.ZERO)


## With so much of its lines from here on, 0 to 1.
func set_lines(share: float) -> void:
	_share = share
	if _picture and light == KitPlaceTuning.Light.CRACKS:
		_picture.set_lines(roundi(_lines * _share))


## With what a slow computer does without, or not, at once.
func set_fine(on: bool) -> void:
	fine = on and tuning.fine and not OS.get_cmdline_user_args().has("--look=fast")
	if _sun:
		_sun.shadow_enabled = fine
	if _dressed:
		show_as(light, stones, under)


## Changes the look, at once.
func show_as(new_light: KitPlaceTuning.Light, new_stones: KitPlaceTuning.Stones, new_under: KitPlaceTuning.Under) -> void:
	light = new_light
	stones = new_stones
	under = new_under
	var lit: bool = light == KitPlaceTuning.Light.CRACKS
	var palette: Palette = tuning.palette
	_push(&"kit_below", 1.0 if lit else 0.0)
	_push(&"kit_seep", palette.color(tuning.seep_role))
	_push(&"kit_hot", KitLook.foe_light())
	_push(&"kit_day", 1.0 if lit and tuning.day else 0.0)
	_push(&"kit_air", _by_air(palette.color(tuning.edge_role)))
	var ground: ShaderMaterial = (run.get_node("StationGround") as StationGround).material as ShaderMaterial
	for material: ShaderMaterial in [ground, _ice_material, _haze.material as ShaderMaterial]:
		if material == null:
			continue
		material.set_shader_parameter("crack_cell", tuning.crack_cell)
		material.set_shader_parameter("crack_least", tuning.crack_least)
		material.set_shader_parameter("crack_most", tuning.crack_most)
		if land:
			_lay_slabs(material)
	if ground:
		ground.set_shader_parameter("ground_lift", tuning.ground_lift)
		ground.set_shader_parameter("pool", tuning.pool)
		ground.set_shader_parameter("ground_in", Vector4(run.map_rect.position.x, run.map_rect.position.y, run.map_rect.end.x, run.map_rect.end.y))
		ground.set_shader_parameter("power", tuning.crack_power if fine else 1.0)
		if land:
			ground.set_shader_parameter("slabs", land.slabs)
			ground.set_shader_parameter("ash", land.ash)
			ground.set_shader_parameter("ash_way", Vector2(sin(deg_to_rad(land.ash_way)), cos(deg_to_rad(land.ash_way))))
			ground.set_shader_parameter("ash_color", palette.color(&"bone"))
		if tuning.day:
			ground.set_shader_parameter("base", palette.color(tuning.ground_role))
			ground.set_shader_parameter("albedo", palette.color(tuning.ground_lit_role))
			ground.set_shader_parameter("grass", palette.color(&"grass"))
			ground.set_shader_parameter("crem", palette.color(&"crem"))
	if _sun:
		_sun.visible = lit
	if _env:
		_env.ambient_light_energy = tuning.ambient if lit else float(_was[&"ambient"])
		_env.fog_light_color = _by_air(palette.color(tuning.edge_role)) if lit and tuning.day else palette.color(&"sky") if lit else (_was[&"fog_color"] as Color)
		_env.fog_density = _was[&"fog"]
		_env.fog_sky_affect = 0.0 if lit else 1.0
		_env.background_mode = Environment.BG_COLOR
		_show_fine(lit and fine)
	if _taln_light:
		_taln_light.light_energy = tuning.taln_energy if lit else float(_was[&"taln_energy"])
		_taln_light.omni_range = tuning.taln_range if lit else float(_was[&"taln_range"])
	var built: bool = stones == KitPlaceTuning.Stones.COLUMNS
	_dressed.visible = built
	if _picture:
		_picture.set_lines(roundi(_lines * _share) if lit else 0)
		_picture.set_square(texel if lit and built else 0.0)
	_push(&"kit_shades", tuning.shades)
	_push(&"kit_pattern", tuning.pattern)
	_push(&"kit_grain", tuning.grain)
	for node: Node in run.get_node("Map").get_children():
		if node is KitStone:
			(node as KitStone).show_plain(not built)
	(run.get_node("Edges") as Node3D).visible = not built
	for stone in run.all_stones():
		stone.show_dressed(built)


## The ground's cracks as they are on this map and no other, from above and from below.
func _lay_slabs(material: ShaderMaterial) -> void:
	material.set_shader_parameter("crack_kind", land.cracks)
	material.set_shader_parameter("crack_cell", land.crack_cell)
	material.set_shader_parameter("crack_long", land.crack_long)
	material.set_shader_parameter("crack_shift", land.crack_shift)
	material.set_shader_parameter("crack_across", land.crack_across)
	material.set_shader_parameter("crack_middle", land.crack_middle)
	material.set_shader_parameter("crack_split", land.crack_split)


func _show_fine(on: bool) -> void:
	_specks.visible = on and tuning.specks > 0
	_specks.emitting = _specks.visible
	_haze.visible = on and tuning.haze > 0.0
	for node: Node in run.find_children("*", "KitWell", true, false):
		(node as KitWell).show_pool(on)
	_env.volumetric_fog_enabled = _haze.visible
	_env.volumetric_fog_density = 0.0
	_env.volumetric_fog_length = tuning.haze_length
	_env.volumetric_fog_sky_affect = 0.0
	_env.volumetric_fog_ambient_inject = 0.0
	_env.glow_enabled = on and tuning.glow > 0.0
	_env.glow_intensity = tuning.glow
	_env.glow_hdr_threshold = tuning.glow_from
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.ssao_enabled = on and tuning.corners > 0.0
	_env.ssao_intensity = tuning.corners
	_env.ssao_radius = tuning.corner_reach
	_env.ssao_light_affect = 0.25
	for stone: KitFoeStone in _foe_lights:
		_foe_lights[stone].shadow_enabled = on and tuning.foe_shadows


func _on_landed_hard(at: Vector3, speed: float, _hits: int) -> void:
	if at.y < 1.0:
		marks.strike(at, clampf(speed * tuning.strike_size, 1.5, tuning.strike_most), 1.0, 1.0)


func _on_came_down(_look: StringName, at: Vector3, _radius: float) -> void:
	if at.y < 1.0:
		marks.strike(at, tuning.strike_stone, 0.5, 0.0)


func _process(delta: float) -> void:
	# Where he is, and how much of what he raised in front of the camera is left out: none in a far view.
	var him: Vector3 = run.taln().get_global_transform_interpolated().origin
	_push(&"kit_him", Vector4(him.x, him.y, him.z, 0.0 if run.is_looking() else 1.0 - smoothstep(0.0, 0.3, run.camera().far_share)))
	KitLook.through_sight = run.camera().sight_share
	KitLook.eye = run.camera().view_camera().global_position
	KitLook.him = him
	if _dressed == null:
		return
	marks.close(delta, tuning.strike_seconds)
	_show_fallen()
	(_haze.material as ShaderMaterial).set_shader_parameter("thick", tuning.haze * (land.haze if land else 1.0) * lerpf(1.0, tuning.haze_sight, run.camera().sight_share))
	# F2 takes the pixels off, here as in every station.
	_push(&"kit_texel", texel if light == KitPlaceTuning.Light.CRACKS and (_picture == null or _picture.pixel_on) else 0.0)
	_push(&"kit_finer", _picture.finer() if _picture else 1.0)
	var eye: Vector3 = run.camera().view_camera().global_position
	var below: bool = eye.y < -0.05
	if light == KitPlaceTuning.Light.CRACKS:
		var stood: Array[KitFoeStone] = run.all_stones()
		for i in mini(stood.size(), GLOBALS.size()):
			var stone: KitFoeStone = stood[i]
			var reach: float = tuning.hot_reach_breaker if stone.is_breaker else tuning.hot_reach
			_push(GLOBALS[i], Vector4(stone.global_position.x, stone.global_position.z, reach, 0.0 if stone.is_down else 1.0))
		if _env:
			var high: float = smoothstep(tuning.fog_low, tuning.fog_high, eye.y)
			_env.background_mode = Environment.BG_COLOR if below else Environment.BG_SKY
			_env.fog_density = lerpf(tuning.fog_density, tuning.fog_density_high, high) * _forgotten * (land.fog if land else 1.0)
	for stone: KitFoeStone in _foe_lights:
		_foe_lights[stone].visible = light == KitPlaceTuning.Light.CRACKS and not stone.is_down
	_specks.global_position = Vector3(run.taln().global_position.x, 0.0, run.taln().global_position.z)
	var iced: bool = below and under == KitPlaceTuning.Under.ICE
	_ice.visible = iced
	_steps_node.visible = iced
	_shades_node.visible = light == KitPlaceTuning.Light.CRACKS and tuning.shade > 0.0 and not below
	if _shades_node.visible:
		_show_shades()
	if iced:
		if _env:
			_env.background_color = _ice_material.get_shader_parameter("far_off")
		_show_steps()


func _push(called: StringName, value: Variant) -> void:
	if pushed.get(called) == value:
		return
	pushed[called] = value
	RenderingServer.global_shader_parameter_set(called, value)


# --- what it builds ----------------------------------------------------------------

func _build_columns() -> void:
	_dressed = Node3D.new()
	_dressed.name = "Columns"
	add_child(_dressed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	if tuning.day:
		_build_rock(rng)
		return
	var rock: KitLand.Rock = land.rock if land else KitLand.Rock.COLUMNS
	var material: ShaderMaterial = KitDress.stone_material()
	var pillars: Array[KitDress.Column] = []
	for node: Node in run.get_node("Map").get_children():
		var stone := node as KitStone
		if stone == null:
			continue
		if stone.radius > 0.0:
			_add_pillar(stone, KitDress.pillar_of(rock, stone.global_position, stone.radius, stone.height, rng), pillars)
		else:
			_stand(KitDress.ledge_of(rock, stone.global_position, stone.size, stone.height, rng), material, on_map)
	_pillar_columns = pillars
	_pillars = _stand(pillars, material, on_map)
	var map: Rect2 = run.map_rect
	material = KitDress.stone_material()
	material.set_shader_parameter("map_in", Vector4(map.position.x, map.position.y, map.end.x, map.end.y))
	# In lengths, so what is behind the camera isn't drawn.
	var lengths: int = ceili(map.size.y / LENGTH)
	for i in lengths:
		var a: float = lerpf(map.end.y + 4.0, map.position.y - 4.0, float(i) / lengths)
		var b: float = lerpf(map.end.y + 4.0, map.position.y - 4.0, float(i + 1) / lengths)
		for side: float in [-1.0, 1.0]:
			var x: float = map.end.x if side > 0.0 else map.position.x
			_stand(KitDress.edge_of(rock, Vector3(x, 0.0, a), Vector3(x, 0.0, b), Vector3.RIGHT * side, rng), material, round_it)
	for side: float in [-1.0, 1.0]:
		if side > 0.0 and run.layout.goal in WATER_BEHIND:
			# Open water there.
			continue
		var z: float = map.end.y if side > 0.0 else map.position.y
		_stand(KitDress.edge_of(rock, Vector3(map.position.x, 0.0, z), Vector3(map.end.x, 0.0, z), Vector3.BACK * side, rng), material, round_it)
	_lay_loose(rock, material, rng)
	if land == null or land.landmark == &"":
		_stand(KitDress.far_off(map), material, round_it)
		return
	_stand(KitDress.far_of(rock, map), material, round_it)
	landmark = KitLandmark.new(land, map)
	_dressed.add_child(landmark)
	landmark.show_out(Meta.state().lights_out.get(run.layout.id, 0))


## What has come off the stones of the map lies at their feet, and some of it out in the open
## (P2-175): the ground is as bare as before where they walk, and round the Well. It only shows.
func _lay_loose(rock: KitLand.Rock, material: Material, rng: RandomNumberGenerator) -> void:
	var map: Rect2 = run.map_rect
	var many: int = roundi(tuning.loose * map.get_area() * 0.01 * (land.loose if land else 1.0))
	var feet: Array[KitStone] = []
	for node: Node in run.get_node("Map").get_children():
		if node is KitStone:
			feet.append(node)
	var lie: Array[KitDress.Column] = []
	for i in many:
		var size: float = rng.randf_range(tuning.loose_size.x, tuning.loose_size.y)
		var at := Vector3(rng.randf_range(map.position.x, map.end.x), 0.0, rng.randf_range(map.position.y, map.end.y))
		if rng.randf() < tuning.loose_at_feet:
			# Under the map's edge, or round one of its stones.
			var which: int = rng.randi_range(-2, feet.size() - 1)
			var out: float = absf(rng.randfn(0.0, 1.6)) + 0.4
			if which < 0:
				at.x = map.position.x + out if which == -1 else map.end.x - out
			else:
				at = _beside(feet[which], out, rng)
		if not _lies_free(at, size):
			continue
		lie.append_array(KitDress.loose_of(rock, at, size, rng))
	_stand(lie, material, loose)


## So far out from this stone, somewhere round it.
func _beside(stone: KitStone, out: float, rng: RandomNumberGenerator) -> Vector3:
	var foot: Vector3 = Vector3(stone.global_position.x, 0.0, stone.global_position.z)
	if stone.radius > 0.0:
		var turned: float = rng.randf() * TAU
		return foot + Vector3(cos(turned), 0.0, sin(turned)) * (stone.radius + out)
	var half: Vector3 = stone.size * 0.5
	var along: float = rng.randf_range(-1.0, 1.0)
	var side: float = 1.0 if rng.randf() < 0.5 else -1.0
	var by := Vector3(side * (half.x + out), 0.0, along * half.z) if rng.randf() < half.z / (half.x + half.z) else Vector3(along * half.x, 0.0, side * (half.z + out))
	return stone.global_transform.basis.orthonormalized() * by + foot


func _lies_free(at: Vector3, size: float) -> bool:
	if not run.map_rect.grow(-0.3).has_point(Vector2(at.x, at.z)) or at.distance_to(run.well_at()) < tuning.loose_off_well:
		return false
	for road in run.layout.roads:
		if road.off_all(at) < tuning.loose_off_roads:
			return false
	return not run.layout.on_ring(Vector2(at.x, at.z), size) and not run.is_stone_at(at, size * 0.5)


## Roshar's: rock in layers, boulders round the map, flat hills far off, and what grows.
func _build_rock(rng: RandomNumberGenerator) -> void:
	var material: ShaderMaterial = KitDress.day_stone(tuning)
	var flat: Array[Transform3D] = []
	var piled: Array[KitDress.Column] = []
	for node: Node in run.get_node("Map").get_children():
		var stone := node as KitStone
		if stone and stone.radius > 0.0:
			_add_pillar(stone, KitDress.stack(stone.global_position, stone.radius, stone.height, rng), piled)
		elif stone:
			flat.append_array(KitDress.terrace(stone.global_position, stone.size, stone.height, rng))
	_pillar_columns = piled
	_pillars = _stand(piled, material, on_map)
	_dressed.add_child(KitDress.blocks(flat, material, rng))
	var map: Rect2 = run.map_rect
	material = KitDress.day_stone(tuning)
	material.set_shader_parameter("map_in", Vector4(map.position.x, map.position.y, map.end.x, map.end.y))
	for side: float in [-1.0, 1.0]:
		var x: float = map.end.x if side > 0.0 else map.position.x
		_stand(KitDress.boulders(Vector3(x, 0.0, map.end.y), Vector3(x, 0.0, map.position.y), Vector3.RIGHT * side, rng), material, round_it)
		var z: float = map.end.y if side > 0.0 else map.position.y
		if side < 0.0 or run.layout.goal != KitMapLayout.Goal.LAKE:
			_stand(KitDress.boulders(Vector3(map.position.x, 0.0, z), Vector3(map.end.x, 0.0, z), Vector3.BACK * side, rng), material, round_it)
	_stand(KitDress.hills(map, rng).filter(func(one: KitDress.Column) -> bool:
		return run.layout.goal not in WATER_BEHIND or one.at.origin.z < map.end.y or absf(one.at.origin.x) > 62.0), material, round_it)
	if tuning.tufts > 0:
		_dressed.add_child(KitDress.tufts(tuning.tufts, map, func(at: Vector3) -> bool: return not run.is_stone_at(at, 0.6), rng))


## All of these where they stand, one draw for each shape there is among them.
func _stand(list: Array[KitDress.Column], material: Material, among: Array[KitDress.Column]) -> MultiMeshInstance3D:
	among.append_array(list)
	var by_shape: Dictionary[KitDress.Shape, Array] = {}
	for one in list:
		if not by_shape.has(one.shape):
			by_shape[one.shape] = [] as Array[KitDress.Column]
		by_shape[one.shape].append(one)
	if list.is_empty():
		by_shape[KitDress.Shape.SHAFT] = [] as Array[KitDress.Column]
	var node: MultiMeshInstance3D
	for shape in by_shape:
		node = KitDress.columns(by_shape[shape], material)
		_dressed.add_child(node)
	return node


func _add_pillar(stone: KitStone, columns: Array[KitDress.Column], to: Array[KitDress.Column]) -> void:
	_columns_of[stone] = Vector2i(to.size(), columns.size())
	to.append_array(columns)


# --- a pillar that comes down (KitPillars) -------------------------------------------

## Its columns up to this height and no higher.
func _cut_pillar(stone: KitStone, to: float) -> void:
	var which: Vector2i = _columns_of[stone]
	for i in range(which.x, which.x + which.y):
		var column: KitDress.Column = _pillar_columns[i]
		var up: Vector3 = column.at.basis.y
		# Broken off, so no two are as high as each other.
		var most: float = maxf(0.02, to - column.at.origin.y - (0.1 * ((i * 4) % 5) if to < stone.height else 0.0))
		_pillars.multimesh.set_instance_transform(i,
				Transform3D(column.at.basis.scaled_local(Vector3(1.0, minf(1.0, most / up.length()), 1.0)), column.at.origin))


func _on_pillar_broke(stone: KitStone, toward: Vector3) -> void:
	var which: Vector2i = _columns_of[stone]
	_cut_pillar(stone, KitPillars.tuning.stump)
	var pieces := KitFallen.new(_pillar_columns.slice(which.x, which.x + which.y), stone.global_position, toward,
			KitPillars.tuning.stump, _pillars.material_override, _rng)
	_dressed.add_child(pieces)
	_fallen[stone] = pieces


func _on_pillar_landed(from: Vector3, to: Vector3, _hits: int) -> void:
	for share: float in [0.2, 0.55, 0.9]:
		marks.strike(from.lerp(to, share), KitPillars.tuning.wide * 1.3, 0.8, 0.0)


func _on_pillar_grew(stone: KitStone) -> void:
	_cut_pillar(stone, stone.height)
	if _fallen.has(stone):
		_fallen[stone].queue_free()
		_fallen.erase(stone)


func _show_fallen() -> void:
	for one in run.pillars.fallen:
		var pieces: KitFallen = _fallen[one.stone]
		match one.step:
			KitPillars.FALLING:
				pieces.show_falling(KitPillars.share_of(one))
			KitPillars.LYING:
				pieces.show_lying(one.clock)
			KitPillars.GROWING:
				var share: float = KitPillars.share_of(one)
				pieces.show_sinking(minf(1.0, share * 1.6))
				_cut_pillar(one.stone, lerpf(KitPillars.tuning.stump, one.stone.height - 0.01, share))


func _around_the_map(tall: float) -> AABB:
	var wide: Rect2 = run.map_rect.grow(ICE_PAST.y)
	return AABB(Vector3(wide.position.x, -2.0, wide.position.y), Vector3(wide.size.x, tall, wide.size.y))


func _build_haze() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_haze.gdshader")
	material.set_shader_parameter("thick", tuning.haze * (land.haze if land else 1.0))
	material.set_shader_parameter("tall", tuning.haze_height)
	material.set_shader_parameter("glow", tuning.haze_glow)
	material.set_shader_parameter("crack_cell", tuning.crack_cell)
	_haze = FogVolume.new()
	_haze.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	var map: Rect2 = run.map_rect
	_haze.size = Vector3(map.size.x + HAZE_PAST.x, 9.0, map.size.y + HAZE_PAST.y)
	_haze.position = Vector3(map.get_center().x, 4.45, map.get_center().y)
	_haze.material = material
	_haze.visible = false
	add_child(_haze)


func _build_ice() -> void:
	_ice_material = ShaderMaterial.new()
	_ice_material.shader = preload("res://shaders/kit_ice.gdshader")
	# Over the outline pass, which redraws everything solid.
	_ice_material.render_priority = 1
	_ice_material.set_shader_parameter("least", tuning.ice_least)
	_ice_material.set_shader_parameter("most", tuning.ice_most)
	_ice_material.set_shader_parameter("far_off", Color(0.035, 0.04, 0.06))
	var sheet := PlaneMesh.new()
	sheet.size = run.map_rect.size + ICE_PAST
	_ice = KitLook.part(sheet, _ice_material, Vector3(run.map_rect.get_center().x, ICE_AT, run.map_rect.get_center().y))
	_ice.visible = false
	add_child(_ice)


func _build_steps() -> void:
	_steps = MultiMesh.new()
	_steps.transform_format = MultiMesh.TRANSFORM_3D
	_steps.use_colors = true
	var spot := PlaneMesh.new()
	spot.size = Vector2(2.0, 2.0)
	_steps.mesh = spot
	_steps.instance_count = STEPS
	_steps.visible_instance_count = 0
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_step.gdshader")
	material.render_priority = 2
	_steps_node = MultiMeshInstance3D.new()
	_steps_node.multimesh = _steps
	_steps_node.material_override = material
	_steps_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steps_node.custom_aabb = _around_the_map(4.0)
	_steps_node.visible = false
	add_child(_steps_node)


func _build_shades() -> void:
	_shades = MultiMesh.new()
	_shades.transform_format = MultiMesh.TRANSFORM_3D
	_shades.use_colors = true
	var spot := PlaneMesh.new()
	spot.size = Vector2(2.0, 2.0)
	_shades.mesh = spot
	_shades.instance_count = STEPS
	_shades.visible_instance_count = 0
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_shade.gdshader")
	# After the outline pass, before the trails.
	material.render_priority = 1
	_shades_node = MultiMeshInstance3D.new()
	_shades_node.multimesh = _shades
	_shades_node.material_override = material
	_shades_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shades_node.custom_aabb = _around_the_map(60.0)
	_shades_node.visible = false
	add_child(_shades_node)


func _build_specks() -> void:
	_specks = GPUParticles3D.new()
	_specks.amount = maxi(roundi(tuning.specks * (land.specks if land else 1.0)), 1)
	_specks.lifetime = tuning.speck_seconds
	_specks.preprocess = tuning.speck_seconds
	_specks.local_coords = false
	# They start upwind, as high as they fall in the time they have.
	var reach: float = tuning.speck_reach
	var wind: Vector3 = land.wind if land else tuning.speck_wind
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(reach, absf(wind.y) * tuning.speck_seconds * 0.5, reach)
	way.emission_shape_offset = Vector3(-wind.x, absf(wind.y), -wind.z) * tuning.speck_seconds * 0.5
	way.direction = wind.normalized()
	way.spread = 8.0
	way.gravity = Vector3.ZERO
	way.initial_velocity_min = wind.length() * 0.7
	way.initial_velocity_max = wind.length() * 1.3
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.6
	way.turbulence_influence_min = 0.03
	way.turbulence_influence_max = 0.08
	way.scale_min = 0.6
	way.scale_max = 1.4
	var comes := Gradient.new()
	comes.offsets = PackedFloat32Array([0.0, 0.2, 0.85, 1.0])
	comes.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = comes
	way.color_ramp = ramp
	_specks.process_material = way
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.06
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_speck.gdshader")
	material.render_priority = 1
	speck.material = material
	_specks.draw_pass_1 = speck
	_specks.visibility_aabb = AABB(Vector3(-60.0, -4.0, -60.0), Vector3(120.0, 30.0, 120.0))
	_specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_specks.visible = false
	add_child(_specks)


## Where everybody treads, from under the ice. Whoever isn't there leaves no steps.
func _show_steps() -> void:
	var count: int = 0
	var him: KitTaln = run.taln()
	var at: Vector3 = KitLook.seen(him)
	# Down here himself, he treads on nothing.
	if at.y < 0.6 and him.visible and him.state != KitTaln.State.UNDER:
		var side := Vector3(cos(him.rotation.y), 0.0, -sin(him.rotation.y)) * 0.3
		count = _step(count, at + side, tuning.step_taln, KitLook.PALETTE.color(&"stoneward_light"))
		count = _step(count, at - side, tuning.step_taln, KitLook.PALETTE.color(&"stoneward_light"))
	for node: Node in run.get_node("Structures").get_children():
		var one := node as KitUnit
		if one and one.global_position.y < 0.6:
			var ours: Color = KitLook.kit_color(&"earth") if one.sort == &"warden" else KitLook.kit_color(&"summon")
			count = _step(count, KitLook.seen(one), tuning.step_ours * maxf(1.0, one.def.radius * 1.6) * one.big, ours)
	var swarm: SwarmServer = run.swarm()
	var foe: Color = KitLook.foe_light()
	var ill: Color = KitLook.kit_color(&"plague")
	for slot: int in swarm.indices_in_radius(at, tuning.step_reach):
		var there: Vector3 = swarm.get_enemy_seen(slot)
		if there.y > 0.6:
			continue
		var type: SwarmType = swarm.get_enemy_type(slot)
		if type and type.id == KitStory.NOT_THERE:
			continue
		var wide: float = tuning.step_foe * (type.radius / 0.42 if type else 1.0)
		count = _step(count, there, wide, ill if swarm.is_enemy_infected(slot) else foe)
	_steps.visible_instance_count = count


## The ground is dark under everybody.
func _show_shades() -> void:
	shaded.clear()
	var him: KitTaln = run.taln()
	var here: Vector3 = KitLook.seen(him)
	if him.visible:
		_shade(here, run.top_of(here), tuning.shade_taln)
	for one: KitUnit in run.units():
		var its: Vector3 = KitLook.seen(one)
		_shade(its, run.top_of(its), one.def.radius * tuning.shade_others * one.big)
	var swarm: SwarmServer = run.swarm()
	for slot: int in swarm.indices_in_radius(him.global_position, tuning.shade_reach):
		var type: SwarmType = swarm.get_enemy_type(slot)
		# That is how he can tell who isn't there (spec v2.18).
		if type and type.id == KitStory.NOT_THERE:
			continue
		# These never leave the ground.
		var there: Vector3 = swarm.get_enemy_seen(slot)
		_shade(there, there.y, (type.radius if type else 0.42) * tuning.shade_others)
	_shades.visible_instance_count = shaded.size()


func _shade(at: Vector3, floor_at: float, wide: float) -> void:
	if shaded.size() >= STEPS or at.y < -0.5:
		return
	var up: float = clampf(1.0 - (at.y - floor_at) / tuning.shade_high, 0.0, 1.0)
	if up <= 0.0:
		return
	# The mesh is a metre each way; a quarter more, so whole squares fit at the edge.
	var size: float = wide * (0.5 + 0.5 * up) * 1.25
	_shades.set_instance_transform(shaded.size(), Transform3D(Basis().scaled(Vector3(size, 1.0, size)), Vector3(at.x, floor_at + SHADE_AT, at.z)))
	_shades.set_instance_color(shaded.size(), Color(1.0, 1.0, 1.0, tuning.shade * up))
	shaded.append(Vector3(at.x, floor_at, at.z))


func _step(index: int, at: Vector3, wide: float, color: Color) -> int:
	if index >= STEPS:
		return index
	_steps.set_instance_transform(index, Transform3D(Basis().scaled(Vector3(wide, 1.0, wide)), Vector3(at.x, ICE_AT - 0.02, at.z)))
	_steps.set_instance_color(index, color * tuning.step_glow)
	return index + 1
