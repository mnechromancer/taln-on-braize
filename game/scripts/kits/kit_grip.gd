class_name KitGrip
extends KitHabit
## What the Thunderclast that comes up out of the ground does (P2-86, spec v2.00):
## nine fingers of stone round a palm. It stands open for a while, goes into the
## ground, follows somebody under it as a ring of nine tips, stays where it is, and
## comes up and closes. Whoever is inside then is thrown out of it. Closed, it is
## stuck: every eye of it is open and a hit counts for more. What is hard in there
## keeps it shut for longer, and he can break it open from below: under the map
## while it closes, and up in the middle of it. On its way to the Well it goes a
## piece of its road at a time.

## It caught him, his giant was in it, he came up through it, or down into it.
const CAUGHT := &"caught"
const GIANT := &"giant"
const BURST := &"burst"
const PALM := &"palm"
## A big one of his, too heavy to be thrown out.
const HEAVY := &"giant"
## How near a ledge's side its middle goes, and how near the edge of the map.
const LEDGE_ROOM := 2.5
const EDGE_ROOM := 2.0
## Seconds from one sound of its going to the next.
const DIGS_EVERY := 0.28

## No constant: what is read off one is fixed when the script is built, and a
## what-if of the bot (--set=grip.<key>) would change nothing.
static var tuning: KitGripTuning = preload("res://data/tuning/kits/kit_grip_tuning.tres")

## The ring stays where it is now.
var is_there: bool = false
## He has broken it open.
var is_open: bool = false

var _to: Vector3 = Vector3.ZERO
var _digs: float = 0.0
var _closed_for: float = INF


func _init(of_it: KitRun) -> void:
	super(of_it)
	_run.taln().rose.connect(_on_rose)
	_run.taln().came_down.connect(_on_came_down)


func reset() -> void:
	super.reset()
	left = tuning.waits
	is_there = false
	is_open = false
	_closed_for = INF
	_run.breaker.go_under(false)
	_run.fx.hide_grip()


func called() -> String:
	return "grip"


func talks_as() -> StringName:
	return &"hand"


## Only under the ground.
func walks() -> float:
	return 0.0


func is_set() -> bool:
	return step == MARKS and is_there


func body() -> KitGrasp:
	return _run.breaker.clast as KitGrasp


## Behind him: he mustn't stand in it, and it has to be in the ring.
func wall_for(at: Vector3, off: float) -> Dictionary:
	var ahead: Vector3 = KitTaln.way(_run.camera().yaw)
	return {"at": at - ahead * off, "way": ahead}


func clear_of(at: Vector3, more: float) -> Variant:
	if step != MARKS and step != RUNS:
		return null
	var here: Vector3 = _run.breaker.global_position
	var out := Vector3(at.x - here.x, 0.0, at.z - here.z)
	if out.length() >= tuning.wide + more:
		return null
	return here + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * (tuning.wide + more + 0.6)


func tick(delta: float) -> void:
	var breaker: KitFoeStone = _run.breaker
	if breaker.is_shut or breaker.is_down:
		_run.fx.hide_grip()
		return
	left -= delta
	_closed_for += delta
	breaker.takes = (tuning.takes_open if is_open else tuning.takes) if step == STUCK else 1.0
	match step:
		WAITS:
			_let_out()
			if left <= 0.0 and not _pick():
				left = 0.5
		SINKS:
			if left <= 0.0:
				_goes()
		MARKS:
			_follow(delta)
		RUNS:
			body().closes = 1.0 - maxf(left, 0.0) / tuning.closes
			if left <= 0.0:
				_close()
		STUCK:
			_let_out()
			body().pulls = left < 0.7
			if left <= 0.0:
				_opens()


# --- into the ground ---------------------------------------------------------------

