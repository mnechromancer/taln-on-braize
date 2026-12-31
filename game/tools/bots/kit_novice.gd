class_name KitNovice
extends KitBot
## Somebody who plays the four-kit run for the first time and has only looked at the
## goal (P2-172): he walks to the Fortress, clicks on whoever is near, stays where he
## is while he clicks, and runs back when it hurts. What he hasn't found out is how
## far he can throw himself. KitBot knows everything and Held every run it was given at
## The Shelf, where Jamison didn't get past the first Fortress on 2026-12-30.

## How much of it he has found out. 0: the left button, and a tap on the right one now
## and then. 1: he holds the right one, for as long as it takes to see the ring go out.
var knows: int = 0
## Seconds he holds it.
var holds: float = 0.45


func _goal() -> Vector3:
	var me: Vector3 = _taln.global_position
	if _shy > 0.0:
		return me + (run.well_at() - me).normalized() * 8.0
	if run.watch.warns:
		return run.watch.nearest.move_toward(run.well_at(), 4.0)
	var stone: KitFoeStone = _target()
	if stone == null:
		return run.well_at() + Vector3(0.0, 0.0, -12.0)
	var from: Vector3 = stone.global_position
	return from + (Vector3(me.x, from.y, me.z) - from).normalized() * (stone.radius + 1.6)


func _decide(goal: Vector3) -> bool:
	var me: Vector3 = _taln.global_position
	if _taln.state == KitTaln.State.UNDER:
		return true
	if _taln.state == KitTaln.State.AIR:
		return true
	if _taln.health.current < _taln.tuning.max_health * 0.35 and _shy <= 0.0 and _swarm.query_count_in_radius(me, 4.0) > 0:
		_shy = 3.0
		_hands.release(&"left")
		_tap(&"space")
		return true
	var stone: KitFoeStone = _target()
	var slot: int = _nearest(4.0)
	if knows > 0 and stone and stone.gap_to(me) > 9.0 and stone.gap_to(me) < 60.0 and rng.randf() < 0.5:
		_hands.release(&"left")
		_look(stone.global_position)
		throws += 1
		_start_holding(&"right", holds, stone.global_position)
	elif slot >= 0:
		_basic(_swarm.get_enemy_position(slot))
	elif stone and stone.gap_to(me) < 3.0:
		_basic(stone.global_position)
	else:
		_basic(null)
		_look(stone.global_position if stone else goal)
		if rng.randf() < 0.3:
			throws += 1
			_tap(&"right")
	return true
