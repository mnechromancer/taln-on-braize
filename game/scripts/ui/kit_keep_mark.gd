class_name KitKeepMark
extends KitPointer
## Where the place is that he has to keep away from now, and how far (P2-129): the
## hole of The Lake that draws him, which is only a turn in the water from where he stands.

var _from: Vector3
var _there: float = 0.0


func _wants(dt: float) -> bool:
	var from: Variant = run.story.past.keep_from() if run.story.past else null
	if from != null:
		_from = from
	_there = move_toward(_there, 1.0 if from != null else 0.0, dt * 4.0)
	modulate.a = _there
	return _there > 0.0


func _where() -> Vector3:
	return _from


func _over() -> float:
	return 2.5


func _picture() -> StringName:
	return &"lake"


func _color(beat: float) -> Color:
	return Color(KitLook.foe_crack(), 0.6 + 0.4 * beat)
