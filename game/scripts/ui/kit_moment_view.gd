class_name KitMomentView
extends Control
## Plays the best moment of a run (KitMoment.Film), over and over, a little slower than
## it was, while the game stands still.

var film: KitMoment.Film

var _clock: float = 0.0
var _shown: int = -1


func _init(of: KitMoment.Film, wide: float) -> void:
	film = of
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(wide, wide * film.cell.y / film.cell.x)


## The picture that is shown now, from the first one on.
func number() -> int:
	return mini(int(_clock * KitMoment.tuning.shown), film.frames - 1)


func _process(delta: float) -> void:
	_clock += delta
	if _clock > film.frames / KitMoment.tuning.shown + KitMoment.tuning.rests:
		_clock = 0.0
	if number() != _shown:
		_shown = number()
		queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(film.sheet, Rect2(Vector2.ZERO, size), film.piece(maxi(0, _shown)))
