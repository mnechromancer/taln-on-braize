class_name KitWheel
extends RefCounted
## What a Fortress does whose nine stones go round it (P2-91, spec v2.05). It
## throws nothing. Its nine go round it, off the ground, and strike whoever is in
## their way; for its own people they go up. To get at it he has to be in between.
## Now and then the ground says that they close in, or that they fly out: then
## they stand still for a while and every eye of it is open. Something hard in
## their way keeps them stuck for longer. They are its Health as every Fortress's
## nine are: fewer of them leave more room, and go faster.
## KitRun has one of these for each such Fortress (KitRun.wheels).

## The ground says what they are about to do.
signal marked(goes_in: bool)
## They have closed in or flown out.
signal went(goes_in: bool)
signal got_stuck(by: StringName)
## He threw himself into one of them.
signal knocked
## One of them, or all of them, got him.
signal got_him

enum { TURNS, MARKS, STANDS, STUCK }

const NINE := KitFoeStone.NINE
const WALL := &"wall"
const TOWER := &"tower"
const GIANT := &"giant"
## Half as wide as he is.
const HIM := 0.35
## A block of a wall is about so wide, half of it.
const BLOCK := 0.7

## No constant: what is read off one is fixed when the script is built, and a
## what-if of the bot (--set=wheel.<key>) would change nothing.
static var tuning: KitWheelTuning = preload("res://data/tuning/kits/kit_wheel_tuning.tres")

var stone: KitFoeStone
var step: int = TURNS
var left: float = 0.0
## How far round they are, how far out, and how far off the ground each is; and where that was a tick ago.
var turn: float = 0.0
var ring: float = 0.0
var ups: PackedFloat32Array = []
var was_turn: float = 0.0
var was_ring: float = 0.0
## Which way round: 1 or -1.
var way: float = 1.0
## Whether they close in next, or fly out.
var goes_in: bool = false
## What came of it, for the log and the checks.
var runs: int = 0
var stucks: Dictionary[StringName, int] = {}
var over_him: int = 0

var _run: KitRun
var _ring_to: float = 0.0
var _free: float = 0.0
var _him_left: float = 0.0
var _held: Array[Node3D] = []
## Who has been struck a moment ago, and how long that counts.
var _met: Dictionary[int, float] = {}
var _grinds: float = 0.0


func _init(run: KitRun, of: KitFoeStone) -> void:
	_run = run
	stone = of
	stone.be_fort(KitFoeStone.WHEEL)
	stone.wheel = self
	(stone.fort as KitRound).wheel = self
	reset()


func reset() -> void:
	step = TURNS
	left = tuning.goes_round
	turn = 0.0
	ring = tuning.ring
	was_turn = turn
	was_ring = ring
	ups.resize(NINE)
	ups.fill(0.0)
	way = 1.0
	runs = 0
	stucks.clear()
	over_him = 0
	_ring_to = ring
	_free = 0.0
	_him_left = 0.0
	_held.clear()
	_met.clear()
	_run.fx.hide_wheel(stone)


# --- where they are ------------------------------------------------------------------

## The way one of them is from the middle.
func way_of(which: int) -> Vector3:
	return Basis(Vector3.UP, turn) * KitFoeStone.way_of(which)


func place_of(which: int) -> Vector3:
	return stone.global_position + way_of(which) * ring


## Radians a second now, without which way.
func pace() -> float:
	match step:
		TURNS:
			return lerpf(tuning.slow, tuning.fast, 1.0 - stone.share())
		MARKS:
			return lerpf(tuning.slow, tuning.fast, 1.0 - stone.share()) * tuning.marks_pace
	return 0.0


## They are on their way back to where they go round: over everybody.
func comes_back() -> bool:
	return step == TURNS and absf(ring - tuning.ring) > 0.15


func _off(at: Vector3) -> float:
	return Vector2(at.x - stone.global_position.x, at.z - stone.global_position.z).length()


func _out(at: Vector3) -> Vector3:
	var out := Vector3(at.x - stone.global_position.x, 0.0, at.z - stone.global_position.z)
	return out.normalized() if out.length() > 0.1 else Vector3.BACK


## From the middle: from here to there nobody may be, once the ground is marked.
func zone() -> Vector2:
	return Vector2(0.0, tuning.in_reach) if goes_in else Vector2(tuning.out_from, tuning.out_to)


func _is_in_zone(at: Vector3, more: float = 0.0) -> bool:
	var off: float = _off(at)
	return off > zone().x - (0.0 if goes_in else more) and off < zone().y + more


