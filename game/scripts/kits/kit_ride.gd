class_name KitRide
extends RefCounted
## Up on a Thunderclast that walks (P2-146, spec v2.60). He comes down on it, or
## comes up through it from under the map, which every kit can. It carries him,
## whatever hurts it hurts it more, and what it does goes where he looks: the
## first one's stones, the way the second one runs. After a few seconds it shakes
## and throws him off, high enough to come down on it again. The one from below
## has a way of its own to be broken open (KitGrip), so nobody gets up on that.
##
## The run makes it and ticks it once the Thunderclast has gone where it goes.
## Numbers are in kit_ride_tuning.tres.

signal got_on
## It is about to throw him off.
signal shakes
## He is off it, and whether it threw him.
signal got_off(thrown: bool)

static var tuning: KitRideTuning = preload("res://data/tuning/kits/kit_ride_tuning.tres")

var is_on: bool = false
## Seconds until it throws him off.
var left: float = 0.0
## How often he was up there in this run, and for how long.
var rides: int = 0
var seconds: float = 0.0

var _run: KitRun
var _was: Vector3 = Vector3.ZERO
var _shakes: bool = false


func _init(of: KitRun) -> void:
	_run = of
	_run.taln().rose.connect(_on_rose)
	_run.habit_ended.connect(_on_ran_in)


func reset() -> void:
	is_on = false
	_shakes = false
	left = 0.0
	rides = 0
	seconds = 0.0


## Whether there is one to get up on now.
func is_there() -> bool:
	var it: KitFoeStone = _run.breaker
	return tuning.on and _run.breaker_walks and not it.is_down and not it.is_under and not _run.over and not (_run.habit is KitGrip)


func tick(delta: float) -> void:
	var it: KitFoeStone = _run.breaker
	var him: KitTaln = _run.taln()
	var at: Vector3 = it.global_position
	it.ridden = 1.0
	if not is_there():
		_let_go(false)
		return
	if not is_on:
		_was = at
		if him.state == KitTaln.State.GROUND and _is_over(him.global_position):
			_get_on()
		return
	if him.state != KitTaln.State.GROUND:
		_let_go(false)
		return
	it.ridden = tuning.takes
	var there: Vector3 = him.global_position + (at - _was)
	_was = at
	var off: Vector3 = Vector3(there.x - at.x, 0.0, there.z - at.z).limit_length(it.radius - tuning.edge)
	him.global_position = Vector3(at.x + off.x, maxf(there.y, at.y + it.tall()), at.z + off.z)
	seconds += delta
	left -= delta
	if left <= tuning.shakes:
		if not _shakes:
			_shakes = true
			_run.sounds.play(&"roars", at, 0.8, 1.2)
			shakes.emit()
		it.clast.bucks = 1.0 - maxf(left, 0.0) / tuning.shakes
		_run.shake(0.9 * delta)
	if left <= 0.0:
		_throw(_out(him.global_position, at) * tuning.throws_out + Vector3.UP * tuning.throws_up)


func _is_over(at: Vector3) -> bool:
	var it: KitFoeStone = _run.breaker
	return at.y > it.global_position.y + it.tall() - 0.6 and Vector2(at.x - it.global_position.x, at.z - it.global_position.z).length() < it.radius + 0.4


func _get_on() -> void:
	is_on = true
	_shakes = false
	left = tuning.holds
	rides += 1
	_run.breaker.ridden = tuning.takes
	_run.taln().velocity = Vector3.ZERO
	_run.shake(0.25)
	if not _run.strikes_well:
		_run.hurry_breaker(tuning.hurries)
	got_on.emit()


func _let_go(thrown: bool) -> void:
	if not is_on:
		return
	is_on = false
	_run.breaker.ridden = 1.0
	got_off.emit(thrown)


func _throw(how: Vector3) -> void:
	var him: KitTaln = _run.taln()
	_let_go(true)
	# In the air as Meteor he can come down with all of it.
	if _run.meteor().owned:
		_run.meteor().came_off(how)
	else:
		him.launch(how)
	him.keep_safe(0.6)
	_run.sounds.play(&"throw", him.global_position)
	_run.fx.puff(him.global_position, 14, KitLook.PALETTE.color(&"bone"), 7.0, 0.26)


## He came up from under the map, from there: through it, and onto it.
func _on_rose(_hits: int) -> void:
	if not is_there():
		return
	var it: KitFoeStone = _run.breaker
	var him: KitTaln = _run.taln()
	var at: Vector3 = it.global_position
	if Vector2(him.rose_from.x - at.x, him.rose_from.z - at.z).length() > it.radius:
		return
	him.global_position = at + Vector3.UP * (it.tall() + 0.1)
	him.reset_physics_interpolation()
	him.launch(Vector3.UP * tuning.through_up)
	it.hurt(tuning.through * _run.hand.power(), at + Vector3.UP * it.tall())
	_run.fx.puff(him.global_position, 30, KitLook.PALETTE.color(&"bone"), 9.0, 0.32)
	_run.fx.ring(him.global_position, it.radius, _run.hand.color(), 0.35)
	_run.sounds.play(&"breaks_open", at)
	_run.shake(0.5)


## It ran into something with him on it.
func _on_ran_in(by: StringName) -> void:
	if is_on and by != KitHabit.NOTHING and _run.habit is KitCharge:
		_throw((_run.habit as KitCharge).way * tuning.flings_on + Vector3.UP * tuning.flings_up)


static func _out(at: Vector3, from: Vector3) -> Vector3:
	var way := Vector3(at.x - from.x, 0.0, at.z - from.z)
	return way.normalized() if way.length() > 0.2 else Vector3.BACK


# --- where what he and it do goes --------------------------------------------------

## With nobody of theirs under the cursor his shots go into its neck.
func at_neck(aimed: Dictionary) -> Dictionary:
	if not is_on or aimed.slot >= 0 or aimed.stone != null:
		return aimed
	var it: KitFoeStone = _run.breaker
	return {"point": it.global_position + Vector3.UP * it.tall() + _run.hands.look_flat(), "slot": -1, "eye": false, "stone": it}


## Where its next stone comes down: where he looks, as far as it can throw.
func throws_to(most: float) -> Vector3:
	var it: Vector3 = _run.breaker.global_position
	var point: Vector3 = _run.aim(most + 20.0).point
	var off := Vector3(point.x - it.x, 0.0, point.z - it.z)
	if off.length() < 1.0:
		off = _run.hands.look_flat()
	return Vector3(it.x, 0.0, it.z) + off.normalized() * clampf(off.length(), _run.breaker.radius + 5.0, most)


## Which way it runs: where he looks, but it doesn't turn round for him.
func runs_to(road: Vector3) -> Vector3:
	var most: float = deg_to_rad(tuning.turns_deg)
	var off: float = angle_difference(KitTaln.bearing_of(road), KitTaln.bearing_of(_run.hands.look_flat()))
	return KitTaln.way(KitTaln.bearing_of(road) + clampf(off, -most, most))
