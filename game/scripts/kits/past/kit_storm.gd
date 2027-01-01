class_name KitStorm
extends KitPast
## Eleven Years (P2-57): a storm crosses the map from the east, again and
## again. It takes whoever stands in the open, whosever side he is on, and
## leaves whoever stands close behind something on the west of it, under the
## map or in a house. Whoever is in the air when it comes goes with it. After it
## it rains: everything is ready again.

signal came
signal caught(who: StringName, at: Vector3)

enum At { CALM, COMING, OVER, RAIN }

## The wall of dust is drawn this high and starts this far past the map.
const TALL := 46.0
const PAST := 16.0
const LEE_AT := 0.045
## Drops of rain round the eye, and rings where they land.
const DROPS := 900
const RINGS := 260

var state: At = At.CALM
## Seconds left of the state it is in; while it is over the map: where its front is.
var left: float = 0.0
var front: float = 0.0
var storms: int = 0
## Of theirs, over the whole run.
var taken: int = 0

var _lee: Array[Rect2] = []
var _marks: MultiMeshInstance3D
var _wall: MeshInstance3D
var _behind: MeshInstance3D
var _rain_falls: Array[MultiMeshInstance3D] = []
var _rode: bool = false
var _place: KitPlace


func _init(of: KitRun, there: KitStation) -> void:
	super(of, there)
	name = "KitStorm"


func _ready() -> void:
	_place = run.get_node(^"KitPlace")
	left = station.storm_first
	front = _start()
	_wall = _curtain(1.0, 0.0)
	_behind = _curtain(0.8, 7.0)
	_rain_falls = [_drops(DROPS, false), _drops(RINGS, true)]
	_marks = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	many.mesh = flat
	_marks.multimesh = many
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/kit_lee.gdshader")
	look.render_priority = 1
	look.set_shader_parameter("color", KitLook.PALETTE.color(&"honor"))
	_marks.material_override = look
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marks.visible = false
	add_child(_marks)


func _exit_tree() -> void:
	if is_instance_valid(_place):
		_place.show_storm(0.0, 0.0, 0.0, 0.0)


func _curtain(thick: float, behind: float) -> MeshInstance3D:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(run.map_rect.size.y + 160.0, TALL)
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/kit_stormwall.gdshader")
	look.set_shader_parameter("dust", KitLook.PALETTE.color(&"rock"))
	look.set_shader_parameter("dark", KitLook.PALETTE.color(&"storm"))
	look.set_shader_parameter("thick", thick)
	look.render_priority = 2
	var node := KitLook.part(sheet, look, Vector3(behind, TALL * 0.5 - 1.0, run.map_rect.get_center().y), Vector3(0.0, PI * 0.5, 0.0))
	node.visible = false
	add_child(node)
	return node


## The rain itself: the shader has it fall where the storm has been (kit_storm).
func _drops(many: int, lands: bool) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.mesh = QuadMesh.new()
	drops.instance_count = many
	for i in many:
		drops.set_instance_transform(i, Transform3D.IDENTITY)
	node.multimesh = drops
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/kit_rain.gdshader")
	look.set_shader_parameter("color", KitLook.PALETTE.color(&"honor"))
	look.set_shader_parameter("lands", lands)
	look.render_priority = 1
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader puts it round the eye, wherever that is.
	node.custom_aabb = AABB(Vector3(-500.0, -5.0, -500.0), Vector3(1000.0, 60.0, 1000.0))
	node.visible = false
	add_child(node)
	return node


func _start() -> float:
	return run.map_rect.end.x + PAST


func _end() -> float:
	return run.map_rect.position.x - PAST


# --- who is out of it --------------------------------------------------------------

