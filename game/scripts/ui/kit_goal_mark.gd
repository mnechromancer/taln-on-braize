class_name KitGoalMark
extends KitPointer
## Where the Fortress is that he is told to break, or the Thunderclast (P2-78):
## its picture and how far it is, over it or at the side it lies on. For somebody
## who doesn't know the map: at the beginning, when the Thunderclast opens or gets
## up, and once he has struck neither for a while. Never while the Well needs him.

var _stone: KitFoeStone
var _hp: float = 0.0
var _walks: bool = false
## Seconds it still stands there anyway, and since he last struck that stone.
var _left: float = 0.0
var _idle: float = 0.0
var _there: float = 0.0


## At the end of the whole way he is shown his wall instead.
func _to_wall() -> bool:
	return run.story.is_quiet()


func _wants(dt: float) -> bool:
	if _to_wall():
		_icon.shown = &"tally"
		_there = move_toward(_there, 1.0 if run.story.march.wants_wall() else 0.0, dt * 3.0)
		modulate.a = _there
		return _there > 0.0
	var goal: KitFoeStone = run.goal_stone()
	if goal == null:
		_stone = null
		return false
	if goal != _stone or run.breaker_walks != _walks:
		# From one Fortress to the next as he walks by is nothing new.
		if _stone == null or goal.is_breaker:
			_left = run.tuning.goal_told
			_idle = 0.0
		_stone = goal
		_walks = run.breaker_walks
		_hp = goal.hp
		_icon.shown = _picture()
	_left -= dt
	_idle = 0.0 if goal.hp < _hp else _idle + dt
	_hp = goal.hp
	var told: bool = _left > 0.0 or _idle > run.tuning.goal_idle
	told = told and goal.gap_to(run.taln().global_position) > run.tuning.goal_near and not run.watch.warns and not run.says_well()
	# Where he has to get away from comes first (KitKeepMark).
	told = told and not (run.story.past and run.story.past.keep_from() != null)
	_there = move_toward(_there, 1.0 if told else 0.0, dt * 3.0)
	modulate.a = _there
	return _there > 0.0


func _where() -> Vector3:
	return run.story.march.wall_at() if _to_wall() else _stone.global_position if _stone else run.well_at()


func _over() -> float:
	return KitMarch.WALL_OVER if _to_wall() else _stone.height + 3.0 if _stone else OVER


func _picture() -> StringName:
	return _stone.icon() if _stone else &"fortress"


## At Where He Kept the Count nobody counts.
func _says() -> String:
	return "" if run.story.has_rule(KitStation.Rule.COUNT) else super()


func _color(_beat: float) -> Color:
	return Color(KitLook.PALETTE.color(&"honor") if _to_wall() else KitLook.foe_light(), 0.6)
