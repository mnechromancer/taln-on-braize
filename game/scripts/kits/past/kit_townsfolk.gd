class_name KitTownsfolk
extends Node3D
## Who lives in the town on Roshar (P2-75, spec v1.89): they go about between
## their doors, the street and the field before the gate, stand and talk, and
## pull up weeds. With enemies near or a storm on its way they run in, and come
## out again when it has been quiet for a while. There are fewer the more of the
## town is gone. It only shows.

enum Does { STANDS, GOES, IS_IN }

const MANY := 22
## Where one can walk: the street behind the wall, the field before it, and the gate between them.
const STREET := Rect2(-9.0, -0.6, 18.0, 3.2)
const FIELD := Rect2(-10.0, -8.4, 20.0, 4.0)
const GATE_IN := Vector3(0.0, 0.0, -0.9)
const GATE_OUT := Vector3(0.0, 0.0, -4.0)
const PACE := 1.25
const HURRY := 4.2
## Enemies this near drive them in, and it has to be quiet this long before they come out.
const FEARS := 26.0
const QUIET := 5.0
const LOOK_EVERY := 0.25


class One:
	var at: Vector3
	var to: Vector3
	var door: Vector3
	var does: Does = Does.STANDS
	var left: float = 0.0
	var turned: float = 0.0
	var works: bool = false


var run: KitRun
var people: KitPeople
var all: Array[One] = []
var is_afraid: bool = false

var _quiet: float = 0.0
var _look_left: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(of: KitRun, doors: Array[Vector3]) -> void:
	name = "KitTownsfolk"
	run = of
	_rng.seed = 75
	for i in MANY:
		var one := One.new()
		one.door = doors[i % doors.size()]
		one.at = _somewhere(i % 3 == 0)
		one.to = one.at
		one.turned = _rng.randf() * TAU
		one.left = _rng.randf() * 8.0
		all.append(one)


## How many of them there still are.
func how_many() -> int:
	return ceili(MANY * clampf(run.well_health / maxf(run.tuning.well_health, 1.0), 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if people == null:
		# The houses are there before the run has read its figures.
		people = KitPeople.crowd(run.figures, MANY, [&"robe", &"coat", &"child", &"robe", &"old", &"load", &"coat", &"child"] as Array[StringName])
		add_child(people)
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_EVERY
		if _is_danger():
			is_afraid = true
			_quiet = 0.0
		else:
			_quiet += LOOK_EVERY
			if _quiet > QUIET:
				is_afraid = false
	var many: int = how_many()
	for i in MANY:
		var one: One = all[i]
		if i >= many or one.does == Does.IS_IN and not _comes_out(one, delta):
			people.leaves(i)
			continue
		_go_on(one, delta)
		var works: bool = one.works and one.does == Does.STANDS
		people.stands(i, one.at, one.turned, KitPeople.Doing.PICKS if works else (KitPeople.Doing.RUNS if is_afraid else KitPeople.Doing.BY_ITSELF))


func _is_danger() -> bool:
	var storm := run.story.past as KitStorm
	if storm and storm.state != KitStorm.At.CALM:
		return true
	return run.swarm().query_count_in_radius(global_position, FEARS) > 0


func _comes_out(one: One, delta: float) -> bool:
	if is_afraid:
		return false
	one.left -= delta
	if one.left > 0.0:
		return false
	one.does = Does.GOES
	one.to = _somewhere(_rng.randf() < 0.4)
	return true


func _go_on(one: One, delta: float) -> void:
	if is_afraid:
		one.does = Does.GOES
		one.to = one.door
	if one.does == Does.STANDS:
		one.left -= delta
		if one.left <= 0.0:
			one.does = Does.GOES
			# Home now and then.
			one.to = one.door if _rng.randf() < 0.2 else _somewhere(_rng.randf() < 0.4)
		return
	var next: Vector3 = one.to
	if (one.at.z < -2.3) != (one.to.z < -2.3):
		# Through the gate.
		var near: Vector3 = GATE_OUT if one.at.z < -2.3 else GATE_IN
		next = near if absf(one.at.x) > 1.2 else (GATE_IN if one.at.z < -2.3 else GATE_OUT)
	var way: Vector3 = next - one.at
	if way.length() > 0.05:
		one.turned = rotate_toward(one.turned, atan2(-way.x, -way.z), 9.0 * delta)
	one.at = one.at.move_toward(next, (HURRY if is_afraid else PACE) * delta)
	if one.at.distance_to(one.to) < 0.06:
		if one.to == one.door:
			one.does = Does.IS_IN
			one.left = _rng.randf_range(1.0, 9.0)
		else:
			one.does = Does.STANDS
			one.left = _rng.randf_range(3.0, 11.0)
			one.works = one.at.z < -2.3 and _rng.randf() < 0.7


func _somewhere(outside: bool) -> Vector3:
	var at: Rect2 = FIELD if outside else STREET
	return Vector3(_rng.randf_range(at.position.x, at.end.x), 0.0, _rng.randf_range(at.position.y, at.end.y))