## The ground west of everything that stands there, as far as it keeps the storm off.
func lee() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for one: KitStone in run.get_node(^"Map").get_children():
		var half := Vector2(one.radius, one.radius) if one.radius > 0.0 else Vector2(one.size.x, one.size.z) * 0.5
		out.append(_behind_it(one.global_position, half, one.height))
	for stone in run.all_stones():
		if not stone.is_down:
			out.append(_behind_it(stone.global_position, Vector2.ONE * stone.radius, stone.height))
	for wall in run.earth().walls:
		for block in wall.blocks:
			if is_instance_valid(block):
				out.append(_behind_it(block.global_position, Vector2.ONE * block.body_radius, block.height))
	for tower: Structure in run.structures().of_kind(&"kit_tower"):
		out.append(_behind_it(tower.global_position, Vector2.ONE * tower.body_radius, station.lee_tower))
	var home: Vector3 = run.well_at()
	out.append(Rect2(home.x - station.lee_home, home.z - station.lee_home, station.lee_home * 2.0, station.lee_home * 2.0))
	return out


func _behind_it(at: Vector3, half: Vector2, height: float) -> Rect2:
	var long: float = half.x + height * station.lee
	return Rect2(at.x - long, at.z - half.y - station.lee_side, long, (half.y + station.lee_side) * 2.0)


func is_sheltered(at: Vector3) -> bool:
	var here := Vector2(at.x, at.z)
	return at.y < 1.0 and _lee.any(func(one: Rect2) -> bool: return one.has_point(here))


func safe_place(from: Vector3) -> Variant:
	if state != At.COMING and state != At.OVER:
		return null
	if is_sheltered(from):
		return from
	var best: Variant = null
	for one in _lee:
		var inner: Rect2 = one.grow_individual(0.0, -0.5, -minf(one.size.x * 0.35, 2.5), -0.5)
		var at: Vector2 = Vector2(from.x, from.z).clamp(inner.position, inner.end)
		var there := Vector3(at.x, 0.0, at.y)
		if run.on_map(there, 0.8) and (best == null or from.distance_to(there) < from.distance_to(best)) and not run.is_stone_at(there, 0.5):
			best = there
	return best


# --- the storm ---------------------------------------------------------------------

func tick(delta: float) -> void:
	left -= delta
	match state:
		At.CALM:
			if left <= 0.0:
				_comes()
		At.COMING:
			_lee = lee()
			if left <= 0.0:
				state = At.OVER
				front = _start()
				storms += 1
				_rode = false
				came.emit()
				run.sounds.tell(&"storm")
		At.OVER:
			_lee = lee()
			var was: float = front
			front -= station.storm_pace * delta
			_cross(was, front)
			if front <= _end():
				_rain()
		At.RAIN:
			if left <= 0.0:
				state = At.CALM
				left = station.storm_every


func _comes() -> void:
	state = At.COMING
	left = station.storm_warning
	run.warn(KitText.STORM_COMES)
	happened.emit(&"past.storm")
	run.sounds.tell(&"storm_far")


## It leaves light behind, and everything he has is ready again.
func _rain() -> void:
	state = At.RAIN
	left = station.rain_seconds
	for kit in run.owned_kits():
		kit.cooldowns.clear()
	run.summon().motes += station.rain_motes
	run.earth().stone += station.rain_stone
	run.say(KitText.STORM_OVER)
	happened.emit(&"past.storm_over")


