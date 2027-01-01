class_name MenuLook
extends RefCounted
## The dark panel, its rows and its text, as the paused menus have them, for
## the pause menu and the bug report (spec v1.52).

const PANEL := Color("0b0b0e", 0.97)
const TEXT := Color("a69e8f")
const DIM := Color("918a7d")
const HONOR := Color("cfe8ff")
## What Taln says, on a screen.
const SAID := Color("d8d2c4")
## What isn't there for him yet.
const WAITS := Color("4a473f")
const ROW_HIGH := 42.0
const SLAB: Font = preload("res://art/fonts/slab.ttf")
const SLAB_EM := 12
const MARGIN := 14.0
## How far a panel keeps from the screen's left and right edges.
const SIDE := 40
const ICON_MARGIN := 54.0
## The line under a row's text: its size, and how far down in the row it is.
const LINE_SIZE := 15
const LINE_DOWN := 31.0
## The name under a tile's picture, and how much of the tile is for it.
## How much of a card its last line takes.
const CARD_FOOT := 46.0
const TILE_TEXT := 17
const TILE_FOOT := 30.0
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
	var center := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		center.add_theme_constant_override(side, SIDE)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_content_margin_all(28.0)
	box.add_theme_stylebox_override(&"panel", style)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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


## The game's own letters (P2-108), for titles, places and big numbers: `big`
## screen pixels to each of theirs, so they are never half a pixel off.
static func title(text: String, big: int, color: Color) -> Label:
	return in_slab(label(text, SLAB_EM * big, color), big)


static func in_slab(what: Label, big: int = 2) -> Label:
	what.add_theme_font_override(&"font", SLAB)
	what.add_theme_font_size_override(&"font_size", SLAB_EM * big)
	return what


## A row. An icon of KitIcons goes before its text, and a line about it stands
## under it in the same box, if there are any.
static func button(text: String, width: float, icon: StringName = &"", line: String = "") -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.add_theme_color_override(&"font_color", TEXT)
	made.add_theme_color_override(&"font_hover_color", HONOR)
	made.add_theme_color_override(&"font_focus_color", HONOR)
	made.add_theme_color_override(&"font_disabled_color", Color("5a564f"))
	made.add_theme_font_size_override(&"font_size", 20)
	var left: float = MARGIN if icon == &"" else ICON_MARGIN
	var under: float = 0.0
	if not line.is_empty():
		var about: Label = label(line, LINE_SIZE, DIM)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.add_theme_constant_override(&"line_spacing", 0)
		about.mouse_filter = Control.MOUSE_FILTER_IGNORE
		about.position = Vector2(left, LINE_DOWN)
		about.size.x = width - left - MARGIN
		under = about.get_theme_font(&"font").get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, about.size.x, LINE_SIZE).y
		about.size.y = under
		made.add_child(about)
	made.custom_minimum_size = Vector2(width, ROW_HIGH if under == 0.0 else LINE_DOWN + under + 9.0)
	for state: StringName in [&"normal", &"pressed", &"disabled"]:
		made.add_theme_stylebox_override(state, _flat(ROW, left, under))
	made.add_theme_stylebox_override(&"hover", _flat(ROW_UNDER_MOUSE, left, under))
	made.add_theme_stylebox_override(&"focus", lit())
	if icon != &"":
		set_icon(made, icon)
	made.resized.connect(_settle.bind(made, under))
	UiSounds.listen(made, icon == &"back")
	return made


## What he gets there, at the end of a row's first line: a small picture and its name.
static func tag(row: Button, text: String, picture: KitIcon, color: Color) -> void:
	var name_label: Label = label(text, LINE_SIZE, color)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wide: float = name_label.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LINE_SIZE).x
	var right: float = row.custom_minimum_size.x - MARGIN
	name_label.position = Vector2(roundf(right - wide), 9.0)
	picture.position = Vector2(roundf(right - wide - picture.custom_minimum_size.x - 7.0), 11.0)
	row.add_child(picture)
	row.add_child(name_label)
	row.set_meta(&"tag", name_label)


## A row beside a higher one is as high as that one: its text stays over its
## line, and its icon in the middle.
static func _settle(row: Button, under: float) -> void:
	if under > 0.0:
		for state: StringName in [&"normal", &"pressed", &"disabled", &"hover"]:
			(row.get_theme_stylebox(state) as StyleBoxFlat).content_margin_bottom = under + row.size.y - row.custom_minimum_size.y
	if row.has_meta(&"icon"):
		var icon: KitIcon = row.get_meta(&"icon")
		icon.position.y = roundf((row.size.y - icon.custom_minimum_size.y) * 0.5)


