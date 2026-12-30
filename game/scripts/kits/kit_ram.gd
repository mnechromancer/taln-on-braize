class_name KitRam
extends KitClast
## The body of the Thunderclast that runs (P2-85, spec v1.99): fallen columns
## that got up as a bundle, on four short legs. Shut, it lies on its belly like
## any heap of them. It scrapes the ground before it runs, and where it ends up it
## stands with its front in the ground and pulls. Only how it looks: what it does
## is KitCharge's.

const RAM_BODY: PackedScene = preload("res://art/models/kit_ram.glb")
const RAM_TUNING: KitRamTuning = preload("res://data/tuning/kits/kit_ram_tuning.tres")
## Its legs, and where each is in a cycle: walking, and running.
const LEGS: Array[StringName] = [&"FR", &"FL", &"BR", &"BL"]
const WALKS_AT: Array[float] = [0.0, 0.5, 0.56, 0.06]
const RUNS_AT: Array[float] = [0.0, 0.14, 0.52, 0.64]

## Which way it is to face.
var face := Vector3.BACK
## Its front is in the ground, 0 to 1, and it has nearly got it out.
var stuck: float = 0.0
var pulls: bool = false

var _in_it: float = 0.0
var _pace: float = 0.0
var _along: float = 0.0
var _hit: float = 9.0
var _stroke: int = 0


func _model() -> PackedScene:
	return RAM_BODY


func set_up(of_it: KitClastTuning) -> void:
	super.set_up(of_it)
	scale = Vector3.ONE * _own().big
	_wisps.position = Vector3(0.0, 1.6, -1.0)
	_heart.position = Vector3(0.0, 0.4, 3.2)


func _own() -> KitRamTuning:
	return tuning as KitRamTuning


func reset(shut: bool) -> void:
	super.reset(shut)
	scale = Vector3.ONE * _own().big
	stuck = 0.0
	pulls = false
	_in_it = 0.0
	_pace = 0.0
	face = Vector3.BACK
	position = Vector3.ZERO


## Where its columns end.
func hand() -> Vector3:
	return global_transform * Vector3(0.0, 4.6, 5.4)


## Whether its foot has begun another scrape since this was asked.
func scraped() -> bool:
	var stroke: int = floori(_clock * _own().scrapes)
	var is_new: bool = stroke != _stroke
	_stroke = stroke
	return is_new


func winds_for_well(much: float) -> void:
	stuck = 0.0
	wind_up(much)


## Front first, and it stays in there until it draws back again.
func strikes_well() -> void:
	_wind = 0.0
	stuck = 1.0
	ran_in()


## It has run into something, or its front into the ground.
func ran_in() -> void:
	_hit = 0.0


