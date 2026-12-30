class_name KitIcon
extends Control
## One of KitIcons on a screen. How much of it is ready shows from below
## (share), and it can be dimmed or missing altogether.

## How dark the part that isn't ready is.
const WAITS := 0.28

var times: int = 2:
	set(to):
		times = to
		_fit()
var shown: StringName = &"":
	set(to):
		if shown != to:
			shown = to
			_fit()
## 0 to 1, from below.
var share: float = 1.0:
	set(to):
		to = clampf(to, 0.0, 1.0)
		if absf(share - to) > 0.004 or (to >= 1.0) != (share >= 1.0):
			share = to
			queue_redraw()
		elif to != share:
			share = to


## Done with: a stroke through it.
var crossed: bool = false:
	set(to):
		if crossed != to:
			crossed = to
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _fit() -> void:
	if shown != &"":
		custom_minimum_size = KitIcons.texture(shown).region.size * times
	queue_redraw()


## Text and icons may be bigger than they are made (PlaySettings): its pixels
## stay whole ones of the window, and it stands in the middle.
func _draw() -> void:
	if shown == &"":
		return
	var from: AtlasTexture = KitIcons.texture(shown)
	var side: Vector2 = from.region.size
	var bigger: float = get_window().content_scale_factor if is_inside_tree() else 1.0
	var times: float = maxf(roundf(self.times * bigger), 1.0) / bigger
	draw_set_transform((side * (self.times - times) * 0.5 * bigger).floor() / bigger)
	draw_texture_rect_region(from.atlas, Rect2(Vector2.ZERO, side * times), from.region, Color.WHITE if share >= 1.0 else Color(WAITS, WAITS, WAITS, 0.9))
	if crossed:
		var end: Vector2 = side * times
		draw_line(Vector2(0.0, end.y), Vector2(end.x, 0.0), Color("0b0b0e"), times * 3.0)
		draw_line(Vector2(0.0, end.y), Vector2(end.x, 0.0), Color("d8d2c4"), times)
	if share >= 1.0:
		return
	# Whole rows of it, so its pixels stay whole.
	var rows: float = floorf(side.y * share)
	if rows > 0.0:
		draw_texture_rect_region(from.atlas, Rect2(Vector2(0.0, (side.y - rows) * times), Vector2(side.x, rows) * times),
				Rect2(from.region.position + Vector2(0.0, side.y - rows), Vector2(side.x, rows)))
