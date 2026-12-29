class_name KitWatch
extends RefCounted
## Who is about to get into the Well (P2-61, spec v1.76): what it would cost if
## everybody near it got in, and whether he has to be told, because he is too
## far away to see it. The HUD shows both; Toa'uma says so (KitTalk).

signal warned

const EVERY := 0.2

## What those near the Well would take off it, in points of the Well.
var cost: float = 0.0
## The one nearest to it.
var nearest: Vector3 = Vector3.ZERO
## He is told now.
var warns: bool = false

var _run: KitRun
var _left: float = 0.0
var _again: float = 0.0


func _init(of: KitRun) -> void:
	_run = of


func reset() -> void:
	cost = 0.0
	warns = false
	_left = 0.0
	_again = 0.0


func tick(delta: float) -> void:
	_again -= delta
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
	if warns and not was and _again <= 0.0:
		_again = tuning.watch_again
		warned.emit()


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
