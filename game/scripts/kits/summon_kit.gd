class_name SummonKit
extends Kit
## Summoner on the four-kit run (P2-41, spec v1.54): he raises an army for
## motes and tells it where to stand and whom to go for.
##
## Left: a bolt; whoever it hits, the army goes for. Right: send; tapped, they
## go where he looks; held, they stand along the line he looks over, and bulls
## charge along it. Q: one more of whoever is scarcest. E: four or more bind
## into a giant. R: they all come back.

## He has bound a giant himself.
signal bound

const RAISE := &"raise"
const GIANT := &"giant"
const CALL := &"call"
const KINDS: Array[StringName] = [&"shield", &"hound", &"sling", &"bull", &"lantern"]
const UNITS: Dictionary[StringName, KitUnitTuning] = {
	&"shield": preload("res://data/tuning/kits/units/shield.tres"),
	&"hound": preload("res://data/tuning/kits/units/hound.tres"),
	&"sling": preload("res://data/tuning/kits/units/sling.tres"),
	&"bull": preload("res://data/tuning/kits/units/bull.tres"),
	&"lantern": preload("res://data/tuning/kits/units/lantern.tres"),
	&"giant": preload("res://data/tuning/kits/units/giant.tres"),
}
const PER_ROW := 7

@export var tuning: KitSummonTuning = preload("res://data/tuning/kits/kit_summon_tuning.tres")

var motes: float = 0.0
## Whoever he hit last: they go for it.
var marked: int = -1
var raised: int = 0
var lost: int = 0

var _bolt_left: float = 0.0
var _mark_left: float = 0.0
var _from: Variant = null
var _from_yaw: float = 0.0
## Whoever fell lately: {sort, at, left}.
var _fallen: Array[Dictionary] = []
## How they think (P2-162).
var ranks: KitRanks

var _auto_left: float = 0.0
var _auto_boss_left: float = 0.0
## Whether one of them is marked for him to change places with.
var _shows_one: bool = false


func _set_up() -> void:
	id = &"summon"
	order = [&"hound", CALL, &"sling", GIANT, &"bull", &"lantern"]
	keys = {RAISE: &"q", GIANT: &"e", CALL: &"r"}
	from_the_start = [RAISE]
	swarm.enemy_died.connect(_on_enemy_died)
	run.threw_himself.connect(_on_threw)
	ranks = KitRanks.new(self)


func _reset() -> void:
	motes = tuning.motes_start
	marked = -1
	raised = 0
	lost = 0
	_from = null
	_fallen.clear()
	ranks.reset()
	# He can raise from the start: without that he has nobody to tell.
	known[&"shield"] = true


func _on_enemy_died(type_id: StringName, _at: Vector3, rewarded: bool) -> void:
	if not owned or not rewarded or type_id == KitStory.NOT_THERE:
		return
	var worth: float = tuning.motes_per_kill
	if run.is_big(type_id):
		worth = tuning.motes_per_big
	elif type_id != run.walker.id:
		worth = tuning.motes_per_other
	motes = minf(tuning.motes_most, motes + worth)


# --- who there is ----------------------------------------------------------------

func army() -> Array[KitUnit]:
	var out: Array[KitUnit] = []
	for unit: KitUnit in run.units():
		if unit.army == self and not unit.is_free:
			out.append(unit)
	return out


## Places taken: a pack of hounds is one, a giant as many as those it is made of had.
func taken() -> float:
	var sum: float = 0.0
	for unit in army():
		if unit.sort == &"giant":
			for sort: StringName in unit.parts:
				sum += place_of(sort)
		else:
			sum += place_of(unit.sort)
	return sum


## What one of a kind takes up: a hound a third, as three come at once.
func place_of(sort: StringName) -> float:
	return 1.0 / maxf(UNITS[sort].count, 1.0)


func room() -> int:
	return tuning.room + tuning.room_per_step * step


func count(sort: StringName) -> int:
	return army().filter(func(u: KitUnit) -> bool: return u.sort == sort).size()


