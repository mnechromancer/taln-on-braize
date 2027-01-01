class_name KitEyeMark
extends KitPointer
## Where the eye is that has just opened, as long as he doesn't see it (P2-103):
## through the pot's eyes one stands over him, beside him or on the other side of
## the stone. Only with the kit that shoots at eyes, only near, and not with a wall
## between them (P2-130).

var _stone: KitFoeStone
var _which: int = 0
var _there: float = 0.0


func _wants(dt: float) -> bool:
	_find()
	_there = move_toward(_there, 1.0 if _stone and not is_seen() else 0.0, dt * 5.0)
	modulate.a = _there
	return _there > 0.0 and _stone != null


## The nearest one that is open.
func _find() -> void:
	_stone = null
	if not run.plague().in_hand:
		return
	var from: Vector3 = run.taln().global_position
	var least: float = KitRun.EYE_NEAR
	for stone in run.foe_stones():
		for i in stone.eyes.size():
			if stone.open_left[i] > 0.0 and stone.eye_at(i).distance_to(from) < least and run.has_a_shot_at(stone, i):
				least = stone.eye_at(i).distance_to(from)
				_stone = stone
				_which = i


## In the picture, and on his side of the stone.
func is_seen() -> bool:
	var out: Vector3 = _stone.eye_at(_which) - _stone.global_position
	var to: Vector3 = run.taln().global_position - _stone.global_position
	return is_in_view() and out.x * to.x + out.z * to.z > 0.0


func _where() -> Vector3:
	return _stone.eye_at(_which) if _stone else run.well_at()


func _over() -> float:
	return 0.0


func _picture() -> StringName:
	return &"gaze"


func _says() -> String:
	return ""


func _color(beat: float) -> Color:
	return Color(KitLook.foe_crack(), 0.6 + 0.4 * beat)