## Where to go so as not to be in what is marked, or null for somebody who isn't in it.
func clear_of(at: Vector3, more: float) -> Variant:
	if step != MARKS or stone.is_down or not _is_in_zone(at, more):
		return null
	var to: float = zone().y + more + 0.6
	if not goes_in:
		# In beside it, if that is nearer and there is room.
		var near: float = zone().x - more - 0.4
		if near > stone.radius + 0.6 and _off(at) - near < to - _off(at):
			to = near
	return stone.global_position + _out(at) * to


## He is near enough for this one to be about him.
func sees_him() -> bool:
	return stone.gap_to(_run.taln().global_position) < tuning.told_near


## He is between them and the heart.
func has_him_inside() -> bool:
	return _run.taln().in_reach() and _off(_run.taln().global_position) < tuning.out_from


## How far a shot gets before one of them stops it.
func stops(from: Vector3, dir: Vector3, length: float) -> float:
	if stone.is_down:
		return INF
	var flat := Vector2(dir.x, dir.z)
	var fast: float = flat.length()
	if fast < 0.01:
		return INF
	flat /= fast
	var least: float = INF
	for i in NINE:
		if not stone.nine[i]:
			continue
		var at: Vector3 = place_of(i)
		var to := Vector2(at.x - from.x, at.z - from.z)
		var along: float = to.dot(flat)
		var aside: float = to.length_squared() - along * along
		if along <= 0.0 or aside > tuning.wide * tuning.wide * 0.8:
			continue
		var far: float = maxf(0.0, along - sqrt(tuning.wide * tuning.wide * 0.8 - aside)) / fast
		var high: float = from.y + dir.y * far - at.y - ups[i]
		if far < length and high > 0.0 and high < tuning.high:
			least = minf(least, far)
	return least


# --- every tick ----------------------------------------------------------------------

func tick(delta: float) -> void:
	was_turn = turn
	was_ring = ring
	if stone.is_down:
		_run.fx.hide_wheel(stone)
		return
	left -= delta
	_free -= delta
	_him_left -= delta
	for who: int in _met.keys():
		_met[who] -= delta
		if _met[who] <= 0.0:
			_met.erase(who)
	turn = wrapf(turn + pace() * way * delta, -PI, PI)
	ring = move_toward(ring, _ring_to, (tuning.flies if step == STANDS else tuning.comes_back) * delta)
	stone.takes = tuning.takes if step == STUCK else 1.0
	_lift(delta)
	match step:
		TURNS:
			_meets()
			if step == TURNS and left <= 0.0 and not _pick():
				left = 0.5
		MARKS:
			_run.fx.show_wheel(stone, zone(), 1.0 - maxf(left, 0.0) / tuning.warns, goes_in)
			_meets()
			if step == MARKS and left <= 0.0:
				_goes()
		STANDS:
			_keeps_him_out()
			if left <= 0.0:
				_goes_on()
		STUCK:
			_keeps_him_out()
			_held = _held.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not (one as Node3D).is_queued_for_deletion())
			if left <= 0.0 or _held.is_empty():
				_gets_free()
	_grind(delta)


func _next(to: int, seconds: float) -> void:
	step = to
	left = seconds


func _goes_on() -> void:
	_ring_to = tuning.ring
	_next(TURNS, tuning.goes_round)


## For its own people each goes up as they come, and over everybody on its way back.
func _lift(delta: float) -> void:
	var swarm: SwarmServer = _run.swarm()
	var is_going: bool = step == TURNS or step == MARKS
	for i in NINE:
		var to: float = 0.0
		if stone.nine[i] and is_going and (comes_back() or swarm.query_count_in_radius(place_of(i), tuning.sees_own) > 0):
			to = tuning.lets_through
		ups[i] = move_toward(ups[i], to, tuning.lifts * delta)


func _grind(delta: float) -> void:
	if pace() <= 0.0:
		return
	_grinds -= pace() * delta
	if _grinds <= 0.0:
		_grinds = TAU / NINE
		_run.sounds.play(&"goes_round", stone.global_position, 1.0, lerpf(0.9, 1.25, 1.0 - stone.share()))


# --- whom they meet ------------------------------------------------------------------