## The kind there is least of, for how many there should be.
func scarcest() -> StringName:
	var best: StringName = &"shield"
	var least: float = INF
	for sort in KINDS:
		if not known.get(sort, false):
			continue
		var has: float = float(count(sort)) / UNITS[sort].count / UNITS[sort].share
		if has < least:
			least = has
			best = sort
	return best


func cost_of(sort: StringName) -> float:
	return run.story.unit_cost(UNITS[sort].cost)


## One more of a kind (a pack, for hounds), beside him or at the Well.
func raise(sort: StringName, at_well: bool = false) -> bool:
	var def: KitUnitTuning = UNITS[sort]
	if motes < cost_of(sort) or taken() + 0.99 > room() or not taln.is_up():
		return false
	motes -= cost_of(sort)
	raised += 1
	var look: Vector3 = KitTaln.way(camera.yaw)
	for i in def.count:
		var at: Vector3 = taln.global_position + look * 3.0 + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.0, 1.0))
		if at_well:
			var place: int = army().filter(func(u: KitUnit) -> bool: return u.guards_well and u.sort == sort).size()
			at = run.well_at() + Vector3((place % 5 - 2) * 3.0 + (1.5 if sort == &"sling" else 0.0), 0.0,
					-(7.0 if sort == &"sling" else 11.0) - (place / 5) * 2.0)
		var unit: KitUnit = _stand(sort, run.open_near(at))
		unit.face = camera.yaw
		if at_well:
			unit.guards_well = true
			unit.order(unit.global_position, 0.0)
	run.sounds.play(&"getup", taln.global_position)
	return true


func _stand(sort: StringName, at: Vector3, hp_share: float = 1.0, body: int = -1) -> KitUnit:
	var unit: KitUnit = run.add_unit(sort, UNITS[sort], at, run.story.unit_seconds(), 1.0, body)
	unit.army = self
	unit.max_hp *= power()
	unit.hp = unit.max_hp * hp_share
	unit.crumbled.connect(_on_unit_gone)
	run.fx.ring(at, 1.4, color(), 0.3)
	run.fx.puff(at + Vector3.UP * 0.2, 6, color(), 4.0)
	run.hits.comes(at, color())
	return unit


func _on_unit_gone(structure: Structure, by_swarm: bool) -> void:
	var unit := structure as KitUnit
	ranks.forget(unit)
	if run.clears_away:
		return
	if unit.sort == &"giant":
		_apart(unit)
		return
	if run.figures.pieces:
		run.figures.pieces.card_apart(unit._card, unit.velocity)
	# Those of The Muster fall by themselves.
	if has_way(KitKnack.LAST) and (by_swarm or unit.lifetime_left <= 0.0):
		_last_blow(unit.global_position)
	if by_swarm:
		lost += 1
		_fallen.append({"sort": unit.sort, "at": unit.global_position, "left": tuning.fallen_seconds, "body": unit.body})
		run.fx.puff(unit.global_position + Vector3.UP * 0.6, 8, color(), 5.0)


## Whoever falls strikes everyone round him once more (KitKnack.LAST).
func _last_blow(at: Vector3) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	var was: StringName = counts_as(KitKnack.LAST)
	var hits: int = swarm.blast(at, how.last_radius, how.last_damage * power(), Damage.Type.KINETIC, how.last_push, how.last_lift, 2.5)
	run.worth.doing = was
	if hits >= how.worth_a_word:
		did.emit(KitKnack.LAST)
	run.fx.ring(at, how.last_radius, color(), 0.35)
	run.fx.puff(at + Vector3.UP * 0.8, 14, color(), 8.0)
	run.sounds.play(&"thud", at)


func fallen_near(at: Vector3, radius: float) -> Dictionary:
	var full: float = taken() - 0.01
	for one: Dictionary in _fallen:
		if (one.at as Vector3).distance_to(at) < radius and full + place_of(one.sort) <= room():
			return one
	return {}


func wake(one: Dictionary, by: KitUnit) -> void:
	_fallen.erase(one)
	var unit: KitUnit = _stand(one.sort, one.at, tuning.wake_share, one.body)
	if by.has_post:
		unit.order(one.at, by.post_face)
		unit.is_placed = by.is_placed
	run.fx.streak(by.global_position + Vector3.UP * 2.0, (one.at as Vector3) + Vector3.UP * 0.5, color(), 0.08, 0.4)


