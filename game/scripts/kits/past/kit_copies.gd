class_name KitCopies
extends KitPast
## The Night Before (P2-57): black copies of him that go the other way. He goes
## north and they go south, toward the town. He stands and they stand. He throws
## himself and they leap. Whatever stands in their way holds them back: stones,
## walls, his army. Each answers his kit with something of its own.
##
## They are the swarm's like everybody else, so every kit hurts them as it
## hurts anybody. Here is only where they go and what they answer.

signal came(at: Vector3)
signal answered(kit: StringName, at: Vector3)

const TYPE: SwarmType = preload("res://data/swarm/kits/kit_copy.tres")
const SAME_STEP := 3.0

class Copy:
	var slot: int
	var serial: int
	var at: Vector3
	## Where it is going: as far from where it stands as he is from where he stood.
	var to: Vector3
	var leaping: bool = false
	var cool: float = 0.0

var copies: Array[Copy] = []
var fallen: int = 0
var reached: int = 0

var _next: float = 0.0
var _side: int = 0
var _him: Vector3
var _left_from: Vector3
var _in_air: bool = false


func _init(of: KitRun, there: KitStation) -> void:
	super(of, there)
	name = "KitCopies"


func _ready() -> void:
	_next = station.copy_first
	_him = run.taln().global_position
	run.taln().left_ground.connect(_on_left_ground)
	run.taln().came_down.connect(_on_came_down)
	for kit in run.kits:
		kit.used.connect(_on_used.bind(kit))


func _exit_tree() -> void:
	var him: KitTaln = run.taln()
	if him.left_ground.is_connected(_on_left_ground):
		him.left_ground.disconnect(_on_left_ground)
		him.came_down.disconnect(_on_came_down)


func tick(delta: float) -> void:
	var swarm: SwarmServer = run.swarm()
	for copy: Copy in copies.duplicate():
		if swarm.get_enemy_serial(copy.slot) != copy.serial or swarm.get_enemy_hp(copy.slot) <= 0.0:
			copies.erase(copy)
			fallen += 1
			continue
		copy.at = swarm.get_enemy_position(copy.slot)
		copy.cool -= delta
	_next -= delta
	if _next <= 0.0:
		_next = station.copy_every
		for i in 2 if fallen + reached + copies.size() == 0 else 1:
			if copies.size() < station.copies_most:
				_come()
	var here: Vector3 = run.taln().global_position
	var by: Vector3 = here - _him
	_him = here
	# In the air he is one leap of theirs, and a new body isn't a step at all.
	if _in_air or by.length() > SAME_STEP or not run.taln().is_up():
		by = Vector3.ZERO
	for copy in copies:
		_step(copy, Vector3(by.x, 0.0, -by.z))


func _step(copy: Copy, by: Vector3) -> void:
	var swarm: SwarmServer = run.swarm()
	if copy.leaping:
		if swarm.is_enemy_leaping(copy.slot):
			return
		copy.leaping = false
		copy.to = copy.at
		_strike(copy.at)
	if by != Vector3.ZERO:
		copy.to = run.within_map(run.slide(copy.to, by, TYPE.radius), 1.0)
	var off := Vector3(copy.to.x - copy.at.x, 0.0, copy.to.z - copy.at.z)
	copy.to = copy.at + off.limit_length(station.copy_lead)
	swarm.set_enemy_goal(copy.slot, copy.to if off.length() > 0.25 else copy.at)


## A new one, at the far end, on the side whose turn it is.
func _come() -> void:
	var road: KitRoad = run.layout.roads[_side % run.layout.roads.size()]
	_side += 1
	var at: Vector3 = run.open_near(KitMapLayout.on_ground(road.wave_from_far))
	var swarm: SwarmServer = run.swarm()
	var slot: int = swarm.spawn(TYPE, at, 1.0, 1.0)
	if slot < 0:
		return
	var copy := Copy.new()
	copy.slot = slot
	copy.serial = swarm.get_enemy_serial(slot)
	copy.at = at
	copy.to = at
	copy.cool = station.copy_answers
	copies.append(copy)
	run.fx.ring(at, 3.0, KitLook.foe_crack(), 0.6)
	run.sounds.play(&"roars", at, 0.7, 1.35)
	came.emit(at)


func _on_left_ground(_speed: float) -> void:
	if not _in_air:
		_in_air = true
		_left_from = run.taln().global_position