func _pick() -> bool:
	if _run.strikes_well:
		return false
	var at: Vector3 = _run.breaker.global_position
	_after = null
	if _run.breaker_walks:
		var far: float = minf(tuning.dash * _run.layout.walk_pace, _run.to_next_turn())
		if far < 0.5:
			return false
		_to = at + _run.breaker_way * far
	else:
		_after = _pick_one(tuning.sees, tuning.for_him)
		if _after:
			_to = _after.global_position
		elif at.distance_to(_home) > 1.0:
			# Nobody there: back to where it lay.
			_to = _home
		else:
			return false
	_next(SINKS, tuning.sinks)
	body().shows = KitGrasp.Shows.TIPS
	_run.sounds.play(&"sinks", at)
	_run.fx.puff(at + Vector3.UP * 0.4, 24, KitLook.PALETTE.color(&"bone"), 6.0, 0.3)
	return true


func _goes() -> void:
	_run.breaker.go_under(true)
	is_there = false
	_digs = 0.0
	_next(MARKS, tuning.follows)
	marked.emit(_after == _run.taln())


## After somebody, then it stays: from there on it is to be got out of.
func _follow(delta: float) -> void:
	var breaker: KitFoeStone = _run.breaker
	var at: Vector3 = breaker.global_position
	if is_there:
		_run.fx.show_grip(at, tuning.wide, 1.0 - maxf(left, 0.0) / tuning.warns)
		if left <= 0.0:
			_comes_up()
		return
	if _after != null and is_instance_valid(_after) and _after.is_inside_tree() and (_after != _run.taln() or _run.taln().in_reach()):
		_to = _after.global_position
	var next: Vector3 = _step_to(at, Vector3(_to.x, 0.0, _to.z), tuning.pace * delta)
	breaker.step(next, delta, -1.0)
	body().spins(next.distance_to(at))
	_run.fx.show_grip(next, tuning.wide, 0.0)
	_digs -= delta
	if _digs <= 0.0:
		_digs = DIGS_EVERY
		_run.sounds.play(&"burrows", next)
		_run.fx.puff(next + Vector3(randf_range(-1.0, 1.0), 0.02, randf_range(-1.0, 1.0)).normalized() * tuning.wide, 5, KitLook.PALETTE.color(&"bone"), 4.0, 0.22)
		_run.shake(clampf(0.3 - next.distance_to(_run.taln().global_position) / 80.0, 0.0, 0.12))
	var off: float = Vector2(_to.x - next.x, _to.z - next.z).length()
	if off <= (tuning.near if _after else 0.05) or left <= 0.0 or (next.distance_to(at) < 0.001 and _run.breaker_walks):
		is_there = true
		_next(MARKS, tuning.warns)
		_run.sounds.play_until(&"marks", next, tuning.warns, KitSounds.MARK_LASTS)


## Toward there, along whichever side is free where something high is in the way.
func _step_to(at: Vector3, to: Vector3, by: float) -> Vector3:
	var next: Vector3 = at.move_toward(to, by)
	if _run.breaker_walks or _has_room(next):
		return next
	for one: Vector3 in [Vector3(next.x, at.y, at.z), Vector3(at.x, at.y, next.z)]:
		if one.distance_to(at) > 0.001 and _has_room(one):
			return one
	return at


## Whether its middle can be there: on the map, not too far from home, and no high ground over it.
func _has_room(at: Vector3) -> bool:
	if not _run.on_map(at, EDGE_ROOM) or at.distance_to(_home) > tuning.from_home:
		return false
	return not _run.layout.ledges.any(func(ledge: Rect2) -> bool: return ledge.grow(LEDGE_ROOM).has_point(Vector2(at.x, at.z)))


# --- closing -----------------------------------------------------------------------

func _comes_up() -> void:
	runs += 1
	is_open = false
	_next(RUNS, tuning.closes)
	var at: Vector3 = _run.breaker.global_position
	body().shows = KitGrasp.Shows.FIST
	body().closes = 0.0
	body().on_ground(func(there: Vector3) -> float: return _run.top_of(there, true))
	_run.sounds.play(&"grabs", at)
	for i in KitFoeStone.NINE:
		_run.fx.puff(at + KitFoeStone.way_of(i) * tuning.wide * 0.9 + Vector3.UP * 0.3, 7, KitLook.PALETTE.color(&"bone"), 7.0, 0.3)
	_run.shake(clampf(0.7 - at.distance_to(_run.taln().global_position) / 50.0, 0.0, 0.5))


