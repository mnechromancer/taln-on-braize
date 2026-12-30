class_name KitLastLook
extends KitLandView
## When a run is over the camera goes up to what stands behind the map, and one
## of its lights goes out, or comes back (P2-96). It stays there under the end
## screen. A button cuts it short once it is up, not before: he was still hitting
## something a moment ago.

const LINE_SIZE := 26

## The end screen can come.
var is_over: bool = false

var _turns: bool = false


func _ready() -> void:
	name = "LastLook"
	_build(KitText.light_line(_run.light_turned > 0, Meta.state().lights_out.get(_run.layout.id, 0)), LINE_SIZE)
	_dim(0.0, 0.0)


func _input(event: InputEvent) -> void:
	if not is_over and is_press(event) and _clock >= _up_at():
		_clock = maxf(_clock, _over_at())
		get_viewport().set_input_as_handled()


func _up_at() -> float:
	return KitLandmark.TUNING.last_waits + KitLandmark.TUNING.up_seconds


func _over_at() -> float:
	return _up_at() + KitLandmark.TUNING.last_seconds


func _process(delta: float) -> void:
	var tuning: KitLandmarkTuning = KitLandmark.TUNING
	_clock += KitClock.real_delta(delta)
	var up: float = clampf((_clock - tuning.last_waits) / tuning.up_seconds, 0.0, 1.0)
	_place(clampf((_clock - tuning.last_waits) / (_over_at() - tuning.last_waits), 0.0, 1.0), up)
	if up >= 0.6 and not _turns:
		_turns = true
		_run.turn_the_light()
	is_over = _clock >= _over_at()
	# The end screen says it too, so the line goes with the dark.
	var line: float = 0.0 if is_over else smoothstep(0.0, 0.4, _clock - _up_at() - tuning.waits)
	_dim(0.0 if is_over else up, line)
