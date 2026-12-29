class_name KitPillars
extends RefCounted
## The pillars he brings down on the four-kit run (P2-66, spec v1.81). He comes
## into one fast enough, or pushes a wall into it, and it breaks over its foot and
## falls that way, on whoever is behind it, and its pieces go on along the ground. They lie
## there for a while, then the ground takes them back and it grows again. This says when and on whom; KitPlace draws
## it. A layout can say that its pillars don't fall (KitMapLayout.pillars_fall).

## It has begun to go over, that way.
signal broke(stone: KitStone, toward: Vector3)
## It lies there: from its foot to its top, and how many were under it.
signal landed(from: Vector3, to: Vector3, hits: int)
## Its pieces lie still, and so many were struck by it in all.
signal settled(hits: int)
signal grew(stone: KitStone)

enum { FALLING, LYING, GROWING }

## No constant: what is read off one is fixed when the script is built, and a
## what-if of the bot (--set=pillar.<key>) would change nothing.
static var tuning: KitPillarTuning = preload("res://data/tuning/kits/kit_pillar_tuning.tres")


class Fallen:
	var stone: KitStone
	var toward: Vector3
	## Whose blow it was: what it does counts as that kit's.
	var by: Kit
	var step: int = FALLING
	## Seconds in this step.
	var clock: float = 0.0
	## Whom it has struck already, and how far its pieces have come.
	var met: Dictionary[int, bool] = {}
	var rolled: float = 0.0


## The ones that don't stand.
var fallen: Array[Fallen] = []
## How many he brought down in this run, and how many of them were under one.
var count: int = 0
var under: int = 0

var _run: KitRun


func _init(of: KitRun) -> void:
	_run = of


func reset() -> void:
	count = 0
	under = 0
	while not fallen.is_empty():
		_stand(fallen[-1])


func stands(stone: KitStone) -> bool:
	return not fallen.any(func(one: Fallen) -> bool: return one.stone == stone)


## Whether it comes down if he, or his wall, comes into it like this.
func would_fall(stone: Object, going: Vector3) -> bool:
	var pillar := stone as KitStone
	return tuning.on and _run.layout.pillars_fall and pillar != null and pillar.radius > 0.0 \
			and Vector2(going.x, going.z).length() >= tuning.speed and stands(pillar)


## Where it goes over, from its foot to its top, and on to where its pieces stop.
static func line_of(stone: KitStone, toward: Vector3) -> Array[Vector3]:
	var line: Array[Vector3] = _under(stone, toward)
	return [line[0], line[1] + toward * tuning.rolls]


## How far to each side of that line it reaches, so far from the pillar's middle:
## its pieces come apart.
static func reach_at(stone: KitStone, off: float) -> float:
	return lerpf(tuning.wide, tuning.rolls_wide, clampf(off / (_tall(stone) + tuning.rolls), 0.0, 1.0))


## Whether somebody there is struck by it, between so far and so far off.
static func is_under(stone: KitStone, toward: Vector3, at: Vector3, near: float = 0.0, far: float = INF) -> bool:
	var off := Vector3(at.x - stone.global_position.x, 0.0, at.z - stone.global_position.z)
	var along: float = off.dot(toward)
	return along >= near and along <= minf(far, _tall(stone) + tuning.rolls) and (off - toward * along).length() <= reach_at(stone, along)


## From its middle to where its top comes down.
static func _tall(stone: KitStone) -> float:
	return stone.height - tuning.stump + stone.radius


static func _under(stone: KitStone, toward: Vector3) -> Array[Vector3]:
	var foot: Vector3 = stone.global_position
	foot.y = 0.0
	return [foot + toward * stone.radius, foot + toward * _tall(stone)]


func strike(stone: KitStone, going: Vector3, by: Kit) -> void:
	var one := Fallen.new()
	one.stone = stone
	one.by = by
	one.toward = Vector3(going.x, 0.0, going.z).normalized()
	fallen.append(one)
	count += 1
	stone.cut(tuning.stump)
	broke.emit(stone, one.toward)
	var at: Vector3 = stone.global_position
	_run.fx.puff(at + Vector3.UP * tuning.stump, 18, KitLook.PALETTE.color(&"bone"), 6.0, 0.26)
	_run.sounds.play(&"broke", at, 0.6, 1.25)


