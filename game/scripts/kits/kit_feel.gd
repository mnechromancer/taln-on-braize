class_name KitFeel
extends RefCounted
## What he feels of a blow of his own (P2-148, spec v2.62): the view and the
## controller shake a little, everything stands still for a moment, and four
## strokes round the mark say that it struck somebody. Whoever strikes for him
## calls blow(): his kits with the buttons in his hand, never one on auto, a
## soldier or a tower, or it would shake for things he didn't do. What was there
## before (a landing, a wall, whatever falls) goes on shaking by itself.

## So many were struck, so many of them are down.
signal struck(many: int, down: int)

static var tuning: KitFeelTuning = preload("res://data/tuning/kits/kit_feel_tuning.tres")

var _run: KitRun


func _init(run: KitRun) -> void:
	_run = run


## what: a key of the tuning. at: where it was, if that can be far from him.
func blow(what: StringName, many: int = 1, down: int = 0, at: Variant = null) -> void:
	if not tuning.on:
		return
	if many > 0:
		struck.emit(many, down)
	_shake(what, many, at)
	if many > 0 and tuning.stops.get(what, 0.0) > 0.0:
		_run.clock.stop(tuning.stops[what])


## Something of his that strikes nobody: a thorn on its way, a Cairn.
func gives(what: StringName) -> void:
	if tuning.on:
		_shake(what, 1, null)


func _shake(what: StringName, many: int, at: Variant) -> void:
	if many <= 0:
		return
	var much: float = minf(tuning.most, tuning.shakes.get(what, 0.0) + tuning.each.get(what, 0.0) * (many - 1))
	if at != null:
		much *= clampf(1.0 - _run.taln().global_position.distance_to(at) / tuning.far, 0.0, 1.0)
	if much <= 0.0:
		return
	# Many in a row don't add up to more than one big one.
	_run.camera().add_trauma(clampf(tuning.top - _run.camera().trauma(), 0.0, much))
	_run.hands.pad.shake(much)