func _close() -> void:
	var breaker: KitFoeStone = _run.breaker
	var at: Vector3 = breaker.global_position
	breaker.go_under(false)
	breaker.make_solid(false)
	_closed_for = 0.0
	_run.fx.hide_grip()
	var by: StringName = _meets(at)
	_count(by)
	var is_hard: bool = by != NOTHING and by != CAUGHT
	_next(STUCK, tuning.stuck_met if is_hard else tuning.stuck_walking if _run.breaker_walks else tuning.stuck)
	_open_eyes(left)
	_run.fx.ring(at, tuning.wide, KitLook.foe_light(), 0.3)
	_run.fx.puff(at + Vector3.UP * 3.0, 26, KitLook.PALETTE.color(&"bone"), 8.0, 0.32)
	if is_hard:
		_run.clock.stop(0.08)
		_run.sounds.play(&"rams", at)
	_let_out()
	stopped.emit(by, at)
	if _run.breaker_walks:
		_run.breaker_at_well()


func _open_eyes(seconds: float) -> void:
	for i in _run.breaker.eyes.size():
		_run.breaker.open_an_eye(i, seconds)


## Everything in the ring, his and its own. What of it counts most.
func _meets(at: Vector3) -> StringName:
	var by: StringName = NOTHING
	if _gets_him(at):
		by = CAUGHT
	var swarm: SwarmServer = _run.swarm()
	swarm.set_striker(0)
	for slot: int in swarm.indices_in_radius(at, tuning.wide):
		var there: Vector3 = swarm.get_enemy_position(slot)
		if there.y > 3.0:
			continue
		swarm.lift_enemy(slot, tuning.throws_up * 0.6)
		swarm.strike(slot, tuning.own_damage, Damage.Type.KINETIC, _out(there, at) * tuning.throws_out)
	for one: Node3D in _run._targets(at, tuning.wide + 2.0):
		var it := one as Structure
		if it == null or Vector2(it.global_position.x - at.x, it.global_position.z - at.z).length() > tuning.wide + it.body_radius * 0.5:
			continue
		var unit := it as KitUnit
		if it is KitTower:
			by = WALL
		elif unit and unit.sort == HEAVY:
			by = GIANT
		it.take_damage(9999.0 if it is KitTower else tuning.ally_damage)
		if unit and is_instance_valid(unit) and not unit.is_queued_for_deletion() and unit.sort != HEAVY:
			unit._move(_out(unit.global_position, at) * 3.0)
		_run.fx.puff(it.global_position + Vector3.UP, 8, KitLook.foe_light(), 6.0, 0.24)
	for stone: KitStone in _pillars_in(at):
		by = PILLAR
		if _run.layout.pillars_fall and KitPillars.tuning.on:
			# Over its own middle.
			_run.pillars.strike(stone, at - stone.global_position, _run.hand)
	var walls: Array[KitBlock] = _run.blocks_near(at, tuning.wide)
	for block in walls:
		block.take_damage(9999.0)
	if not walls.is_empty() or by == WALL:
		by = WALL
		_run.breaker.hurt(tuning.wall_damage * _run.earth().power(), at)
	return by


func _out(there: Vector3, at: Vector3) -> Vector3:
	var out := Vector3(there.x - at.x, 0.0, there.z - at.z)
	return out.normalized() if out.length() > 0.1 else Vector3.BACK


func _pillars_in(at: Vector3) -> Array[KitStone]:
	var out: Array[KitStone] = []
	for node: Node in _run.get_node(^"Map").get_children():
		var stone := node as KitStone
		if stone and stone.radius > 0.0 and _run.pillars.stands(stone) \
				and Vector2(stone.global_position.x - at.x, stone.global_position.z - at.z).length() < tuning.wide:
			out.append(stone)
	return out