func _meets() -> void:
	var middle: Vector3 = stone.global_position
	var far: float = ring + tuning.wide + 2.0
	var him: KitTaln = _run.taln()
	var units: Array[KitUnit] = _run.units_near(middle, far)
	var blocks: Array[KitBlock] = _run.blocks_near(middle, far)
	var towers: Array[KitTower] = _run.towers_near(middle, far)
	for i in NINE:
		if not stone.nine[i] or ups[i] > tuning.clears:
			continue
		var at: Vector3 = place_of(i)
		for block in blocks:
			if _flat(block.global_position, at) < tuning.wide + BLOCK:
				if _free <= 0.0:
					_stick(WALL, _all_of(block))
					return
				block.take_damage(9999.0)
		for tower in towers:
			if _flat(tower.global_position, at) < tuning.wide + tower.body_radius:
				if _free <= 0.0:
					_stick(TOWER, [tower])
					return
				_strike(tower, tuning.ally_damage)
		for unit in units:
			if not is_instance_valid(unit) or _flat(unit.global_position, at) > tuning.wide + unit.radius_now():
				continue
			if unit.sort == GIANT and _free <= 0.0:
				_stick(GIANT, [unit])
				return
			if _strike(unit, tuning.ally_damage) and unit.sort != GIANT:
				unit._move(_aside(unit.global_position) * 1.8)
		_meets_him(him, at, i)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The whole wall that block is of.
func _all_of(block: KitBlock) -> Array[Node3D]:
	var all: Array[Node3D] = []
	for one: KitBlock in block.wall.blocks:
		if is_instance_valid(one):
			all.append(one)
	return all


## True if it counted: once a moment.
func _strike(it: Structure, amount: float) -> bool:
	if _met.has(it.get_instance_id()):
		return false
	_met[it.get_instance_id()] = tuning.again
	_run.fx.puff(it.global_position + Vector3.UP, 6, KitLook.foe_light(), 5.0, 0.22)
	it.take_damage(amount)
	return is_instance_valid(it) and not it.is_queued_for_deletion()


## Out of their way: off the ring on the side somebody is on already, and along with them.
func _aside(at: Vector3) -> Vector3:
	var out: Vector3 = _out(at)
	return (out * (1.0 if _off(at) >= ring else -1.0) + Vector3.UP.cross(out) * way * 0.6).normalized()


func _meets_him(him: KitTaln, at: Vector3, which: int) -> void:
	var there: Vector3 = him.global_position
	if _him_left > 0.0 or not him.in_reach() or there.y > ups[which] + tuning.high or _flat(there, at) > tuning.wide + HIM:
		return
	var fast: float = him.whole_speed()
	if fast >= tuning.knock_speed and _run.meteor().in_hand:
		_him_left = tuning.again
		var along: float = him.velocity.dot(Vector3.UP.cross(way_of(which)))
		way = signf(along) if absf(along) > 2.0 else -way
		var back := Vector3(there.x - at.x, 0.0, there.z - at.z).normalized()
		stone.hurt(_run.meteor().damage_at(fast) * _run.meteor().tuning.stone_mult * tuning.knock, Vector3(at.x, there.y, at.z))
		_run.meteor().came_off(back * fast * 0.35 + Vector3.UP * 10.0)
		_run.fx.puff(Vector3(at.x, there.y + 1.0, at.z), 18, KitLook.PALETTE.color(&"bone"), 9.0, 0.3)
		_run.sounds.play(&"rams", at)
		_run.shake(0.5)
		_run.clock.stop(0.06)
		knocked.emit()
		return
	if him.health.is_invulnerable():
		return
	_him_left = tuning.again
	_strike_him(tuning.damage, _aside(there) * tuning.throws + Vector3.UP * tuning.throws_up, 0.35)


## How far he looks through the sight, 0 to 1 (KitRound).
func sight() -> float:
	return _run.camera().sight_share


func _strike_him(amount: float, throws: Vector3, shake: float) -> void:
	var him: KitTaln = _run.taln()
	over_him += 1
	him.take_blow(amount, stone.global_position, Damage.Type.KINETIC, stone.icon())
	him.launch(throws)
	_run.shake(shake)
	_run.sounds.play(&"runs_over", him.global_position)
	got_him.emit()


## They stand still: he can't be where one of them is.
func _keeps_him_out() -> void:
	var him: KitTaln = _run.taln()
	if not him.in_reach() or him.global_position.y > tuning.high:
		return
	for i in NINE:
		if not stone.nine[i] or ups[i] > tuning.clears:
			continue
		var at: Vector3 = place_of(i)
		var off := Vector3(him.global_position.x - at.x, 0.0, him.global_position.z - at.z)
		var lacks: float = tuning.wide + HIM - off.length()
		if lacks > 0.0:
			him.global_position += (off.normalized() if off.length() > 0.05 else way_of(i)) * lacks


