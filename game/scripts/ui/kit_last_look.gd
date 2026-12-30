class_name KitLastLook
extends KitLandView
## When a run is over the camera goes up to what stands behind the map, and one
## of its lights goes out, or comes back (P2-96). Then it turns aside and stays
## there, beside the end screen. A button cuts it short once it is up, not before: he was still hitting
## something a moment ago.

const LINE_BIG := 2

## The end screen can come.
var is_over: bool = false

var _turns: bool = false
## Which light this is about, as KitLandmark counts them.
var _which: int = 0


func _ready() -> void:
	name = "LastLook"
	_which = clampi(_land.out - (1 if _run.light_turned < 0 else 0), 0, KitLandmark.LIGHTS - 1)
	var out: int = Meta.state().lights_out.get(_run.layout.id, 0)
	var line: String = ""
	if _run.light_turned != 0:
		line = KitText.light_line(_run.light_turned > 0, out)
	elif _run.onward.lights > 0:
		# Those went out while it went on, the last of them is what he sees.
		_which = maxi(_land.out - 1, 0)
		line = KitText.lights_line(_run.onward.lights, out)
	_build(line, LINE_BIG)
	_dim(0.0, 0.0)


func _input(event: InputEvent) -> void:
	if not is_over and is_press(event) and _clock >= _up_at():
		_clock = maxf(_clock, _aside_at())
		get_viewport().set_input_as_handled()


func _light() -> int:
	return _which


func _up_at() -> float:
	return KitLandmark.TUNING.last_waits + KitLandmark.TUNING.up_seconds


## When it turns aside, to make room for the end screen.
func _aside_at() -> float:
	return _over_at() - KitLandmark.TUNING.beside_seconds


func _over_at() -> float:
	return _up_at() + KitLandmark.TUNING.last_seconds


func _process(delta: float) -> void:
	var tuning: KitLandmarkTuning = KitLandmark.TUNING
	_clock += KitClock.real_delta(delta)
	var up: float = clampf((_clock - tuning.last_waits) / tuning.up_seconds, 0.0, 1.0)
	var aside: float = smoothstep(0.0, 1.0, (_clock - _aside_at()) / tuning.beside_seconds)
	_place(clampf((_clock - tuning.last_waits) / (_over_at() - tuning.last_waits), 0.0, 1.0), up, aside)
	if up >= 0.6 and not _turns:
		_turns = true
		_run.turn_the_light()
	is_over = _clock >= _over_at()
	# The end screen says it too, so the line goes with the dark.
	_dim(up * (1.0 - aside), smoothstep(0.0, 0.4, _clock - _up_at() - tuning.waits) * (1.0 - minf(aside * 2.0, 1.0)))