## However he got off the ground: they make the same way, the other way round.
func _on_came_down(_speed: float, _fall: float) -> void:
	if not _in_air:
		return
	_in_air = false
	_him = run.taln().global_position
	var by: Vector3 = _him - _left_from
	by = Vector3(by.x, 0.0, -by.z).limit_length(station.copy_leap)
	if by.length() < 2.5 or run.over:
		return
	for copy in copies:
		if copy.leaping:
			continue
		var to: Vector3 = run.open_near(run.within_map(copy.at + by, 1.0))
		copy.leaping = true
		run.swarm().leap_enemy(copy.slot, to, station.copy_leap_seconds, station.copy_leap_height)
		run.shots.mark_for(to, station.copy_radius, station.copy_leap_seconds)
		if to.distance_to(_him) < station.copy_range:
			happened.emit(&"past.copy")
	if not copies.is_empty():
		run.sounds.play(&"leaps", copies[0].at)


func _strike(at: Vector3) -> void:
	run.hurt_around(at, station.copy_radius, station.copy_his, station.copy_ours)
	run.fx.ring(at, station.copy_radius, KitLook.foe_crack(), 0.3)
	run.fx.puff(at + Vector3.UP * 0.2, 12, KitLook.PALETTE.color(&"storm"), 7.0)
	run.sounds.play(&"comes_down", at)


## Whatever he does with a kit in his hand, whoever is near does something like it.
func _on_used(_ability: StringName, by_itself: bool, kit: Kit) -> void:
	if by_itself or run.over or kit != run.hand:
		return
	for copy in copies:
		var him: Vector3 = run.taln().global_position
		if copy.cool > 0.0 or copy.leaping or copy.at.distance_to(him) > station.copy_range:
			continue
		copy.cool = station.copy_answers
		answered.emit(kit.id, copy.at)
		var over: Vector3 = copy.at + Vector3.UP * 1.8
		match kit.id:
			&"summon":
				for i in station.copy_calls:
					run.swarm().spawn(run.walker, run.open_near(copy.at + Vector3(i * 1.8 - station.copy_calls * 0.9, 0.0, 1.4)), 1.0, 1.0)
				run.fx.ring(copy.at, 2.2, KitLook.foe_light(), 0.4)
			&"earth":
				# A row of them on the ground, up to where he stands.
				for i in 3:
					_throw(over, copy.at.lerp(him, (i + 1) / 3.0))
			&"plague":
				for i in 3:
					_throw(over, him + Vector3((i - 1) * station.copy_stone_radius * 2.0, 0.0, 0.0))
			_:
				_throw(over, him)


func _throw(from: Vector3, to: Vector3) -> void:
	run.throw_stone(from, Vector3(to.x, 0.0, to.z), station.copy_stone_radius, station.copy_his, station.copy_ours)


func toll_of(type: SwarmType) -> float:
	return station.copy_cost if type == TYPE else 0.0


func got_in(type: SwarmType) -> void:
	if type == TYPE:
		reached += 1
		# It is taken away as if it had fallen.
		fallen -= 1


## The one nearest the town.
func nearest() -> Copy:
	var best: Copy = null
	for copy in copies:
		if best == null or copy.at.distance_to(run.well_at()) < best.at.distance_to(run.well_at()):
			best = copy
	return best


func shown() -> Dictionary:
	var near: Copy = nearest()
	if near == null:
		return {"icon": &"copies", "text": KitText.COPIES_NONE, "share": -1.0, "hot": false}
	var off: float = near.at.distance_to(run.well_at())
	return {"icon": &"copies", "text": KitText.counted(KitText.COPIES_NEAR % [copies.size(), roundi(off)]),
			"share": clampf(1.0 - off / run.map_rect.size.y, 0.0, 1.0), "hot": off < 34.0}


func facts() -> Array[Array]:
	return [[&"copies", KitText.counted(KitText.END_COPIES % [fallen, reached])]]


func draw_on(map: Control, at: Callable) -> void:
	for copy in copies:
		var spot: Vector2 = at.call(copy.at)
		map.draw_rect(Rect2(spot - Vector2.ONE * 4.0, Vector2.ONE * 8.0), KitLook.foe_crack())
		map.draw_rect(Rect2(spot - Vector2.ONE * 2.0, Vector2.ONE * 4.0), KitLook.PALETTE.color(&"storm"))


## Back toward the town: then they go away from it.
func safe_place(from: Vector3) -> Variant:
	var near: Copy = nearest()
	if near == null or near.at.distance_to(run.well_at()) > 30.0 or from.distance_to(run.well_at()) < 14.0:
		return null
	return run.well_at() + Vector3(0.0, 0.0, -9.0)
