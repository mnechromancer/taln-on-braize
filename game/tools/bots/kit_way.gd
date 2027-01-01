class_name KitWay
extends RefCounted
## The way round the stones for KitBot, on any map of the four-kit run: how far
## every place is from where he wants to go, over open ground, worked out again
## when that moves.

const CELL := 2.0
const FAR := 1 << 30
## Seconds between two workings-out, unless an outpost falls.
const EVERY := 0.4
## So many cells ahead he heads for, so he doesn't walk in squares.
const AHEAD := 4
## Nearer than this he goes straight there.
const NEAR := 5.0
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const ROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var _run: KitRun
var _wide: int
var _long: int
var _shut := PackedByteArray()
var _off := PackedInt32Array()
var _goal: int = -1
var _down: int = -1
var _left: float = 0.0


func _init(run: KitRun) -> void:
	_run = run
	_wide = ceili(run.map_rect.size.x / CELL)
	_long = ceili(run.map_rect.size.y / CELL)


## Where to walk now to get from here to there.
func next(me: Vector3, goal: Vector3, delta: float) -> Vector3:
	_left -= delta
	var down: int = _run.outposts.filter(func(stone: KitFoeStone) -> bool: return stone.is_down).size()
	if _run.turns:
		down += _run.turns.changes * 10
	if down != _down:
		_down = down
		_look_round()
		_goal = -1
	var to: int = _cell(goal)
	if to != _goal and (_left <= 0.0 or _goal < 0):
		_goal = to
		_left = EVERY
		_measure()
	if Vector2(me.x - goal.x, me.z - goal.z).length() < NEAR:
		return goal
	var from: int = _cell(me)
	var at: int = from
	for i in AHEAD:
		var best: int = at
		for by in ROUND:
			var one: int = _beside(at, by)
			if one < 0 or _off[one] >= _off[best]:
				continue
			if by.x != 0 and by.y != 0 and (_shut[_beside(at, Vector2i(by.x, 0))] or _shut[_beside(at, Vector2i(0, by.y))]):
				continue
			best = one
		if best == at:
			break
		at = best
	return goal if at == from else _middle(at)


func _look_round() -> void:
	_shut.resize(_wide * _long)
	var ground: StationGround = _run.get_node(^"StationGround")
	for i in _shut.size():
		var at: Vector3 = _middle(i)
		var full: bool = false
		for x: float in [-1.0, 0.0, 1.0]:
			for z: float in [-1.0, 0.0, 1.0]:
				full = full or ground.is_blocked_at(at.x + x, at.z + z)
		_shut[i] = int(full)


func _measure() -> void:
	_off.resize(_wide * _long)
	_off.fill(FAR)
	_off[_goal] = 0
	var row := PackedInt32Array([_goal])
	var i: int = 0
	while i < row.size():
		var at: int = row[i]
		i += 1
		for by in SIDES:
			var one: int = _beside(at, by)
			if one >= 0 and _off[one] == FAR and not _shut[one]:
				_off[one] = _off[at] + 1
				row.append(one)


func _beside(at: int, by: Vector2i) -> int:
	var x: int = at % _wide + by.x
	var z: int = at / _wide + by.y
	return z * _wide + x if x >= 0 and z >= 0 and x < _wide and z < _long else -1


func _cell(at: Vector3) -> int:
	var x: int = clampi(floori((at.x - _run.map_rect.position.x) / CELL), 0, _wide - 1)
	var z: int = clampi(floori((at.z - _run.map_rect.position.y) / CELL), 0, _long - 1)
	return z * _wide + x


func _middle(cell: int) -> Vector3:
	return Vector3(_run.map_rect.position.x + (cell % _wide + 0.5) * CELL, 0.0, _run.map_rect.position.y + (cell / _wide + 0.5) * CELL)
