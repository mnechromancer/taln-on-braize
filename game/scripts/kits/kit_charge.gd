class_name KitCharge
extends RefCounted
## What the Thunderclast that runs does (P2-85, spec v1.99). It picks somebody,
## marks a lane on the ground, runs down it, and is stuck at its end for a while:
## then every eye of it is open and a hit counts for more. A wall of his, a pillar
## or he himself in the way stops it sooner and for longer. On its way to the Well
## it runs pieces of its road. KitRun has one of these when its breaker is a
## KitRam, and none for the other one.

## The lane is on the ground, and he is who it runs for or not.
signal marked(for_him: bool)
## The run is over, and what stopped it.
signal stopped(by: StringName, at: Vector3)
## It ran over him.
signal ran_over_him

enum { WAITS, MARKS, RUNS, STUCK }

## What can stop it.
const NOTHING := &"nothing"
const LEDGE := &"ledge"
const WALL := &"wall"
const PILLAR := &"pillar"
const HIM := &"him"
## How finely a lane is felt for what stands in it, and how far before its middle its front is.
const FEELS := 1.0
const FRONT := 1.4
## Higher up than this it goes by under him.
const OVER_IT := 5.2

## No constant: what is read off one is fixed when the script is built, and a
## what-if of the bot (--set=charge.<key>) would change nothing.
static var tuning: KitChargeTuning = preload("res://data/tuning/kits/kit_charge_tuning.tres")

var step: int = WAITS
## Seconds left of what it does now.
var left: float = 0.0
## The lane: from where, which way, and how long.
var from: Vector3 = Vector3.ZERO
var way: Vector3 = Vector3.BACK
var long: float = 0.0
## How many runs, what ended them, and how often he was under one.
var runs: int = 0
var ends: Dictionary[StringName, int] = {}
var over_him: int = 0

var _run: KitRun
var _after: Node3D
var _pace: float = 0.0
var _went: float = 0.0
var _thumps: float = 0.0
## Who has been struck by this run already.
var _met: Dictionary[int, bool] = {}
var _him: bool = false
var _home: Vector3 = Vector3.ZERO


func _init(of: KitRun) -> void:
	_run = of
	_home = KitMapLayout.on_ground(of.layout.breaker)
	reset()


func reset() -> void:
	step = WAITS
	left = tuning.waits
	runs = 0
	ends.clear()
	over_him = 0
	_run.breaker.global_position = _home
	_run.fx.hide_lane()


## Whether it goes where the run sends it (KitRun._walk_breaker).
func is_free() -> bool:
	return step == WAITS


## The lane is marked and doesn't follow anybody any more.
func is_set() -> bool:
	return step == MARKS and left <= tuning.warns - tuning.follows


func body() -> KitRam:
	return _run.breaker.clast as KitRam


func tick(delta: float) -> void:
	var breaker: KitFoeStone = _run.breaker
	if breaker.is_shut or breaker.is_down:
		_run.fx.hide_lane()
		return
	left -= delta
	breaker.takes = tuning.takes if step == STUCK else 1.0
	body().after = _run.taln().global_position if _run.taln().in_reach() else null
	match step:
		WAITS:
			if _run.breaker_walks:
				body().face = _run.breaker_way
			else:
				_wait(delta)
			if left <= 0.0 and not _pick():
				left = 0.5
		MARKS:
			_mark()
		RUNS:
			_go(delta)
		STUCK:
			body().pulls = left < 0.9
			if left <= 0.0:
				body().stuck = 0.0
				body().pulls = false
				_next(WAITS, tuning.waits_walking if _run.breaker_walks else tuning.waits)


func _next(to: int, seconds: float) -> void:
	step = to
	left = seconds


## Nobody there: back to where it lay. Else it turns to whoever it goes for next.
func _wait(delta: float) -> void:
	var at: Vector3 = _run.breaker.global_position
	if _run._targets(at, tuning.sees + _run.breaker.radius).is_empty():
		var off: Vector3 = _home - at
		if off.length() > 1.5:
			body().face = off.normalized()
			_run.breaker.step(at + off.normalized() * _run.tuning.walk_speed * _run.layout.walk_pace * delta, delta, -1.0)
			_run.push_him_out()
	elif _run.taln().in_reach():
		var to: Vector3 = _run.taln().global_position - at
		body().face = Vector3(to.x, 0.0, to.z).normalized() if Vector2(to.x, to.z).length() > 1.0 else body().face


# --- the lane ----------------------------------------------------------------------

