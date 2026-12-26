class_name KitClock
extends Node
## How fast the four-kit run goes (P2-41, spec v1.54). Whoever wants it slower
## says so by name (Meteor caught on a stone); the slowest wins. stop() holds
## everything for a moment, as a blow does. Everybody who counts in the
## player's seconds and not the world's asks real_delta().

## The world's pace while it is stopped: not 0, so physics frames still come.
const STOPPED := 0.02

var _slow: Dictionary[StringName, float] = {}
var _stop_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_stop_left = maxf(0.0, _stop_left - real_delta(delta))
	_set_pace()


func slow(source: StringName, scale: float) -> void:
	_slow[source] = scale
	_set_pace()


func clear(source: StringName) -> void:
	_slow.erase(source)
	_set_pace()


func stop(seconds: float) -> void:
	_stop_left = maxf(_stop_left, seconds)
	_set_pace()


func reset() -> void:
	_slow.clear()
	_stop_left = 0.0
	_set_pace()


## The player's seconds in a frame of the world's.
static func real_delta(delta: float) -> float:
	return minf(delta / maxf(Engine.time_scale, 0.001), 0.1)


func _set_pace() -> void:
	var pace: float = STOPPED if _stop_left > 0.0 else 1.0
	for value: float in _slow.values():
		pace = minf(pace, value)
	Engine.time_scale = pace