## Everybody it reached in this step.
func _cross(from: float, to: float) -> void:
	var swarm: SwarmServer = run.swarm()
	var theirs: int = 0
	for slot: int in run.everyone():
		var at: Vector3 = swarm.get_enemy_position(slot)
		if at.x > from or at.x <= to or is_sheltered(at):
			continue
		swarm.set_striker(0)
		if swarm.strike(slot, station.storm_theirs, Damage.Type.KINETIC, Vector3.LEFT * station.storm_push):
			theirs += 1
		else:
			swarm.lift_enemy(slot, station.storm_lift)
	if theirs > 0:
		taken += theirs
		caught.emit(&"theirs", Vector3(to, 0.0, 0.0))
	for unit in run.units():
		var at: Vector3 = unit.global_position
		if at.x <= from and at.x > to and not is_sheltered(at):
			unit.take_damage(unit.max_hp * station.storm_ours)
			unit.global_position = run.slide(at, Vector3.LEFT * 2.5, unit.def.radius)
			caught.emit(&"ours", at)
	var him: KitTaln = run.taln()
	var here: Vector3 = him.global_position
	if here.x > from or here.x <= to or not him.in_reach():
		return
	if him.state == KitTaln.State.AIR:
		# It takes him along and doesn't hurt him.
		_rode = true
		him.velocity += Vector3.LEFT * station.storm_carry
		run.pop(KitText.STORM_RIDDEN, here + Vector3.UP * 2.0)
		caught.emit(&"rode", here)
	elif not is_sheltered(here):
		him.health.damage(station.storm_his, Damage.Type.KINETIC)
		him.launch(Vector3(-station.storm_push, station.storm_lift, 0.0))
		run.shake(0.8)
		caught.emit(&"taln", here)


# --- how it looks ------------------------------------------------------------------

func _process(_delta: float) -> void:
	var over: bool = state == At.OVER
	var coming: float = clampf(1.0 - left / station.storm_warning, 0.0, 1.0) if state == At.COMING else 1.0 if over else 0.0
	var wet: float = clampf(left / 3.0, 0.0, 1.0) if state == At.RAIN else 1.0 if over else 0.0
	_place.show_storm(front, 1.0 if over else 0.0, wet, coming)
	_wall.visible = over
	_behind.visible = over
	for one in _rain_falls:
		one.visible = over or state == At.RAIN
	_wall.position.x = front
	_behind.position.x = front + 7.0
	_marks.visible = state == At.COMING or over
	if _marks.visible:
		var many: MultiMesh = _marks.multimesh
		if many.instance_count != _lee.size():
			many.instance_count = _lee.size()
		for i in _lee.size():
			var one: Rect2 = _lee[i].intersection(run.map_rect)
			var middle: Vector2 = one.get_center()
			many.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(maxf(one.size.x, 0.01), 1.0, maxf(one.size.y, 0.01))), Vector3(middle.x, LEE_AT + 0.002 * (i % 7), middle.y)))
	if over and absf(front - run.taln().global_position.x) < 14.0:
		run.shake(0.12)


func shown() -> Dictionary:
	match state:
		At.COMING:
			return {"icon": &"storm", "text": KitText.STORM_IN % ceili(left), "share": left / station.storm_warning, "hot": true}
		At.OVER:
			return {"icon": &"storm", "text": KitText.STORM_NOW, "share": -1.0, "hot": true}
		At.RAIN:
			return {"icon": &"storm", "text": KitText.STORM_RAIN, "share": left / station.rain_seconds, "hot": false}
	return {"icon": &"storm", "text": KitText.STORM_NEXT, "share": 1.0 - left / maxf(station.storm_every, 0.01), "hot": false}


func facts() -> Array[Array]:
	return [[&"storm", KitText.counted(KitText.END_STORMS % [storms, taken])]]


func draw_on(map: Control, at: Callable) -> void:
	if state != At.COMING and state != At.OVER:
		return
	for one in _lee:
		var inside: Rect2 = one.intersection(run.map_rect)
		var corner: Vector2 = at.call(Vector3(inside.position.x, 0.0, inside.position.y))
		map.draw_rect(Rect2(corner, (at.call(Vector3(inside.end.x, 0.0, inside.end.y)) as Vector2) - corner), Color(KitLook.PALETTE.color(&"honor"), 0.4))
	if state == At.OVER and run.map_rect.has_point(Vector2(front, run.map_rect.get_center().y)):
		var top: Vector2 = at.call(Vector3(front, 0.0, run.map_rect.position.y))
		map.draw_line(top, at.call(Vector3(front, 0.0, run.map_rect.end.y)), KitLook.PALETTE.color(&"day_low"), 3.0)