func _pick() -> bool:
	var at: Vector3 = _run.breaker.global_position
	if _run.breaker_walks:
		_after = null
		way = _run.breaker_way
		long = _room(at, way, minf(tuning.dash * _run.layout.walk_pace, _run.to_next_turn()))
	else:
		var list: Array[Node3D] = _run._targets(at, tuning.sees + _run.breaker.radius)
		if list.is_empty():
			return false
		_after = _run.taln() if _run.taln() in list and _run.rng.randf() < tuning.for_him else list[_run.rng.randi() % list.size()]
		_aim()
	if long < tuning.shortest:
		return false
	from = at
	_went = 0.0
	_next(MARKS, tuning.warns)
	marked.emit(_after == _run.taln())
	_run.sounds.play_until(&"marks", from.lerp(end(), 0.5), tuning.warns, KitSounds.MARK_LASTS)
	_run.fx.show_lane(from, end(), tuning.wide * 0.5, 0.0)
	return true


## Toward whoever it is after, and some way past them.
func _aim() -> void:
	var at: Vector3 = _run.breaker.global_position
	var to: Vector3 = _after.global_position - at
	to.y = 0.0
	if to.length() > 0.5:
		way = to.normalized()
	long = _room(at, way, minf(to.length() + tuning.past, tuning.longest))


func end() -> Vector3:
	return from + way * long


## How far it gets that way before something stands there or it is too far from
## where it lay, at most so far.
func _room(at: Vector3, to: Vector3, most: float) -> float:
	var free: float = 0.0
	while free < most:
		var next: float = minf(free + FEELS, most)
		var there: Vector3 = at + to * next
		if not _run.on_map(there, _run.breaker.radius) or (not _run.breaker_walks and there.distance_to(_home) > tuning.from_home and there.distance_to(_home) > at.distance_to(_home)):
			break
		free = next
		if _stands_at(there + to * (_run.breaker.radius - 0.5)) != null:
			break
	return free


## A stone of the map in its way there, or null. What it treads down is none.
func _stands_at(at: Vector3) -> Node3D:
	var hit: Object = _run.stone_touching(at, [], tuning.wide * 0.3, [_run.breaker])
	if hit is KitStone and ((hit as KitStone).radius <= 0.0 or _run.pillars.stands(hit as KitStone)):
		return hit as Node3D
	return hit as Node3D if hit is KitFoeStone else null


func _mark() -> void:
	if _after != null and left > tuning.warns - tuning.follows and is_instance_valid(_after) and _after.is_inside_tree() \
			and (_after != _run.taln() or _run.taln().in_reach()):
		_aim()
	body().face = way
	var share: float = clampf(1.0 - left / tuning.warns, 0.0, 1.0)
	if body().scraped():
		_run.sounds.play(&"scrapes", _run.breaker.global_position)
	body().wind_up(share)
	_run.fx.show_lane(from, end(), tuning.wide * 0.5, share)
	if left > 0.0:
		return
	runs += 1
	_pace = _run.tuning.walk_speed
	_thumps = 0.0
	_met.clear()
	_him = false
	_next(RUNS, INF)
	_run.sounds.play(&"runs", from)


## Where to stand so as not to be in what is marked, or null for somebody who isn't in it.
func clear_of(at: Vector3, more: float) -> Variant:
	if step != MARKS and step != RUNS:
		return null
	var off := Vector3(at.x - from.x, 0.0, at.z - from.z)
	var along: float = off.dot(way)
	var side: Vector3 = Vector3(-way.z, 0.0, way.x)
	var aside: float = off.dot(side)
	var half: float = tuning.wide * 0.5 + more
	if along < _went - _run.breaker.radius or along > long + _run.breaker.radius + more or absf(aside) >= half:
		return null
	return from + way * along + side * (half + 0.6) * (1.0 if aside >= 0.0 else -1.0)


# --- running -----------------------------------------------------------------------

func _go(delta: float) -> void:
	var breaker: KitFoeStone = _run.breaker
	_pace = minf(tuning.speed, _pace + tuning.gets_going * delta)
	var by: float = minf(_pace * delta, long - _went)
	_went += by
	_thumps += by
	breaker.step(from + way * _went, delta, -1.0)
	body().face = way
	_run.fx.show_lane(from + way * _went, end(), tuning.wide * 0.5, 1.0)
	var at: Vector3 = breaker.global_position
	if _thumps > 3.0:
		_thumps = 0.0
		_run.fx.puff(at + Vector3.UP * 0.3, 8, KitLook.PALETTE.color(&"bone"), 5.0, 0.24)
		_run.sounds.play(&"gallops", at)
		_run.shake(clampf(0.5 - breaker.gap_to(_run.taln().global_position) / 50.0, 0.0, 0.3))
	var front: Vector3 = at + way * (breaker.radius + FRONT)
	if _meets_him(at):
		_stop(HIM, front)
		return
	var walls: Array[KitBlock] = _run.blocks_near(at + way * breaker.radius, tuning.wide * 0.5)
	if not walls.is_empty():
		for block in walls:
			block.take_damage(9999.0)
		breaker.hurt(tuning.wall_damage * _run.earth().power(), front)
		_stop(WALL, front)
		return
	var stone: Node3D = _stands_at(at + way * (breaker.radius - 0.5 + by))
	if stone is KitStone and (stone as KitStone).radius > 0.0:
		if _run.layout.pillars_fall and KitPillars.tuning.on:
			# It comes down on whoever broke it.
			_run.pillars.strike(stone as KitStone, -way, _run.hand)
		_stop(PILLAR, front)
		return
	if stone:
		_stop(LEDGE, front)
		return
	_strike(at)
	if _went >= long - 0.01:
		_stop(NOTHING, front)