func _pose(delta: float) -> void:
	var own: KitRamTuning = _own()
	# It is faster than a tick is long: between two of them it goes on.
	var stands: Node3D = get_parent().get_parent() as Node3D
	position = stands.get_global_transform_interpolated().origin - stands.global_position if stands else Vector3.ZERO
	var here: Vector3 = global_position
	if not _placed:
		_placed = true
		_was_at = here
		_turned = atan2(face.x, face.z)
	var went: Vector3 = here - _was_at
	_was_at = here
	if went.length() > 8.0:
		# It was put there.
		went = Vector3.ZERO
	_pace = lerpf(_pace, Vector2(went.x, went.z).length() / maxf(delta, 0.0001), minf(1.0, delta * 12.0))
	_turned = rotate_toward(_turned, atan2(face.x, face.z), own.turns * delta)
	basis = Basis(Vector3.UP, _turned).scaled(Vector3.ONE * own.big)
	var runs: float = smoothstep(own.runs_from, own.runs_from * 2.0, _pace)
	_along = fposmod(_along + went.dot(global_basis.z.normalized()) / own.big / lerpf(own.walk_cycle, own.run_cycle, runs), 1.0)
	_in_it = move_toward(_in_it, stuck, delta * (7.0 if stuck > _in_it else 2.2))
	_hit += delta
	var down: float = smoothstep(0.0, 1.0, kneels)
	var up: float = 1.0 - down
	var breath: float = sin(_clock * (1.1 if is_up else 0.5))
	var wind: float = smoothstep(0.0, 1.0, _wind) * (1.0 - runs)
	var tug: float = sin(_clock * 19.0) * own.stuck_pulls * _in_it * (1.0 if pulls else 0.25) + sin(_clock * 27.0) * own.bucks_far * bucks
	var jolt: float = exp(-_hit * 7.0) * sin(_hit * 34.0) * 0.16
	var rock: float = sin(_along * TAU) * own.run_rocks * runs
	var hips: MeshInstance3D = parts[&"Hips"]
	hips.position = rest[&"Hips"] + Vector3(0.0,
			-own.kneel_down * down + breath * 0.05 - own.run_low * runs + absf(sin(_along * TAU)) * 0.35 * runs - own.stuck_down * _in_it * 0.4 - _recoil * 0.12,
			-own.wind_back * wind - _recoil * 0.2 + 0.5 * _in_it)
	# Front down is above 0.
	var tips: float = own.stuck_tips * _in_it + own.wind_down * wind + own.run_down * runs + tug + jolt
	hips.basis = Basis.from_euler(Vector3(tips * 0.75 + rock, tug * 0.8, sin(_along * TAU) * 0.03 * (1.0 - runs) * minf(1.0, _pace)))
	var chest: MeshInstance3D = parts[&"Chest"]
	var want := 0.0
	if after != null and is_up and _in_it <= 0.0 and runs <= 0.0:
		var to: Vector3 = to_local(after as Vector3)
		want = clampf(atan2(to.x, to.z), -0.9, 0.9)
	_look.x = lerpf(_look.x, want, minf(1.0, delta * 2.5))
	chest.basis = Basis.from_euler(Vector3(tips * 0.35 - rock * 0.7 + breath * 0.012 - _recoil * 0.12, _look.x * 0.16 * up, 0.0))
	var head: MeshInstance3D = parts[&"Head"]
	head.basis = Basis.from_euler(Vector3(0.1 * down + breath * 0.03 * up - 0.12 * runs + 0.2 * _in_it - _recoil * 0.25, _look.x * 0.5 * up, 0.0))
	for i in 4:
		_foot(i, down, runs, wind)


func _foot(i: int, down: float, runs: float, wind: float) -> void:
	var own: KitRamTuning = _own()
	var leg: StringName = LEGS[i]
	var home: Vector3 = _rest_of(StringName("Foot%s" % leg))
	var side: float = -1.0 if i % 2 == 0 else 1.0
	var is_front: bool = i < 2
	var part_of: float = fposmod(_along + lerpf(WALKS_AT[i], RUNS_AT[i], runs), 1.0)
	var far: float = lerpf(own.walk_cycle * 0.25, own.run_cycle * 0.19, runs) * clampf(_pace / 0.8, 0.0, 1.0)
	var to: Vector3 = home
	if part_of < 0.5:
		# It stands, and the body goes over it.
		to.z += far * (1.0 - part_of * 4.0)
	else:
		var over: float = (part_of - 0.5) * 2.0
		to.z += far * (smoothstep(0.0, 1.0, over) * 2.0 - 1.0)
		to.y += sin(over * PI) * lerpf(own.step_high * 0.7, own.run_high, runs) * clampf(_pace / 0.8, 0.0, 1.0)
	# Folded beside it while it lies there.
	to += Vector3(side * 0.9, 0.0, 0.5 if is_front else -0.4) * down
	if i == 0 and wind > 0.0:
		# One front foot scrapes.
		var stroke: float = fposmod(_clock * own.scrapes, 1.0)
		to.z += wind * (lerpf(1.1, -1.0, stroke / 0.6) if stroke < 0.6 else lerpf(-1.0, 1.1, (stroke - 0.6) / 0.4))
		to.y += wind * (0.0 if stroke < 0.6 else sin((stroke - 0.6) / 0.4 * PI) * 0.9)
	if is_front:
		to.z += 0.5 * _in_it
	var hips: Transform3D = parts[&"Hips"].transform
	var hangs: Transform3D = hips * parts[&"Chest"].transform if is_front else hips
	# The front knees go back, the hind ones forward, all of them out.
	_bend(leg, hangs, to, Vector3(side * (0.55 + 0.9 * down), 0.0, -0.8 if is_front else 0.9))