func tick(delta: float) -> void:
	for one: Fallen in fallen.duplicate():
		one.clock += delta
		match one.step:
			FALLING:
				if one.clock >= tuning.seconds:
					_next(one, LYING)
					_come_down(one)
			LYING:
				if one.rolled < tuning.rolls:
					_roll(one)
				var off: Vector3 = _run.taln().global_position - one.stone.global_position
				if one.clock >= tuning.lies and Vector2(off.x, off.z).length() > one.stone.radius + tuning.room:
					_next(one, GROWING)
					_run.sounds.play(&"raise", one.stone.global_position, 0.35, 0.8)
			GROWING:
				if one.clock >= tuning.grows:
					_stand(one)


## How far it is with what it does now, 0 to 1.
static func share_of(one: Fallen) -> float:
	match one.step:
		FALLING:
			return clampf(one.clock / tuning.seconds, 0.0, 1.0)
		GROWING:
			return clampf(one.clock / tuning.grows, 0.0, 1.0)
	return clampf(one.clock / tuning.lies, 0.0, 1.0)


func _next(one: Fallen, step: int) -> void:
	one.step = step
	one.clock = 0.0


func _stand(one: Fallen) -> void:
	fallen.erase(one)
	one.stone.cut(one.stone.height)
	grew.emit(one.stone)


## Whoever is under it, and whatever stone it meets.
func _come_down(one: Fallen) -> void:
	var line: Array[Vector3] = _under(one.stone, one.toward)
	var from: Vector3 = line[0]
	var to: Vector3 = line[1]
	var hits: int = _strike_between(one, 0.0, _tall(one.stone), tuning.damage)
	for stone: KitFoeStone in _run.foe_stones():
		var there: Vector3 = stone.global_position
		there.y = 0.0
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(there, from, to)
		if near.distance_to(there) < stone.radius + tuning.wide * 0.5:
			stone.hurt(tuning.stone_damage * one.by.power(), near)
	for share: float in [0.15, 0.5, 0.85]:
		_run.fx.puff(from.lerp(to, share) + Vector3.UP * 0.4, 16, KitLook.PALETTE.color(&"bone"), 6.5, 0.3, 0.8)
	_run.shake(0.45)
	_run.sounds.play(&"land", (from + to) * 0.5, 0.9, 0.7)
	landed.emit(from, to, hits)


## Its pieces, going on: fast at first.
func _roll(one: Fallen) -> void:
	var to: Vector3 = _under(one.stone, one.toward)[1]
	var share: float = clampf(one.clock / tuning.rolls_for, 0.0, 1.0)
	var far: float = tuning.rolls * (1.0 - pow(1.0 - share, 2.0))
	_strike_between(one, _tall(one.stone) + one.rolled, _tall(one.stone) + far, tuning.rolls_damage)
	one.rolled = far
	if share >= 1.0:
		one.rolled = tuning.rolls
		settled.emit(one.met.size())
		if one.met.size() > 1:
			_run.pop(KitText.UNDER_IT % one.met.size(), to + Vector3.UP * 2.0)


## Everybody between so far and so far from its foot whom it hasn't struck yet.
func _strike_between(one: Fallen, near: float, far: float, amount: float) -> int:
	var foot: Vector3 = one.stone.global_position
	var hits: int = 0
	for slot: int in _run.swarm().indices_in_radius(foot + one.toward * (near + far) * 0.5, (far - near) * 0.5 + tuning.rolls_wide):
		var at: Vector3 = _run.swarm().get_enemy_position(slot)
		if one.met.has(slot) or at.y > 3.0 or not is_under(one.stone, one.toward, at, near, far):
			continue
		one.met[slot] = true
		hits += 1
		var side: Vector3 = Vector3(at.x - foot.x, 0.0, at.z - foot.z).slide(one.toward).normalized()
		one.by.swarm.lift_enemy(slot, tuning.lift)
		one.by.swarm.strike(slot, amount * one.by.power(), Damage.Type.KINETIC, (side * 0.6 + one.toward).normalized() * tuning.push)
	under += hits
	return hits
