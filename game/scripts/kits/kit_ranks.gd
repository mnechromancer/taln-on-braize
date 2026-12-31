class_name KitRanks
extends RefCounted
## How his army thinks (P2-162, spec v2.73): they share out whom they go for, a
## shield steps between him and a big one, or before the Well, whoever is badly hurt
## goes to a lantern until it is mended, slings don't throw where a stone is on its
## way already, and whoever can steps out from under one of theirs.
##
## None of it goes against him: whoever he has placed stays there, whoever he hit is
## still the one they all go for, and with another kit in his hand nobody steps into
## what he looks at.

## One stands before him, or before the Well, and one is on its feet again.
signal covered(unit: KitUnit)
signal mended(unit: KitUnit)

static var tuning: KitRanksTuning = preload("res://data/tuning/kits/kit_ranks_tuning.tres")

var kit: SummonKit
var run: KitRun
var swarm: SwarmServer
## Who stands before whom: the shield -> the slot of the one it is about, or PACK.
var covers: Dictionary[KitUnit, int] = {}
## Those of them that stand before the Well and not before him.
var at_well: Dictionary[KitUnit, bool] = {}
## How many there were in this run.
var many_covered: int = 0
var many_mended: int = 0
var many_ducked: int = 0

const PACK := -2

var _think_in: float = 0.0
var _taken: Dictionary[int, int] = {}
var _ducks: Dictionary[KitUnit, bool] = {}


func _init(of: SummonKit) -> void:
	kit = of
	run = kit.run
	swarm = kit.swarm


func reset() -> void:
	covers.clear()
	at_well.clear()
	_taken.clear()
	_ducks.clear()
	_think_in = 0.0
	many_covered = 0
	many_mended = 0
	many_ducked = 0


## He is gone: nobody asks him again.
func forget(unit: KitUnit) -> void:
	covers.erase(unit)
	at_well.erase(unit)
	_ducks.erase(unit)


func tick(delta: float) -> void:
	if not tuning.on:
		return
	_think_in -= delta
	if _think_in <= 0.0:
		_think_in = tuning.thinks_every
		var army: Array[KitUnit] = kit.army()
		_count(army)
		_look_after(army)
		_who_covers(army)
	_put_them()


# --- whom they go for ------------------------------------------------------------

func _count(army: Array[KitUnit]) -> void:
	_taken.clear()
	for unit in army:
		var slot: int = unit.after()
		if slot >= 0:
			_taken[slot] = _taken.get(slot, 0) + 1


## One of them has thought again: the next one to look knows it.
func goes_for(was: int, now: int) -> void:
	if _taken.has(was):
		_taken[was] -= 1
	if now >= 0:
		_taken[now] = _taken.get(now, 0) + 1


## What going for this one is worth to it, as metres it is nearer: not where others
## are at it already, and a big one is the shields'.
func worth(unit: KitUnit, slot: int) -> float:
	if not tuning.on:
		return 0.0
	var others: int = _taken.get(slot, 0) - (1 if unit.after() == slot else 0)
	if _is_big(slot):
		match unit.sort:
			&"shield":
				return tuning.big_shield - tuning.crowded * maxi(0, others - 1)
			&"hound":
				return -tuning.big_hound
		return 0.0
	return -tuning.crowded * others


## What a sling's stone is worth there, over how many it would hit.
func worth_a_stone(slot: int, at: Vector3) -> float:
	if not tuning.on:
		return 0.0
	var is_worth: float = -tuning.shot_less * run.shots.on_their_way(&"shot", at, tuning.shot_near)
	if _is_big(slot):
		is_worth += tuning.shot_big
	var type: SwarmType = swarm.get_enemy_type(slot)
	if type and type.throw_range > 0.0:
		is_worth += tuning.shot_thrower
	if _has_well() and at.distance_to(run.well_at()) < tuning.near_well:
		is_worth += tuning.shot_well
	return is_worth


func _is_big(slot: int) -> bool:
	var type: SwarmType = swarm.get_enemy_type(slot)
	return type != null and run.is_big(type.id)


func _has_well() -> bool:
	return run.layout.goal == KitMapLayout.Goal.WELL


# --- the badly hurt --------------------------------------------------------------

func _look_after(army: Array[KitUnit]) -> void:
	for unit in army:
		if unit.rests_at == null:
			if unit.hp < unit.max_hp * tuning.hurt and _may_go(unit):
				unit.rests_at = _lamp_near(army, unit)
		elif not is_instance_valid(unit.rests_at) or not unit.rests_at.is_inside_tree() or not _may_go(unit):
			unit.rests_at = null
		elif unit.hp >= unit.max_hp * tuning.whole:
			unit.rests_at = null
			many_mended += 1
			mended.emit(unit)
			run.story.talk.remark(KitTalk.MENDED, many_mended >= tuning.says_mended)


func _may_go(unit: KitUnit) -> bool:
	return not unit.charging and unit.sort != &"giant" and unit.sort != &"lantern"


## The nearest one it may go to. Whoever he placed himself, or who has gone out against
## a Thunderclast, stays where it is: only a lantern right beside its place will do.
func _lamp_near(army: Array[KitUnit], who: KitUnit) -> KitUnit:
	var stays: bool = who.has_post and not who.guards_well
	var at: Vector3 = who.post if stays else who.global_position
	var best: KitUnit = null
	var near: float = tuning.lamp_placed if stays else tuning.lamp
	for unit in army:
		var off: float = unit.global_position.distance_to(at)
		if unit.sort == &"lantern" and off < near:
			near = off
			best = unit
	return best