# --- in and out ----------------------------------------------------------------------

## In if more of his are inside than round it; he counts for three.
func _pick() -> bool:
	if comes_back():
		return false
	var inside: int = 0
	var outside: int = 0
	var him: KitTaln = _run.taln()
	var who: Array[Vector3] = []
	if him.in_reach():
		for i in 3:
			who.append(him.global_position)
	for unit in _run.units_near(stone.global_position, tuning.out_to):
		who.append(unit.global_position)
	for at in who:
		if _off(at) < ring:
			inside += 1
		elif _off(at) < tuning.out_to:
			outside += 1
	if inside + outside == 0:
		return false
	goes_in = inside > outside if inside != outside else _run.rng.randf() < 0.5
	runs += 1
	_next(MARKS, tuning.warns)
	_run.sounds.play_until(&"marks", stone.global_position, tuning.warns, KitSounds.MARK_LASTS)
	marked.emit(goes_in)
	return true


func _goes() -> void:
	_run.fx.hide_wheel(stone)
	var middle: Vector3 = stone.global_position
	_ring_to = tuning.closed if goes_in else tuning.flown
	_next(STANDS, tuning.stands)
	_run.fx.ring(middle, zone().y, KitLook.foe_light(), 0.3)
	_run.sounds.play(&"nine_go", middle)
	_run.shake(clampf(0.8 - _off(_run.taln().global_position) / 40.0, 0.0, 0.5))
	for i in NINE:
		if stone.nine[i]:
			_run.fx.puff(middle + way_of(i) * _ring_to + Vector3.UP * 0.3, 6, KitLook.PALETTE.color(&"bone"), 7.0, 0.28)
	var him: KitTaln = _run.taln()
	if him.in_reach() and him.global_position.y < tuning.over_it and _is_in_zone(him.global_position, HIM) and not him.health.is_invulnerable():
		_him_left = tuning.again
		_strike_him(tuning.strikes, _out(him.global_position) * tuning.flings + Vector3.UP * tuning.flings_up, 0.6)
	for unit in _run.units_near(middle, tuning.out_to + 1.0):
		if _is_in_zone(unit.global_position):
			var out: Vector3 = _out(unit.global_position)
			if _strike(unit, tuning.strikes_allies) and unit.sort != GIANT:
				unit._move(out * 2.5)
	for tower in _run.towers_near(middle, tuning.out_to):
		if _is_in_zone(tower.global_position):
			_strike(tower, tuning.strikes_allies)
	went.emit(goes_in)
	# A wall there takes all of it.
	for block in _run.blocks_near(middle, tuning.out_to):
		if _is_in_zone(block.global_position):
			_stick(WALL, _all_of(block))
			return
	_open_eyes(tuning.stands)


func _open_eyes(seconds: float) -> void:
	for i in stone.eyes.size():
		stone.open_an_eye(i, seconds)


# --- stuck ---------------------------------------------------------------------------

func _stick(by: StringName, held: Array[Node3D]) -> void:
	stucks[by] = stucks.get(by, 0) + 1
	_held = held
	_run.fx.hide_wheel(stone)
	_next(STUCK, tuning.stuck_giant if by == GIANT else tuning.stuck)
	_ring_to = ring
	_open_eyes(left)
	var at: Vector3 = held[0].global_position
	if by == GIANT:
		(held[0] as KitUnit).take_damage(tuning.giant_pays)
	else:
		stone.hurt(tuning.wall_damage * _run.earth().power(), at)
	_run.fx.puff(at + Vector3.UP, 26, KitLook.PALETTE.color(&"bone"), 9.0, 0.32)
	_run.sounds.play(&"rams", at)
	_run.shake(clampf(0.7 - _off(_run.taln().global_position) / 40.0, 0.0, 0.5))
	_run.clock.stop(0.08)
	got_stuck.emit(by)


## Through what kept them, and round the other way.
func _gets_free() -> void:
	for one in _held:
		if one is KitBlock:
			(one as KitBlock).take_damage(9999.0)
		elif one is KitTower:
			(one as KitTower).take_damage(tuning.strikes_allies * 2.0)
	_held.clear()
	_free = tuning.free_for
	way = -way
	_goes_on()
