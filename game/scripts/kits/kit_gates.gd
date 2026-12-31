class_name KitGates
extends Node3D
## The wall with several ways through on a four-kit map that has one
## (KitMapLayout.gates, P2-51, spec v1.66): one of them is always shut by a
## stone of theirs, and which one changes with the waves. Violet teeth on the
## ground say where it comes up next. The breaker and the Well's guards go
## through one that is open. The run makes it itself, so it is in no scene.

signal shut(index: int)

var run: KitRun
var tuning: KitStoryTuning = preload("res://data/tuning/kits/kit_story_tuning.tres")
var layout: KitMapLayout
## Which is shut now, and which will be next (-1: none on its way).
var now: int = -1
var next: int = -1

var _stone: KitStone
var _mark: MeshInstance3D
var _left: float = 0.0
var _up: float = 0.0


func set_up(of: KitRun) -> void:
	run = of
	layout = run.layout
	_mark = KitLook.ring(0.9, KitLook.foe_light(), 0.9)
	(_mark.material_override as ShaderMaterial).set_shader_parameter("teeth", 0.4)
	_mark.visible = false
	add_child(_mark)
	_mark.scale = Vector3(layout.gate_size.x * 0.5, 1.0, layout.gate_size.x * 0.5)
	run.wave_sent.connect(_on_wave_sent)


## Back to a run's start: one is shut before he gets there.
func reset() -> void:
	next = -1
	_mark.visible = false
	_put(run.rng.randi() % layout.gates.size())
	_up = tuning.gate_rise
	_show()


func tick(delta: float) -> void:
	if next >= 0:
		_left -= delta
		if _left <= 0.0:
			var to: int = next
			next = -1
			_mark.visible = false
			_clear(KitMapLayout.on_ground(layout.gates[to]))
			_put(to)
			run.sounds.play(&"gate", _stone.global_position)
			run.shake(clampf(0.7 - _stone.global_position.distance_to(run.taln().global_position) / 50.0, 0.0, 0.5))
	if _up < tuning.gate_rise:
		_up = minf(_up + delta, tuning.gate_rise)
		_show()


func _on_wave_sent(index: int) -> void:
	if index <= 1 or (index - 1) % tuning.gate_waves != 0:
		return
	next = (now + 1 + run.rng.randi() % (layout.gates.size() - 1)) % layout.gates.size()
	_left = tuning.gate_warning
	_mark.position = KitMapLayout.on_ground(layout.gates[next]) + Vector3.UP * 0.05
	_mark.visible = true


## Nobody is walled in: whoever stands there is thrown out toward the Well.
func _clear(at: Vector3) -> void:
	var half: Vector2 = layout.gate_size * 0.5
	run.swarm().set_striker(0)
	for slot: int in run.swarm().indices_in_radius(at, half.length() + 0.5):
		var there: Vector3 = run.swarm().get_enemy_position(slot)
		if absf(there.x - at.x) < half.x + 0.5 and absf(there.z - at.z) < half.y + 0.5:
			run.swarm().move_enemy(slot, Vector3(0.0, 0.0, half.y + 0.8 - (there.z - at.z)))
	var me: Vector3 = run.taln().global_position
	if absf(me.x - at.x) < half.x + 0.6 and absf(me.z - at.z) < half.y + 0.6 and me.y < tuning.gate_height and run.taln().in_reach():
		var out: float = 1.0 if me.z >= at.z else -1.0
		run.taln().global_position = Vector3(me.x, 0.05, at.z + out * (half.y + 0.7))
		run.taln().launch(Vector3(0.0, tuning.gate_push * 0.6, out * tuning.gate_push))
	for unit in run.units_near(at, half.length()):
		if absf(unit.global_position.z - at.z) < half.y + 0.5:
			unit.global_position.z = at.z + half.y + 0.8
	for block in run.blocks_near(at, half.length()):
		block.take_damage(9999.0)


func _put(index: int) -> void:
	now = index
	var old: KitStone = _stone
	_stone = KitStone.new()
	_stone.name = "Gate"
	_stone.size = Vector3(layout.gate_size.x, 0.0, layout.gate_size.y)
	_stone.height = tuning.gate_height
	_stone.look = KitLook.stone(KitLook.PALETTE.color(&"void_dark"), KitLook.foe_light(), 0.8)
	add_child(_stone)
	_stone.position = KitMapLayout.on_ground(layout.gates[index])
	if old:
		if run.chunks:
			run.chunks.sink(old._body, tuning.gate_height)
		old.queue_free()
		_rebuild.call_deferred(old.position)
	_rebuild.call_deferred(_stone.position)
	_up = 0.0
	_show()
	_open_the_road()
	shut.emit(index)


func _rebuild(at: Vector3) -> void:
	var ground: StationGround = run.get_node(^"StationGround")
	var here: Vector3 = at - ground.global_position
	ground.rebuild_region(Rect2(here.x - layout.gate_size.x * 0.5 - 1.0, here.z - layout.gate_size.y * 0.5 - 1.0,
			layout.gate_size.x + 2.0, layout.gate_size.y + 2.0))


## Only what is drawn comes up; it is in the way at once.
func _show() -> void:
	_stone.show_risen(_up / tuning.gate_rise)


## Whoever walks the road by its places goes through the nearest one that is open.
func _open_the_road() -> void:
	var road: KitRoad = layout.roads[0]
	var open: Array = range(layout.gates.size()).filter(func(i: int) -> bool: return i != now)
	var way: Vector2 = layout.gates[open[run.rng.randi() % open.size()]]
	for i in layout.gate_points:
		road.points[i] = Vector2(way.x, road.points[i].y)


## Whether somebody can walk through here now.
func is_open(index: int) -> bool:
	return index != now