## Thrown out between its fingers. True if it got him.
func _gets_him(at: Vector3) -> bool:
	var him: KitTaln = _run.taln()
	var there: Vector3 = him.global_position
	if not him.in_reach() or there.y > tuning.over_it or Vector2(there.x - at.x, there.z - at.z).length() > tuning.wide + 0.3 \
			or him.health.is_invulnerable():
		return false
	over_him += 1
	him.take_blow(tuning.damage, at, Damage.Type.KINETIC, _run.breaker.icon())
	him.launch(_out(there, at) * tuning.throws_out + Vector3.UP * tuning.throws_up)
	_run.shake(0.6)
	_run.sounds.play(&"runs_over", there)
	got_him.emit()
	return true


## Nothing is in his way while he flies out of it; then it is solid.
func _let_out() -> void:
	var breaker: KitFoeStone = _run.breaker
	if breaker.is_solid():
		return
	var him: Vector3 = _run.taln().global_position
	if breaker.gap_to(him) > 0.5 or him.y > breaker.tall() + 0.1 or not _run.taln().in_reach():
		breaker.make_solid(true)
	elif _closed_for > 1.0:
		_run.push_him_out()


## It has got itself free, and stands open.
func _opens() -> void:
	_next(WAITS, tuning.waits_walking if _run.breaker_walks else tuning.waits)
	is_open = false
	body().pulls = false
	body().shows = KitGrasp.Shows.CROWN
	var breaker: KitFoeStone = _run.breaker
	breaker.cut_to(1.0)
	var him: KitTaln = _run.taln()
	if him.in_reach() and him.global_position.y < breaker.tall() and breaker.gap_to(him.global_position) <= 0.0:
		# He stood on its palm: it shakes him off.
		breaker.make_solid(false)
		_closed_for = 0.0
		him.launch(_out(him.global_position, breaker.global_position) * tuning.throws_out + Vector3.UP * tuning.throws_up * 0.6)


# --- broken open -------------------------------------------------------------------

## He has come up from under the map, from there.
func _on_rose(_hits: int) -> void:
	if _run.habit != self or step != STUCK or is_open or _run.breaker.is_down:
		return
	var him: KitTaln = _run.taln()
	var at: Vector3 = _run.breaker.global_position
	if Vector2(him.rose_from.x - at.x, him.rose_from.z - at.z).length() > _run.breaker.radius:
		return
	_break_open(BURST, tuning.burst * _run.hand.power(), at)
	him.global_position = at + Vector3.UP * (_run.breaker.tall() + 0.1)
	him.launch(Vector3(him.velocity.x, 0.0, him.velocity.z).limit_length(3.0) + Vector3.UP * tuning.burst_up)


## Down into it from above, as it closes.
func _on_came_down(speed: float, _fall: float) -> void:
	if _run.habit != self or is_open or speed < tuning.palm_speed or _run.breaker.is_down or not _run.meteor().owned:
		return
	if step != RUNS and not (step == STUCK and _closed_for <= tuning.palm_after):
		return
	var there: Vector3 = _run.taln().global_position
	var at: Vector3 = _run.breaker.global_position
	if Vector2(there.x - at.x, there.z - at.z).length() > _run.breaker.radius + 0.4:
		return
	if step == RUNS:
		# It doesn't get to close.
		_run.breaker.go_under(false)
		_run.fx.hide_grip()
	_break_open(PALM, _run.meteor().damage_at(speed) * _run.meteor().tuning.stone_mult * tuning.palm, there)
	stopped.emit(PALM, at)


func _break_open(by: StringName, amount: float, at: Vector3) -> void:
	var breaker: KitFoeStone = _run.breaker
	is_open = true
	_count(by)
	_next(STUCK, tuning.lies_open)
	_open_eyes(left)
	body().shows = KitGrasp.Shows.OPEN
	body().pulls = false
	breaker.cut_to(KitGrasp.OPEN_TALL)
	breaker.make_solid(true)
	breaker.hurt(amount, at)
	var middle: Vector3 = breaker.global_position
	_run.fx.ring(middle, tuning.wide * 1.7, _run.hand.color(), 0.45)
	_run.fx.puff(middle + Vector3.UP * 3.0, 50, KitLook.PALETTE.color(&"bone"), 13.0, 0.4)
	_run.sounds.play(&"breaks_open", middle)
	_run.shake(0.7)
	_run.clock.stop(0.12)
	if by == BURST:
		stopped.emit(BURST, middle)
