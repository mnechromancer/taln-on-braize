class_name KitDays
extends CanvasLayer
## The days before one of the five Desolations (P2-174, spec v2.85): the run has begun and
## nobody comes yet. The camera stands before the place, whoever lives there goes about, and
## what he teaches them is there the next morning. The screen beside it is
## KitCycleScreens'. Then it is dark for a moment, and he is there.

const TUNING: KitCycleTuning = KitCycle.TUNING

var cycle: KitCycle
var run: KitRun
var place: KitPlace

## How far the day after a lesson is, 0 to 1; over from 1 on.
var _day: float = 1.0
var _is_laid_out: bool = false
var _ends: bool = false
var _dark: ColorRect


func _init(of: KitCycle) -> void:
	name = "KitDays"
	layer = KitLandView.LAYER
	cycle = of
	run = of.run
	place = run.get_node(^"KitPlace") as KitPlace
	_dark = ColorRect.new()
	_dark.color = Color(Color.BLACK, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)


func begin() -> void:
	_look()
	run.camera().lifted_over = 0.0
	run.camera().lifted_share = 1.0
	run.camera().sinks_in = 0.0
	# Nothing is paused behind the menu, so a click beside its rows would take the mouse from him.
	run.camera().capture_locked = true
	_lay_out()


## From out before what they guard, back at it, with room for the screen at the left. At each
## tick: how much of the picture that is goes by the window and the camera's own angle.
func _look() -> void:
	var there: Vector3 = run.well_at()
	var out: Vector3 = run._wave_from(0) - there
	out.y = 0.0
	out = out.normalized()
	var from: Vector3 = there + out * TUNING.days_from.x + Vector3.UP * TUNING.days_from.y + out.cross(Vector3.UP) * TUNING.days_from.z
	KitLandView._look(run, there + out * TUNING.days_at, from, 1.0, TUNING.days_beside)


func tick(delta: float) -> void:
	# None of it is time he has fought.
	Cycle.director().play_time = 0.0
	_look()
	if _day < 1.0:
		_day = minf(1.0, _day + delta / TUNING.day_goes)
		place.turn_the_day(_day if _day < 1.0 else 0.0)
		if _day >= 0.5:
			_lay_out()
	if _is_laid_out:
		cycle.show_lessons(delta)


## One more thing they know, and a day less.
func taught(_lesson: StringName) -> void:
	_is_laid_out = false
	_day = 0.0


func _lay_out() -> void:
	if not _is_laid_out:
		_is_laid_out = true
		cycle.lay_out()


## They come.
func end() -> void:
	_ends = true


func _process(delta: float) -> void:
	if not _ends:
		return
	var goes: float = KitClock.real_delta(delta)
	if cycle.days == self:
		_dark.color.a += goes / TUNING.days_dark.x
		if _dark.color.a >= 1.0:
			_be_there()
		return
	_dark.color.a -= goes / TUNING.days_dark.y
	if _dark.color.a <= 0.0:
		queue_free()


## Down to him, while it is dark.
func _be_there() -> void:
	_lay_out()
	place.turn_the_day(0.0)
	run.camera().lifted_share = 0.0
	run.camera().capture_locked = false
	run.camera().recenter()
	cycle.days = null