func has_room(sort: StringName) -> bool:
	return taken() - 0.01 + place_of(sort) <= room()


## One he left here on an earlier run (KitRemains) gets up.
func stand_again(sort: StringName, at: Vector3, hp_share: float, body: int = -1) -> KitUnit:
	var unit: KitUnit = _stand(sort, at, hp_share, body)
	unit.face = camera.yaw
	run.sounds.play(&"getup", at)
	return unit


# --- his buttons -----------------------------------------------------------------

func press(button: StringName) -> void:
	match button:
		RIGHT:
			_from = _aim()
			_from_yaw = camera.yaw
		RAISE:
			if not lacks(RAISE).is_empty():
				run.say(lacks(RAISE))
			elif raise(scarcest()):
				used.emit(RAISE, false)
		GIANT:
			if is_ready(GIANT):
				if bind():
					bound.emit()
					used.emit(GIANT, false)
				else:
					run.say(KitText.GIANT_NEEDS)
		CALL:
			if knows(CALL) and not lacks(CALL).is_empty():
				run.say(lacks(CALL))
			elif knows(CALL):
				for unit in army():
					unit.come_back()
				run.sounds.play(&"call", taln.global_position)
				if has_way(KitKnack.MUSTER) and is_ready(CALL):
					muster()
				used.emit(CALL, false)


func lacks(ability: StringName) -> String:
	match ability:
		RIGHT, CALL:
			return KitText.NOBODY if army().is_empty() and not (ability == CALL and has_way(KitKnack.MUSTER) and is_ready(CALL)) else ""
		RAISE:
			if taken() + 0.99 > room():
				return KitText.ARMY_FULL
			var cost: float = cost_of(scarcest())
			return KitText.counted(KitText.NO_MOTES % ceili(cost)) if motes < cost else ""
		GIANT:
			return KitText.GIANT_NEEDS if _for_a_giant(false).is_empty() else ""
	return ""


## He can call them back whether or not as many more come with it again (KitKnack.MUSTER).
func again(ability: StringName) -> bool:
	if ability != CALL or is_ready(CALL):
		return false
	press(CALL)
	return true


## Twelve more, before him in two rows, for a while. They cost nothing and take up no
## room (KitKnack.MUSTER).
func muster() -> void:
	var how: KitKnackTuning = KitKnack.tuning
	cool(CALL, how.muster_cooldown)
	var look: Vector3 = KitTaln.way(camera.yaw)
	var across: Vector3 = look.rotated(Vector3.UP, PI * 0.5)
	var beside: int = ceili(how.muster / 2.0)
	for i in how.muster:
		var sort: StringName = &"shield" if i < beside else &"sling"
		var at: Vector3 = taln.global_position + look * (how.muster_off - (0.0 if i < beside else 3.0)) + across * (i % beside - (beside - 1) * 0.5) * how.muster_apart
		var unit: KitUnit = run.add_unit(sort, UNITS[sort], run.open_near(run.within_map(at, 1.0)), how.muster_seconds)
		unit.is_free = true
		unit.worth_as = KitTree.key(id, KitKnack.MUSTER)
		unit.road = -1
		unit.max_hp *= power()
		unit.hp = unit.max_hp
		unit.face = camera.yaw
		unit.order(unit.global_position, 0.0)
		run.hits.comes(unit.global_position, color())
	run.fx.ring(taln.global_position, how.muster_off + 2.0, color(), 0.5)
	run.sounds.play(&"getup", taln.global_position)
	run.shake(0.2)
	did.emit(KitKnack.MUSTER)


func release(button: StringName) -> void:
	if button != RIGHT or _from == null:
		return
	var a: Vector3 = _from
	var b: Vector3 = _aim()
	_from = null
	run.fx.hide_places()
	if send(a, b, true) == 0:
		run.say(KitText.NOBODY)
	else:
		used.emit(RIGHT, false)


