class_name KitPace
extends Node
## How long at a stretch nothing goes on around him on a four-kit run (P2-136):
## none of them within reach, nothing killed or broken, no blow at him. It
## looks at the run from outside and changes nothing.

const NEAR := 14.0
## Something that happened counts for this long.
const FRESH := 2.0
## A stretch shorter than this is a breath.
const LONG := 4.0

var run: KitRun
var seconds: float = 0.0
var idle: float = 0.0
## [from, how long, what the run was doing] of each long one.
var stretches: Array[Array] = []
## When the first of them was within reach.
var first_near: float = -1.0
var _for: float = 0.0
var _since: float = 99.0
var _kills: int = 0
var _life: float = 0.0
var _what: String = ""


func set_up(of: KitRun) -> void:
	run = of
	run.taln().health.damaged.connect(func(_amount: float, _type: Damage.Type) -> void: _since = 0.0)


func _physics_process(delta: float) -> void:
	if run.over or run.hand == null or run.is_looking():
		return
	seconds += delta
	_since += delta
	var life: float = 0.0
	for stone: KitFoeStone in run.foe_stones():
		life += stone.hp
	if run.kills != _kills or life < _life - 0.01:
		_since = 0.0
	_kills = run.kills
	_life = life
	var near: int = run.swarm().query_count_in_radius(run.taln().global_position, NEAR)
	if near > 0 and first_near < 0.0:
		first_near = seconds
	if near > 0 or _since < FRESH:
		_end()
		return
	if _for == 0.0:
		_what = "%s%s%s%s" % ["quiet spell" if run.progress.in_spell() else "wave", ", it kneels" if run.breaker_kneels() else "", ", it walks" if run.breaker_walks else "", ", down" if run.taln().state == KitTaln.State.DOWN else ""]
	_for += delta
	idle += delta


func _end() -> void:
	if _for >= LONG:
		stretches.append([seconds - _for, _for, _what])
	_for = 0.0


func line() -> String:
	_end()
	var by: Array[Array] = stretches.duplicate()
	by.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return "      pace: nothing round him %d of %d s, first of them after %.0f s, long ones %d: %s" % [idle, seconds, first_near, stretches.size(),
			", ".join(by.slice(0, 5).map(func(one: Array) -> String: return "%.0f s at %d (%s)" % [one[1], one[0], one[2]]))]