func _stop(by: StringName, at: Vector3) -> void:
	ends[by] = ends.get(by, 0) + 1
	var seconds: float = tuning.stuck_met
	if by == NOTHING:
		seconds = tuning.stuck_walking if _run.breaker_walks else tuning.stuck
	elif by == LEDGE:
		seconds = tuning.stuck_ledge
	_next(STUCK, seconds)
	body().ran_in()
	body().stuck = 1.0
	_run.fx.hide_lane()
	for i in _run.breaker.eyes.size():
		_run.breaker.open_an_eye(i, seconds)
	at.y = 0.0
	_run.fx.puff(at + Vector3.UP * 0.4, 30, KitLook.PALETTE.color(&"bone"), 9.0, 0.32)
	_run.fx.ring(at, tuning.wide * 0.6, KitLook.foe_light(), 0.3)
	_run.sounds.play(&"digs_in" if by == NOTHING else &"rams", at)
	_run.shake(clampf(1.0 - at.distance_to(_run.taln().global_position) / 40.0, 0.0, 0.6))
	if by != NOTHING:
		_run.clock.stop(0.08)
	stopped.emit(by, at)


func _is_in_reach(there: Vector3, at: Vector3, more: float) -> bool:
	var off := Vector3(there.x - at.x, 0.0, there.z - at.z)
	var along: float = off.dot(way)
	return along > -_run.breaker.radius and along < _run.breaker.radius + FRONT + more \
			and (off - way * along).length() < tuning.wide * 0.5 + more


## He is thrown aside, or it runs into him: then it stops. True if it did.
func _meets_him(at: Vector3) -> bool:
	var him: KitTaln = _run.taln()
	var there: Vector3 = him.global_position
	if _him or not him.in_reach() or there.y > OVER_IT or not _is_in_reach(there, at, 0.4):
		return false
	_him = true
	var against: float = -him.velocity.dot(way)
	if against >= tuning.head_on_speed and _run.meteor().owned:
		var fast: float = him.whole_speed()
		_run.meteor().came_off(way * fast * 0.45 + Vector3.UP * 11.0)
		_run.breaker.hurt(_run.meteor().damage_at(fast) * _run.meteor().tuning.stone_mult * tuning.head_on, there)
		return true
	if him.health.is_invulnerable():
		return false
	over_him += 1
	him.health.damage(tuning.damage, Damage.Type.KINETIC)
	him.launch(_aside(there, at) * tuning.throws_aside + way * tuning.throws_aside * 0.5 + Vector3.UP * tuning.throws_up)
	_run.shake(0.6)
	_run.sounds.play(&"runs_over", there)
	ran_over_him.emit()
	return false


## Off the lane, to whichever side somebody is on.
func _aside(there: Vector3, at: Vector3) -> Vector3:
	var side := Vector3(-way.z, 0.0, way.x)
	return side if (there - at).dot(side) >= 0.0 else -side


## Everybody else in its way, its own too, once a run.
func _strike(at: Vector3) -> void:
	for one: Node3D in _run._targets(at + way * _run.breaker.radius, _run.breaker.radius + tuning.wide):
		var it := one as Structure
		if it == null or _met.has(it.get_instance_id()) or not _is_in_reach(it.global_position, at, it.body_radius):
			continue
		_met[it.get_instance_id()] = true
		var aside: Vector3 = _aside(it.global_position, at)
		it.take_damage(tuning.ally_damage)
		if it is KitUnit and is_instance_valid(it) and not it.is_queued_for_deletion():
			(it as KitUnit)._move(aside * 2.5)
		_run.fx.puff(it.global_position + Vector3.UP, 8, KitLook.foe_light(), 6.0, 0.24)
	var swarm: SwarmServer = _run.swarm()
	swarm.set_striker(0)
	for slot: int in swarm.indices_in_radius(at + way * _run.breaker.radius, tuning.wide * 0.5 + 1.0):
		var there: Vector3 = swarm.get_enemy_position(slot)
		var key: int = -1 - swarm.get_enemy_serial(slot)
		if _met.has(key) or there.y > 3.0 or not _is_in_reach(there, at, 0.4):
			continue
		_met[key] = true
		swarm.lift_enemy(slot, tuning.throws_up * 0.6)
		swarm.strike(slot, tuning.own_damage, Damage.Type.KINETIC, _aside(there, at) * tuning.throws_aside + way * 5.0)
