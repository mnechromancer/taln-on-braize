class_name MenuLook
extends RefCounted
## The dark panel, its rows and its text, as the paused menus have them, for
## the pause menu and the bug report (spec v1.52).

const PANEL := Color("0b0b0e", 0.92)
const TEXT := Color("a69e8f")
const DIM := Color("7d776c")
const HONOR := Color("cfe8ff")
const ROW := Color("2a2825", 0.6)
const ROW_UNDER_MOUSE := Color("5a564f", 0.6)


## A panel in the middle of the screen, over a cover that takes the mouse from
## everything under it. Returns the column its rows go in; the cover is its
## great-grandparent (cover_of).
static func panel(on: CanvasLayer, shade: float) -> VBoxContainer:
	var cover := ColorRect.new()
	cover.color = Color(0.0, 0.0, 0.0, shade)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	on.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_content_margin_all(28.0)
	box.add_theme_stylebox_override(&"panel", style)
	center.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	box.add_child(column)
	return column


static func cover_of(column: VBoxContainer) -> ColorRect:
	return column.get_parent().get_parent().get_parent() as ColorRect


static func label(text: String, size: int, color: Color) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_color_override(&"font_color", color)
	made.add_theme_font_size_override(&"font_size", size)
	return made


static func button(text: String, width: float) -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.custom_minimum_size = Vector2(width, 42.0)
	made.add_theme_color_override(&"font_color", TEXT)
	made.add_theme_color_override(&"font_hover_color", HONOR)
	made.add_theme_color_override(&"font_focus_color", HONOR)
	made.add_theme_color_override(&"font_disabled_color", Color("5a564f"))
	made.add_theme_font_size_override(&"font_size", 20)
	for state: StringName in [&"normal", &"pressed", &"disabled"]:
		made.add_theme_stylebox_override(state, _flat(ROW))
	made.add_theme_stylebox_override(&"hover", _flat(ROW_UNDER_MOUSE))
	made.add_theme_stylebox_override(&"focus", lit())
	return made


## The line round what has focus.
static func lit() -> StyleBoxFlat:
	var style := _flat(ROW)
	style.draw_center = false
	style.border_color = HONOR
	style.set_border_width_all(2)
	return style


static func _flat(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	return style