# --- before him ------------------------------------------------------------------

## A shield each between him and those big ones near him, the nearest first, and
## one between him and a pack that comes for him. The same before the Well.
func _who_covers(army: Array[KitUnit]) -> void:
	var before: Dictionary[KitUnit, int] = covers.duplicate()
	covers.clear()
	at_well.clear()
	var his: Array[KitUnit] = []
	var wells: Array[KitUnit] = []
	for unit in army:
		if unit.sort != &"shield" or unit.rests_at != null or unit.is_placed or unit.charging:
			continue
		if not unit.has_post:
			his.append(unit)
		elif unit.guards_well:
			wells.append(unit)
	if not his.is_empty() and run.taln().is_up() and run.taln().state != KitTaln.State.UNDER:
		_share_out(his, run.taln().global_position, tuning.cover_from, false)
	if not wells.is_empty() and _has_well():
		_share_out(wells, run.well_at(), tuning.well_from, true)
	for unit: KitUnit in covers:
		if not before.has(unit):
			many_covered += 1
			covered.emit(unit)
			# Only of one before him, and one that he can see.
			run.story.talk.remark(KitTalk.BEFORE_HIM, many_covered >= tuning.says_covered and not at_well.has(unit)
					and run.camera().view == KitCamera.View.BEHIND)


func _share_out(shields: Array[KitUnit], round_it: Vector3, from: float, is_well: bool) -> void:
	var those: Array[Dictionary] = []
	for slot: int in swarm.indices_in_radius(round_it, from):
		if _is_big(slot) and run.story.shows(swarm.get_enemy_position(slot)):
			those.append({"slot": slot, "off": swarm.get_enemy_position(slot).distance_to(round_it)})
	if not is_well and not run.minds.pack.is_empty():
		var off: float = _pack_at().distance_to(round_it)
		if off < from:
			those.append({"slot": PACK, "off": off})
	those.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off < b.off)
	for one in those:
		if shields.is_empty():
			return
		var place: Vector3 = _place(one.slot, is_well)
		if place == Vector3.INF:
			continue
		var best: KitUnit = shields[0]
		for unit in shields:
			if unit.global_position.distance_to(place) < best.global_position.distance_to(place):
				best = unit
		shields.erase(best)
		covers[best] = one.slot
		if is_well:
			at_well[best] = true


func _pack_at() -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for slot: int in run.minds.pack:
		sum += swarm.get_enemy_position(slot)
	return sum / maxi(1, run.minds.pack.size())


## Between him, or the Well, and that one; INF where he looks with another kit in his hand.
func _place(slot: int, is_well: bool) -> Vector3:
	var it: Vector3 = _pack_at() if slot == PACK else swarm.get_enemy_position(slot)
	var from: Vector3 = run.well_at() if is_well else run.taln().global_position
	var way := Vector3(it.x - from.x, 0.0, it.z - from.z)
	var off: float = way.length()
	if off < 0.5:
		return Vector3.INF
	way /= off
	if not is_well and not kit.in_hand and run.camera().view == KitCamera.View.BEHIND \
			and absf(angle_difference(run.camera().yaw, KitTaln.bearing_of(way))) < tuning.cover_lane:
		return Vector3.INF
	var out: float = minf(tuning.well_out if is_well else tuning.cover, maxf(1.2, off - 1.5))
	return Vector3(from.x, 0.0, from.z) + way * out


## Every tick, since he moves: where each of them is now, instead of its own place.
func _put_them() -> void:
	for unit in kit.army():
		unit.instead = Vector3.INF
		if unit.rests_at != null and is_instance_valid(unit.rests_at):
			var turn: float = float(unit.get_instance_id() % 7) / 7.0 * TAU
			var lamp: Vector3 = unit.rests_at.global_position
			unit.instead = Vector3(lamp.x + sin(turn) * tuning.lamp_near, 0.0, lamp.z + cos(turn) * tuning.lamp_near)
			unit.instead_face = KitTaln.bearing_of(lamp - unit.global_position)
		elif covers.has(unit):
			var slot: int = covers[unit]
			if slot != PACK and not swarm.is_enemy_alive(slot) or slot == PACK and run.minds.pack.is_empty():
				continue
			var place: Vector3 = _place(slot, at_well.has(unit))
			if place != Vector3.INF:
				unit.instead = run.within_map(place, 0.8)
				unit.instead_face = KitTaln.bearing_of((_pack_at() if slot == PACK else swarm.get_enemy_position(slot)) - unit.global_position)


## Whether it stands before somebody now: it has its shield up.
func is_covering(unit: KitUnit) -> bool:
	return covers.has(unit) and unit.instead != Vector3.INF


# --- out from under a stone ------------------------------------------------------

## Where one of them goes to be out from under a stone that is about to come down, or
## INF. A shield stays: a stone does little to it.
func out_from_under(unit: KitUnit) -> Vector3:
	if not tuning.on or unit.sort == &"shield" or unit.sort == &"giant":
		return Vector3.INF
	var more: float = unit.radius_now() + tuning.steps_past
	var out: Vector3 = run.shots.clear_of(unit.global_position, more, tuning.steps_at)
	# Out already, but the stone isn't down where it belongs: it waits.
	if out == Vector3.INF and _ducks.has(unit) and run.shots.clear_of(unit.home(), more, tuning.steps_at) != Vector3.INF:
		return unit.global_position
	if out == Vector3.INF:
		_ducks.erase(unit)
	elif not _ducks.has(unit):
		_ducks[unit] = true
		many_ducked += 1
	return out
