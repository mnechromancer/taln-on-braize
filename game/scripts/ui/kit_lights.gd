class_name KitLights
extends Control
## The lights a Fused has (KitFused), side by side: a red one for each that is lit,
## and in place of each that is out the picture of what put it out, in that kit's
## color. Beside its bar at the top, and over itself.

const RADIUS := 10.0
const APART := 23.0

## Null: none.
var one: KitFused.One:
	set(value):
		one = value
		visible = one != null
		if one:
			custom_minimum_size = Vector2(wide_of(one), RADIUS * 2.0 + 2.0)
		queue_redraw()
var _seconds: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visible = false


static func wide_of(of: KitFused.One) -> float:
	return of.lights * APART


func _process(delta: float) -> void:
	_seconds += delta
	if one:
		queue_redraw()


func _draw() -> void:
	if one:
		draw_on(self, one, Vector2(0.0, size.y * 0.5), _seconds)


## From this place on to the right.
static func draw_on(canvas: CanvasItem, of: KitFused.One, from: Vector2, seconds: float) -> void:
	for i in of.lights:
		var at: Vector2 = (from + Vector2(APART * (i + 0.5), 0.0)).round()
		canvas.draw_circle(at, RADIUS, Color("0b0b0e", 0.78))
		if i < of.out.size():
			var color: Color = KitLook.kit_color(KitFused.kit_of(of.out[i]))
			canvas.draw_arc(at, RADIUS, 0.0, TAU, 24, color, 1.5)
			var picture: Texture2D = KitIcons.texture(KitFused.icon_of(of.out[i]))
			canvas.draw_texture(picture, (at - picture.get_size() * 0.5).round())
			continue
		var beat: float = 0.82 + 0.18 * sin(seconds * 5.0 + i * 1.3)
		canvas.draw_circle(at, RADIUS * 0.62, Color(KitLook.foe_light(), beat))
		canvas.draw_circle(at, RADIUS * 0.28, Color(1.0, 0.92, 0.92, beat))
		canvas.draw_arc(at, RADIUS, 0.0, TAU, 24, Color(KitLook.foe_light(), 0.8), 1.5)