## The soldier he would change places with, if he looks at one (KitKnack.SWAP).
func he_looks_at() -> KitUnit:
	var how: KitKnackTuning = KitKnack.tuning
	var eye: Camera3D = camera.view_camera()
	var from: Vector3 = eye.global_position
	var dir: Vector3 = (camera.aim_point(how.swap_range) - from).normalized()
	var best: KitUnit = null
	var least: float = how.swap_off
	for unit: KitUnit in run.units():
		if unit.hp <= 0.0 or unit.global_position.distance_to(taln.global_position) < how.swap_nearest \
				or unit.global_position.distance_to(taln.global_position) > how.swap_range:
			continue
		var to: Vector3 = unit.global_position + Vector3.UP - from
		var along: float = to.dot(dir)
		var off: float = (to - dir * along).length()
		if along > 0.0 and off < least:
			least = off
			best = unit
	return best


func instead_of_leap() -> bool:
	if not has_way(KitKnack.SWAP):
		return false
	var with: KitUnit = he_looks_at()
	if with == null:
		return false
	change_places(with)
	return true


func change_places(with: KitUnit) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	var here: Vector3 = taln.global_position
	var there: Vector3 = with.global_position
	run.fx.puff(here + Vector3.UP, 14, color(), 6.0)
	with.global_position = run.open_near(here)
	with.reset_physics_interpolation()
	taln.global_position = taln.room_near(there)
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()
	taln.leap_left = how.swap_cooldown
	taln.keep_safe(0.3)
	art = arts[KitKnack.SWAP]
	var was: StringName = counts_as(KitKnack.SWAP)
	swarm.blast(there, how.swap_radius, how.swap_damage * power(), Damage.Type.KINETIC, how.swap_push, 4.0, 2.0)
	run.worth.doing = was
	art = 0
	run.fx.ring(there, how.swap_radius, color(), 0.35)
	run.fx.puff(there + Vector3.UP, 20, color(), 8.0)
	run.sounds.play(&"call", there)
	run.shake(0.2)
	did.emit(KitKnack.SWAP)


func let_go() -> void:
	_from = null
	if run:
		run.fx.hide_places()


func _aim() -> Vector3:
	return run.within_map(camera.ground_point(tuning.send_range), 1.0)


func _in_hand(_delta: float) -> void:
	if run.hands.held(LEFT):
		bolt()


func shows() -> void:
	if _from != null:
		var places: Array[Vector3] = []
		for one: Dictionary in plan(_from, _aim()):
			places.append(one.at)
		run.fx.show_places(places, 0.55, color())
		_shows_one = false
	elif has_way(KitKnack.SWAP):
		var one: KitUnit = he_looks_at() if taln.leap_left <= 0.0 and taln.state == KitTaln.State.GROUND else null
		if one:
			run.fx.show_places([KitLook.seen(one)] as Array[Vector3], 1.1, color())
		elif _shows_one:
			run.fx.hide_places()
		_shows_one = one != null


# --- the bolt --------------------------------------------------------------------

func bolt() -> bool:
	if _bolt_left > 0.0 or not taln.in_reach():
		return false
	_bolt_left = tuning.bolt_interval / (1.0 + 0.1 * step)
	var aimed: Dictionary = run.ride.at_neck(run.aim(tuning.bolt_range, tuning.bolt_pad))
	var look: Vector3 = KitTaln.way(camera.yaw)
	var from: Vector3 = taln.global_position + Vector3.UP * 1.3 + look * 0.5
	# It strikes who is near enough to its way (bolt_pad): it goes to them, and the light with it.
	var there: Vector3 = aimed.point
	if aimed.slot >= 0:
		there = run.hits.on_body(aimed.slot, there, look)
	if run.hits.tuning.on:
		run.hits.bolt(run.hits.hand(), there, color())
	else:
		run.fx.streak(from, aimed.point, color(), 0.06, 0.18)
	run.sounds.play(&"bolt", from)
	if aimed.slot >= 0:
		var slot: int = aimed.slot
		art = arts[LEFT]
		var fell: bool = swarm.strike(slot, tuning.bolt_damage * power(), Damage.Type.KINETIC, look * 4.0)
		art = 0
		run.feel.blow(&"bolt", 1, int(fell))
		if not fell:
			mark(slot)
			if has_way(KitKnack.SICK):
				if swarm.infect_enemy(slot, 1):
					run.worth.add(KitTree.key(id, KitKnack.SICK))
					did.emit(KitKnack.SICK)
		if run.hits.tuning.on:
			run.hits.strikes(&"bolt", there, look, color(), fell)
		else:
			run.fx.puff(aimed.point, 5, color(), 4.0, 0.12, 0.4)
	elif aimed.stone:
		run.hits.strikes(&"bolt", aimed.point, -look, color())
		(aimed.stone as KitFoeStone).hurt(tuning.bolt_stone * power(), aimed.point)
		run.feel.blow(&"bolt")
	used.emit(LEFT, false)
	return true