## A row that stands beside others like it: a big picture over its name.
static func tile(text: String, number: int, size: Vector2, picture: Control) -> Button:
	var made: Button = button(text, size.x)
	made.alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_theme_font_size_override(&"font_size", TILE_TEXT)
	made.custom_minimum_size = size
	for state: StringName in [&"normal", &"pressed", &"disabled", &"hover"]:
		var style: StyleBoxFlat = _flat(ROW_UNDER_MOUSE if state == &"hover" else ROW, 0.0)
		style.content_margin_right = 0.0
		style.content_margin_top = size.y - TILE_FOOT
		made.add_theme_stylebox_override(state, style)
	picture.position = Vector2(size.x - picture.custom_minimum_size.x, size.y - TILE_FOOT - picture.custom_minimum_size.y + 6.0) * 0.5
	picture.position = picture.position.round()
	made.add_child(picture)
	made.set_meta(&"picture", picture)
	if number > 0:
		var which: Label = label(str(number), LINE_SIZE, DIM)
		which.position = Vector2(8.0, 4.0)
		made.add_child(which)
	return made


## One of a few cards beside each other: its icon and name, a line about it that
## may be long, and at its foot what comes with it.
static func card(text: String, number: int, size: Vector2, icon: StringName, line: String, foot: String, foot_icon: StringName, color: Color) -> Button:
	# Without one where no number answers ("Will you break?").
	var made: Button = button("%d   %s" % [number, text] if number > 0 else text, size.x, icon)
	made.custom_minimum_size = size
	made.add_theme_font_size_override(&"font_size", TILE_TEXT)
	for state: StringName in [&"normal", &"pressed", &"disabled", &"hover"]:
		var style: StyleBoxFlat = _flat(ROW_UNDER_MOUSE if state == &"hover" else ROW, ICON_MARGIN - 8.0)
		style.content_margin_right = 4.0
		style.content_margin_bottom = size.y - ROW_HIGH
		made.add_theme_stylebox_override(state, style)
	# The icon stays by the name, however high the card is.
	made.resized.disconnect(made.resized.get_connections()[0].callable)
	(made.get_meta(&"icon") as KitIcon).position.y = roundf((ROW_HIGH - (made.get_meta(&"icon") as KitIcon).custom_minimum_size.y) * 0.5)
	var about: Label = label(line, LINE_SIZE, DIM)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_constant_override(&"line_spacing", 0)
	about.mouse_filter = Control.MOUSE_FILTER_IGNORE
	about.position = Vector2(MARGIN, ROW_HIGH)
	about.size = Vector2(size.x - MARGIN * 2.0, size.y - ROW_HIGH - CARD_FOOT)
	made.add_child(about)
	var gets: HBoxContainer = fact(foot_icon, foot)
	(gets.get_child(1) as Label).add_theme_color_override(&"font_color", color)
	(gets.get_child(1) as Label).add_theme_font_size_override(&"font_size", LINE_SIZE)
	(gets.get_child(1) as Label).add_theme_constant_override(&"line_spacing", 0)
	gets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gets.position = Vector2(MARGIN, size.y - CARD_FOOT)
	made.add_child(gets)
	return made


## The icon of a row, new or another one.
static func set_icon(row: Button, icon: StringName) -> void:
	if row.has_meta(&"icon"):
		(row.get_meta(&"icon") as KitIcon).shown = icon
		return
	var made: KitIcon = KitIcons.image(icon, 2)
	made.position = Vector2(10.0, roundf((row.custom_minimum_size.y - made.custom_minimum_size.y) * 0.5))
	row.add_child(made)
	row.set_meta(&"icon", made)


## A small fact: its icon and a word or two.
static func fact(icon: StringName, text: String, color: Color = TEXT) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override(&"separation", 8)
	made.add_child(KitIcons.image(icon, 1))
	made.add_child(label(text, 17, color))
	return made


## One of the few numbers a run comes down to: its picture beside it, what it is under it.
static func big_fact(icon: StringName, number: String, words: String, wide: float) -> PanelContainer:
	var made := PanelContainer.new()
	var style := _flat(ROW, 12.0, 6.0)
	style.content_margin_top = 6.0
	made.add_theme_stylebox_override(&"panel", style)
	made.custom_minimum_size.x = wide
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	made.add_child(row)
	var picture: KitIcon = KitIcons.image(icon, 2)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", -2)
	row.add_child(column)
	column.add_child(title(number, 2, SAID))
	column.add_child(label(words, 14, DIM))
	return made


## The line round what has focus.
static func lit() -> StyleBoxFlat:
	var style := _flat(ROW)
	style.draw_center = false
	style.border_color = HONOR
	style.set_border_width_all(2)
	return style


static func _flat(fill: Color, left: float = MARGIN, under: float = 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.content_margin_left = left
	style.content_margin_right = MARGIN
	style.content_margin_bottom = under
	return style
