class_name KitWatch
extends RefCounted
## Who is about to get into the Well (P2-61, spec v1.76): what it would cost if
## everybody near it got in, and whether he has to be told, because he is too
## far away to see it. The HUD shows both; Toa'uma says so (KitTalk).
## Once the Thunderclast walks it is one of them, and takes all of it (P2-97).

signal warned
## The Thunderclast has little left to go.
signal stone_came_near

const EVERY := 0.2

## What those near the Well would take off it, in points of the Well.
var cost: float = 0.0
## The one nearest to it.
var nearest: Vector3 = Vector3.ZERO
## He is told now.
var warns: bool = false
## They are at the Well, wherever he is: somebody has just got in and more are near, or
## there are a lot of them. What he has to do is that then, not the Fortress (P2-117).
var presses: bool = false
## Metres the Thunderclast has left to go, INF while it doesn't walk.
var stone_left: float = INF
var stone_is_near: bool = false

var _run: KitRun
var _left: float = 0.0
var _again: float = 0.0
## Seconds since somebody got in.
var _since_in: float = INF


func _init(of: KitRun) -> void:
	_run = of
	_run.well_hit.connect(func(_amount: float) -> void: _since_in = 0.0)


func reset() -> void:
	cost = 0.0
	warns = false
	presses = false
	_since_in = INF
	stone_left = INF
	stone_is_near = false
	_left = 0.0
	_again = 0.0


func tick(delta: float) -> void:
	_again -= delta
	_since_in += delta
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	_count()
	var tuning: KitRunTuning = _run.tuning
	var far: float = _run.taln().global_position.distance_to(_run.well_at())
	# On until it is over or he is nearly there, so it doesn't come and go.
	var was: bool = warns
	warns = _run.story.tells_of_well() and cost >= tuning.watch_cost * (0.5 if was else 1.0) and far > tuning.watch_far * (0.6 if was else 1.0)
	presses = _run.story.tells_of_well() and (cost >= tuning.watch_crowd * (0.5 if presses else 1.0)
			or _since_in < tuning.watch_since_in and cost >= tuning.watch_cost * 0.5)
	if warns and not was and _again <= 0.0:
		_again = tuning.watch_again
		warned.emit()


func _see_the_stone(well: Vector3) -> void:
	var stone: KitFoeStone = _run.breaker
	var at: Vector3 = stone.global_position
	stone_left = maxf(0.0, Vector2(at.x - well.x, at.z - well.z).length() - KitRun.STONE_IN) if _run.breaker_walks and not stone.is_down else INF
	var was: bool = stone_is_near
	stone_is_near = stone_left < _run.tuning.watch_stone and _run.story.tells_of_stone()
	if stone_is_near:
		cost = _run.tuning.well_health
		nearest = at
	if stone_is_near and not was:
		stone_came_near.emit()


func _count() -> void:
	var swarm: SwarmServer = _run.swarm()
	var well: Vector3 = _run.well_at()
	var least: float = INF
	cost = 0.0
	for slot: int in swarm.indices_in_radius(well, _run.tuning.watch_range):
		if swarm.get_enemy_hp(slot) <= 0.0:
			continue
		var toll: float = _run.toll_of(swarm.get_enemy_type(slot))
		if toll <= 0.0:
			continue
		cost += toll
		var at: Vector3 = swarm.get_enemy_position(slot)
		var off: float = at.distance_to(well)
		if off < least:
			least = off
			nearest = at
	_see_the_stone(well)