## They go for this one.
func mark(slot: int) -> void:
	marked = slot
	_mark_left = tuning.mark_seconds


# --- where they stand ------------------------------------------------------------

## Whom he sends there. Whoever stands at the Well stays there until he calls them (P2-158),
## or he could never leave some behind; but for a place at the Well itself, or if there is
## nobody else.
func who_goes(to: Vector3) -> Array[KitUnit]:
	var others: Array[KitUnit] = army().filter(func(u: KitUnit) -> bool: return not is_at_well(u))
	return army() if others.is_empty() or to.distance_to(run.well_at()) < tuning.at_well else others


func is_at_well(unit: KitUnit) -> bool:
	return unit.has_post and not unit.charging and unit.post.distance_to(run.well_at()) < tuning.at_well


## Who goes where: {unit, at, face, to} (to: a bull's charge).
func plan(a: Vector3, b: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var drawn: bool = Vector2(b.x - a.x, b.z - a.z).length() > 3.0
	var middle: Vector3 = (a + b) * 0.5 if drawn else b
	var all: Array[KitUnit] = who_goes(middle)
	if all.is_empty():
		return out
	var bearing: float = camera.yaw if camera.view == KitCamera.View.BEHIND else 0.0
	if drawn:
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		var out_way := Vector3(-along.z, 0.0, along.x)
		if out_way.dot(KitTaln.way(bearing)) < 0.0:
			out_way = -out_way
		bearing = KitTaln.bearing_of(out_way)
	var ahead: Vector3 = KitTaln.way(bearing)
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	var rows: Array[Array] = [[], [], [], []]
	var bulls: int = 0
	for unit in all:
		if drawn and unit.sort == &"bull":
			var way := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
			var side: Vector3 = Vector3(-way.z, 0.0, way.x) * (ceilf(bulls * 0.5) * (2.2 if bulls % 2 else -2.2))
			bulls += 1
			out.append({"unit": unit, "at": a + side, "face": KitTaln.bearing_of(way), "to": b + side})
			continue
		rows[unit.def.row].append(unit)
	var back: float = 0.0
	var is_front: bool = true
	for row: Array in rows:
		if row.is_empty():
			continue
		var gap: float = maxf(tuning.row_gap, (row[0] as KitUnit).def.radius * 2.3)
		if drawn and is_front and row.size() > 1:
			gap = maxf(gap, Vector2(b.x - a.x, b.z - a.z).length() / (row.size() - 1))
		row.sort_custom(func(p: KitUnit, q: KitUnit) -> bool:
			return p.global_position.dot(right) < q.global_position.dot(right))
		for i in row.size():
			var at: Vector3 = middle + right * (i - (row.size() - 1) * 0.5) * gap - ahead * back
			out.append({"unit": row[i], "at": run.within_map(at, 0.8), "face": bearing})
		back += tuning.row_depth
		is_front = false
	return out


## by_him: they stay there, whatever the kit does by itself.
func send(a: Vector3, b: Vector3, by_him: bool = false) -> int:
	var places: Array[Dictionary] = plan(a, b)
	for one: Dictionary in places:
		var unit: KitUnit = one.unit
		unit.guards_well = false
		unit.is_placed = by_him
		if one.has("to"):
			unit.charge(one.at, one.to)
		else:
			unit.order(one.at, one.face)
	if not places.is_empty():
		run.fx.ring(b, 1.8, color(), 0.35)
		run.sounds.play(&"told", taln.global_position)
	return places.size()


## Whoever has no post walks in front of him, in rows; with another kit in his
## hand, to either side of him and behind.
func _give_slots() -> void:
	if not in_hand:
		_give_flanks()
		return
	var look: Vector3 = KitTaln.way(camera.yaw)
	var right := Vector3(-look.z, 0.0, look.x)
	var i: int = 0
	for unit in army():
		if unit.has_post:
			continue
		var row: int = i / PER_ROW
		var side: float = (i % PER_ROW - (PER_ROW - 1) * 0.5) * 1.6
		var ahead: float = tuning.ahead - row * 1.8 - (3.0 if row > 2 else 0.0)
		unit.slot_at = run.within_map(taln.global_position + look * ahead + right * side, 0.8)
		unit.slot_at.y = 0.0
		unit.slot_face = camera.yaw
		i += 1


## Each keeps to the side it is on.
func _give_flanks() -> void:
	var sense: KitSense = run.sense
	var beside: Array[KitUnit] = army().filter(func(u: KitUnit) -> bool: return not u.has_post)
	beside.sort_custom(func(a: KitUnit, b: KitUnit) -> bool:
		return sense.ahead_and_aside(a.global_position).y < sense.ahead_and_aside(b.global_position).y)
	for i in beside.size():
		var left: bool = i < beside.size() / 2.0
		var n: int = i if left else beside.size() - 1 - i
		var aside: float = sense.tuning.flank + (n % 3) * sense.tuning.flank_gap
		beside[i].slot_at = sense.spot(0.6 - (n / 3) * 1.7 - (n % 3) * 0.9, -aside if left else aside)
		beside[i].slot_face = camera.yaw


## Who would be one: enough of them close together, or nobody.
func _for_a_giant(loose_only: bool) -> Array[KitUnit]:
	var all: Array[KitUnit] = _loose() if loose_only else army().filter(func(u: KitUnit) -> bool: return u.sort != &"giant" and not u.guards_well)
	var close: Array[KitUnit] = _closest_lot(all) if not all.is_empty() else all
	return close if close.size() >= tuning.giant_least else ([] as Array[KitUnit])


# --- the giant -------------------------------------------------------------------

## loose_only: whoever he has placed stays out of it.
func bind(loose_only: bool = false) -> bool:
	var close: Array[KitUnit] = _for_a_giant(loose_only)
	if close.is_empty() or not taln.is_up():
		return false
	var middle := Vector3.ZERO
	for unit in close:
		middle += unit.global_position / close.size()
	var hp: float = 0.0
	var parts: Array[StringName] = []
	for unit in close:
		hp += unit.hp
		parts.append(unit.sort)
	var first: KitUnit = close[0]
	var posted: bool = first.has_post
	var post: Vector3 = first.post
	var placed: bool = first.is_placed
	for unit in close:
		run.fx.streak(unit.global_position + Vector3.UP, middle + Vector3.UP * 2.0, color(), 0.12, 0.35)
		run.lose_unit(unit)
	var giant: KitUnit = run.add_unit(&"giant", UNITS[&"giant"], run.open_near(middle), tuning.giant_seconds,
			clampf(0.75 + parts.size() * 0.045, 0.9, 1.7))
	giant.army = self
	giant.max_hp = hp * tuning.giant_hp_mult
	giant.hp = giant.max_hp
	giant.parts = parts
	giant.crumbled.connect(_on_unit_gone)
	if posted:
		giant.order(post, 0.0)
		giant.is_placed = placed
	cool(GIANT, tuning.giant_cooldown)
	run.fx.ring(middle, 4.0, color(), 0.5)
	run.hits.rises([middle] as Array[Vector3], 1.8)
	run.hits.comes(middle, color(), 2.0)
	run.sounds.play(&"giant", middle)
	run.shake(0.3)
	return true


## The most of them that stand together, wherever the others are; of two such lots the one nearer to him.
func _closest_lot(all: Array[KitUnit]) -> Array[KitUnit]:
	var best: Array[KitUnit] = []
	var off: float = INF
	for one in all:
		var lot: Array[KitUnit] = all.filter(func(u: KitUnit) -> bool: return u.global_position.distance_to(one.global_position) < tuning.giant_radius)
		var away: float = one.global_position.distance_to(taln.global_position)
		if lot.size() > best.size() or (lot.size() == best.size() and away < off):
			best = lot
			off = away
	return best


func _apart(giant: KitUnit) -> void:
	var share: float = clampf(giant.hp / maxf(giant.max_hp, 1.0), 0.15, 1.0)
	for i in giant.parts.size():
		var out: float = sqrt(i + 1.0) * 0.8
		var at: Vector3 = giant.global_position + Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * out
		var unit: KitUnit = _stand(giant.parts[i], run.open_near(at), share)
		if giant.has_post:
			unit.order(unit.global_position, giant.face)
			unit.is_placed = giant.is_placed


# --- every frame -----------------------------------------------------------------

func _tick(delta: float) -> void:
	_bolt_left = maxf(0.0, _bolt_left - delta)
	_mark_left = maxf(0.0, _mark_left - delta)
	if marked >= 0 and (_mark_left <= 0.0 or not swarm.is_enemy_alive(marked)):
		marked = -1
	if not owned:
		return
	motes = minf(tuning.motes_most, motes + tuning.motes_per_second * delta)
	for one: Dictionary in _fallen:
		one.left -= delta
	_fallen = _fallen.filter(func(one: Dictionary) -> bool: return one.left > 0.0)
	_give_slots()
	ranks.tick(delta)
	_keep_apart()
	for unit in army():
		if unit.sort == &"sling":
			var beside: bool = not run.blocks_near(unit.global_position, 3.0).is_empty()
			unit.far_mult = 1.45 if beside else 1.0
			unit.quick_mult = 0.6 if beside else 1.0


## They don't stand in each other.
func _keep_apart() -> void:
	var all: Array[KitUnit] = run.units()
	for i in all.size():
		var one: KitUnit = all[i]
		for j in range(i + 1, all.size()):
			var other: KitUnit = all[j]
			var gap: Vector3 = one.global_position - other.global_position
			gap.y = 0.0
			var want: float = one.radius_now() + other.radius_now() + 0.1
			if gap.length_squared() >= want * want:
				continue
			var off: float = maxf(gap.length(), 0.01)
			var by: Vector3 = (gap / off if off > 0.02 else Vector3.RIGHT) * (want - off) * 0.2
			one._move(by)
			other._move(-by)


## He throws himself, and the hounds at his side run after him.
func _on_threw(at: Vector3) -> void:
	for unit in army():
		if unit.sort == &"hound" and not unit.has_post and unit.global_position.distance_to(at) < tuning.rush_radius:
			unit.rush_left = tuning.rush_seconds


# --- on its own ------------------------------------------------------------------

## Shields and slings come up at the Well and stay there; the others come up
## at his side, hounds first while somebody throws at him. Once the breaker
## walks they go for it, all but those he has placed himself.
func help(delta: float) -> void:
	_auto_left -= delta
	_auto_boss_left -= delta
	if _auto_left > 0.0 or taln.state != KitTaln.State.GROUND:
		return
	_auto_left = tuning.auto_interval
	var sort: StringName = scarcest()
	if known.get(&"hound", false) and count(&"hound") < tuning.auto_hounds and _is_thrown_at():
		sort = &"hound"
	if taken() + 0.99 <= tuning.auto_room and raise(sort, sort == &"shield" or sort == &"sling"):
		used.emit(RAISE, true)
	if run.breaker_walks and not run.breaker.is_down and _auto_boss_left <= 0.0:
		_auto_boss_left = 2.0
		_go_for_breaker()
	if knows(GIANT) and is_ready(GIANT) and _loose().size() >= tuning.auto_giant_at:
		var middle: Vector3 = taln.global_position
		if run.foe_stone_near(middle, 16.0) or swarm.find_nearest_index_of_tier(middle, 13.0, 1) >= 0:
			if by_itself(GIANT, bind.bind(true)):
				used.emit(GIANT, true)


## Whoever he hasn't placed, and who doesn't guard the Well.
func _loose() -> Array[KitUnit]:
	return army().filter(func(u: KitUnit) -> bool: return u.sort != &"giant" and not u.guards_well and not u.is_placed)


func _is_thrown_at() -> bool:
	for slot: int in near(taln.global_position, tuning.auto_hound_range):
		var type: SwarmType = swarm.get_enemy_type(slot)
		if type and type.throw_range > 0.0:
			return true
	return false


## Before it on the road it walks, to the left and right of the middle, so that
## he still sees it between them. Whoever stands well there already stays: one
## who has to walk doesn't throw.
func _go_for_breaker() -> void:
	var stone: KitFoeStone = run.breaker
	var way: Vector3 = run.breaker_way
	var right := Vector3(-way.z, 0.0, way.x)
	var sides: Dictionary[bool, int] = {true: 0, false: 0}
	for unit in army():
		if unit.is_placed or unit.sort == &"lantern":
			continue
		var is_far: bool = unit.def.throws
		var ahead: float = tuning.auto_boss_far if is_far else tuning.auto_boss_near
		var gap: float = stone.gap_to(unit.post)
		var is_before: bool = (unit.post - stone.global_position).dot(way) > 0.0
		if unit.has_post and not unit.guards_well and is_before and gap > ahead * 0.25 and gap < ahead + 3.0:
			continue
		var n: int = sides[is_far]
		sides[is_far] += 1
		var aside: float = (tuning.auto_boss_aside + (n / 2 % 2) * 1.5) * (1.0 if n % 2 == 0 else -1.0)
		var place: Vector3 = stone.global_position + way * (stone.radius + ahead + (n / 4) * 1.5) + right * aside
		place = run.open_near(run.within_map(Vector3(place.x, 0.0, place.z), 0.8))
		unit.guards_well = false
		unit.order(place, KitTaln.bearing_of(-way))


# --- out of his way --------------------------------------------------------------

## Whether they keep out of what he looks at: with another kit in his hand.
func _gives_way() -> bool:
	return not in_hand and camera.view == KitCamera.View.BEHIND


## Where one of them goes instead: out of a marked circle, or round behind him
## and not through what he aims at. INF: on to where it was going.
func detour(unit: KitUnit, to: Vector3) -> Vector3:
	var sense: KitSense = run.sense
	var me: Vector3 = unit.global_position
	var more: float = unit.radius_now() + sense.tuning.dodge
	if unit.sort != &"giant":
		var out: Variant = run.clear_of_marks(me, more)
		if out != null:
			return out
		var aside: Vector3 = ranks.out_from_under(unit)
		if aside != Vector3.INF:
			return aside
	if unit.has_post or not _gives_way() or not sense.is_shooting():
		return Vector3.INF
	var here: Vector2 = sense.ahead_and_aside(me)
	var there: Vector2 = sense.ahead_and_aside(to)
	var side: float = -1.0 if here.y < 0.0 else 1.0
	var half: float = sense.lane_half_at(here.x)
	if here.x > 0.0 and here.x < sense.tuning.keep_out and absf(here.y) < half:
		return sense.spot(here.x - 1.0, side * (half + 1.2))
	if here.x > -1.0 and here.x < sense.tuning.keep_out and there.y * side < 0.0 and there.x > -1.0:
		return sense.spot(-2.0, side * 1.2)
	return Vector3.INF


## What going for this one is worth to a follower, as metres it is nearer:
## whoever is on him first; whoever he aims at is his.
func fancy(unit: KitUnit, at: Vector3) -> float:
	if unit.has_post or not _gives_way():
		return 0.0
	var sense: KitSense = run.sense
	var off: float = at.distance_to(taln.global_position)
	var nearer: float = 12.0 if off < sense.tuning.close else 0.0
	if sense.is_shooting() and off > 4.0 and sense.in_lane(at, 0.8):
		return -INF if off < sense.tuning.keep_out else nearer - 14.0
	return nearer


func count_text() -> String:
	return KitText.counted(KitText.MOTES % [int(motes), ceili(taken() - 0.01), room()])

