class_name KitTaught
extends Node3D
## What stands at a place on Roshar for each lesson people know there (P2-174, spec v2.85):
## a forge, a cloth over beds, hatches, tablets, fires on poles along the roads. Nothing of it
## is in anybody's way. The fires are more than a look: once somebody has seen a Fused, those
## along the road it comes down are lit, the farthest first.

const MODELS: PackedScene = preload("res://art/models/kit_lessons.glb")
const TUNING: KitCycleTuning = KitCycle.TUNING
const GLOWS: Array[StringName] = [&"Les_Coal", &"Les_Flame"]
## What a lesson puts up, for each level of it.
const PIECES: Dictionary[StringName, Array] = {
	&"bronze": [&"Forge", &"Rack"],
	&"surgeons": [&"Awning", &"Awning"],
	&"cellars": [&"Cellar", &"Cellar"],
	&"letters": [&"Tablets", &"Tablets2"],
}
## Where they stand at each place, from what he guards there (x, z; -Z is where they come from and what they look toward), and how far each is turned (degrees).
const STANDS: Dictionary[StringName, Dictionary] = {
	&"eleven": {
		&"bronze": [Vector3(-7.4, -5.8, 20.0), Vector3(-10.8, -5.4, 8.0)],
		&"surgeons": [Vector3(-4.6, -10.6, 24.0), Vector3(-9.4, -10.0, 30.0)],
		&"cellars": [Vector3(-4.6, 0.8, 0.0), Vector3(4.8, 1.0, 0.0)],
		&"letters": [Vector3(5.4, -6.4, -2.0), Vector3(9.2, -6.4, -14.0)],
	},
	&"lake": {
		&"bronze": [Vector3(-8.0, -6.2, 20.0), Vector3(-11.6, -6.0, 6.0)],
		&"surgeons": [Vector3(-4.0, -6.6, 16.0), Vector3(9.6, -6.4, -14.0)],
		&"cellars": [Vector3(-1.2, 2.8, 0.0), Vector3(3.6, 2.0, -10.0)],
		&"letters": [Vector3(4.6, -6.4, 0.0), Vector3(13.2, -6.4, -16.0)],
	},
	&"pass": {
		&"bronze": [Vector3(-6.6, -8.6, 20.0), Vector3(-10.2, -7.8, 14.0)],
		&"surgeons": [Vector3(-9.2, -2.6, 16.0), Vector3(-11.6, 2.6, 20.0)],
		&"cellars": [Vector3(-2.6, -13.0, 10.0), Vector3(7.4, -4.0, 0.0)],
		&"letters": [Vector3(5.4, -9.6, 0.0), Vector3(9.4, -9.0, -14.0)],
	},
	&"night": {
		&"bronze": [Vector3(-7.4, -5.8, 20.0), Vector3(-10.8, -5.4, 8.0)],
		&"surgeons": [Vector3(-4.6, -10.6, 24.0), Vector3(-9.4, -10.0, 30.0)],
		&"cellars": [Vector3(4.6, 0.8, 0.0), Vector3(-4.8, 1.0, 0.0)],
		&"letters": [Vector3(5.4, -6.4, -2.0), Vector3(9.2, -6.4, -14.0)],
	},
	&"ferry": {
		&"bronze": [Vector3(-7.4, -4.6, 20.0), Vector3(-10.8, -4.0, 8.0)],
		&"surgeons": [Vector3(-4.6, -9.6, 24.0), Vector3(-9.6, -9.0, 30.0)],
		&"cellars": [Vector3(1.6, -1.6, -8.0), Vector3(-13.4, 1.4, 0.0)],
		&"letters": [Vector3(5.6, -5.0, 0.0), Vector3(9.4, -5.4, -14.0)],
	},
}
## Seconds a new piece takes to come up.
const COMES_UP := 0.45

var run: KitRun
var cycle: KitCycle
## The fires along each road, the nearest first: [node, flame].
var fires: Array[Array] = []

var _model: Node3D
var _there: Dictionary[StringName, int] = {}
var _new: Array[Node3D] = []
var _new_for: float = 0.0
var _clock: float = 0.0
## Which road's fires are lit, or -1, and for how long already.
var _lit: int = -1
var _lit_for: float = 0.0
var _looks: Dictionary[StringName, ShaderMaterial] = {}


func _init(of: KitCycle) -> void:
	name = "KitTaught"
	cycle = of
	run = of.run
	_model = MODELS.instantiate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_model):
		_model.free()


## Whatever they know now that isn't there yet. at_once: it was there before he came.
func set_out(at_once: bool) -> void:
	for child: Node3D in _new:
		child.scale = Vector3.ONE
	_new.clear()
	_new_for = 0.0
	var stands: Dictionary = STANDS.get(TUNING.places[cycle.state.at], {})
	for lesson in PIECES:
		for i in range(_there.get(lesson, 0), mini(cycle.level(lesson), (stands.get(lesson, []) as Array).size())):
			var at: Vector3 = stands[lesson][i]
			_put(PIECES[lesson][i], run.well_at() + Vector3(at.x, 0.0, at.y), deg_to_rad(at.z) + PI, at_once)
		_there[lesson] = cycle.level(lesson)
	_set_fires(at_once)


