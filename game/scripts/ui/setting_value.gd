class_name SettingValue
extends Control
## The right end of a row of settings (P2-72): what it is set to between two
## arrows, and under it how far along it is, where there are steps.

const WIDE := 236.0
const ARROW := 30.0
const PIP := Vector2(8.0, 4.0)

var text: String = "":
	set(to):
		text = to
		queue_redraw()
## Which step it is on, of how many; 0 for none.
var at: int = 0
var of: int = 0
## A key in a box, not a choice between arrows.
var is_key: bool = false
## Its row has the focus or the mouse.
var is_lit: bool = false:
	set(to):
		is_lit = to
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, MenuLook.ROW_HIGH)
	size = custom_minimum_size


func show_as(words: String, step: int, steps: int) -> void:
	at = step
	of = steps
	text = words


func _draw() -> void:
	var color: Color = MenuLook.HONOR if is_lit else MenuLook.TEXT
	var middle: float = size.y * 0.5
	if is_key:
		_draw_key(color, middle)
		return
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(ARROW * 0.5 - 5.0 if side < 0.0 else size.x - ARROW * 0.5 + 5.0, middle)
		# In steps, as the icons are.
		for i in 5:
			draw_rect(Rect2(tip + Vector2(-side * i * 2.0 - (2.0 if side > 0.0 else 0.0), -1.0 - i * 2.0), Vector2(2.0, 2.0 + i * 4.0)), Color(color, 1.0 if is_lit else 0.55))
	var font: Font = get_theme_font(&"font", &"Label")
	var wide: float = size.x - ARROW * 2.0
	var steps: bool = of > 1
	draw_string(font, Vector2(ARROW, middle + (3.0 if steps else 6.0)), text, HORIZONTAL_ALIGNMENT_CENTER, wide, 17, color)
	if not steps:
		return
	var apart: float = minf(PIP.x + 3.0, (wide - PIP.x) / maxf(of - 1, 1.0))
	var pip := Vector2(minf(PIP.x, apart - 2.0), PIP.y)
	var from: float = roundf(size.x * 0.5 - (apart * (of - 1) + pip.x) * 0.5)
	for i in of:
		draw_rect(Rect2(Vector2(roundf(from + i * apart), middle + 11.0), pip), color if i <= at else MenuLook.WAITS)


func _draw_key(color: Color, middle: float) -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var wide: float = clampf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0, 34.0, size.x)
	var box := Rect2(size.x - wide - 4.0, middle - 14.0, wide, 28.0)
	draw_rect(box, Color(MenuLook.PANEL, 0.8))
	draw_rect(box, Color(color, 0.9 if is_lit else 0.4), false, 2.0)
	draw_string(font, Vector2(box.position.x, middle + 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, wide, 16, color)