func _set_fires(at_once: bool) -> void:
	var many: int = KitCycle.of_level(TUNING.fires, cycle.level(&"signals"), 0)
	var had: int = 0 if fires.is_empty() else fires[0].size()
	fires.resize(run.layout.roads.size())
	for road in fires.size():
		for i in range(fires[road].size(), many):
			var at: Variant = cycle._along(run.layout.roads[road].points, TUNING.fire_from + i * TUNING.fire_apart)
			if at == null:
				break
			var beside: Vector3 = (at[0] as Vector3) + Vector3.RIGHT.rotated(Vector3.UP, at[1]) * TUNING.fire_beside
			if run.is_shut_at(beside):
				beside = (at[0] as Vector3) - Vector3.RIGHT.rotated(Vector3.UP, at[1]) * TUNING.fire_beside
			var other: MeshInstance3D = _flame_at(beside)
			if other:
				# Two roads go the same way there.
				fires[road].append(other)
				continue
			var fire: Node3D = _put(&"Fire", beside, i * 1.3, at_once)
			var flame: MeshInstance3D = _piece(&"Flame")
			flame.visible = false
			fire.add_child(flame)
			fires[road].append(flame)
	if many > had and not at_once:
		# They try them.
		light(0, TUNING.fires_try)


func _flame_at(at: Vector3) -> MeshInstance3D:
	for road in fires:
		for flame: MeshInstance3D in road:
			if (flame.get_parent() as Node3D).position.distance_to(at) < 3.0:
				return flame
	return null


func _put(piece: StringName, at: Vector3, turned: float, at_once: bool) -> Node3D:
	var node: MeshInstance3D = _piece(piece)
	add_child(node)
	node.position = Vector3(at.x, 0.0, at.z)
	node.rotation.y = turned
	if not at_once:
		node.scale = Vector3(1.0, 0.01, 1.0)
		_new.append(node)
	return node


func _piece(called: StringName) -> MeshInstance3D:
	var from := _model.find_child(called, true, false) as MeshInstance3D
	var out := MeshInstance3D.new()
	out.mesh = from.mesh
	out.position = from.position
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in out.mesh.get_surface_count():
		var own := out.mesh.surface_get_material(i) as BaseMaterial3D
		out.set_surface_override_material(i, _look_of(own))
	return out


func _look_of(own: BaseMaterial3D) -> ShaderMaterial:
	var called := StringName(own.resource_name)
	if not _looks.has(called):
		var look: ShaderMaterial = KitLook.glow(own.albedo_color.lerp(KitLook.elite_gold(), 0.6 if called == &"Les_Flame" else 0.0), own.albedo_color) if called in GLOWS else KitLook.stone(own.albedo_color, own.albedo_color.lightened(0.12))
		if called not in GLOWS:
			look.set_shader_parameter("shaded", false)
			look.set_shader_parameter("eye_room", KitLook.sides.eye_room)
			look.set_shader_parameter("him_room", 0.0)
		_looks[called] = look
	return _looks[called]


# --- the fires ----------------------------------------------------------------------

## One of theirs comes down that road: the farthest fire first, then the next. For at least so long.
func light(road: int, least: float = TUNING.fires_least) -> void:
	if road >= fires.size() or fires[road].is_empty():
		return
	_lit = road
	_lit_for = 0.0
	_least = least


var _least: float = 0.0


## Those that burn now.
func burning() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if _lit >= 0:
		for flame: MeshInstance3D in fires[_lit]:
			if flame.visible:
				out.append(flame)
	return out


func lit(road: int) -> int:
	return fires[road].filter(func(flame: MeshInstance3D) -> bool: return flame.visible).size() if road < fires.size() else 0


func _process(delta: float) -> void:
	_clock += delta
	if not _new.is_empty():
		_new_for += delta
		var share: float = minf(1.0, _new_for / COMES_UP)
		for node in _new:
			# Up, a little over, and back.
			node.scale = Vector3.ONE * maxf(0.01, 1.0 - pow(1.0 - share, 3.0) * cos(share * 5.0))
		if share >= 1.0:
			_new.clear()
	if _lit >= 0:
		_lit_for += delta
		if _lit_for > _least and run.fused.ones.is_empty():
			_lit = -1
	var on: Array = fires[_lit] if _lit >= 0 else []
	for road in fires:
		for flame: MeshInstance3D in road:
			if flame not in on:
				flame.visible = false
	for i in on.size():
		var flame: MeshInstance3D = on[i]
		if _lit_for < (on.size() - 1 - i) * TUNING.fire_next:
			flame.visible = false
			continue
		if not flame.visible:
			run.sounds.play(&"light_back", flame.global_position)
		flame.visible = true
		var beat: float = floorf(_clock * 9.0) + i * 3.0
		flame.scale = Vector3(1.0 + 0.12 * sin(beat * 2.3), 1.0 + 0.22 * sin(beat * 1.7), 1.0 + 0.12 * sin(beat * 3.1)) * TUNING.fire_big
		flame.rotation.y = beat
