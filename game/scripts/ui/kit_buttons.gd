class_name KitButtons
extends VBoxContainer
## What each of his buttons does, in the pause of the four-kit run (P2-136): a
## row for each kit he has, a picture for each thing it can do with its key under
## it, and his ways out. The one he points at is told about below them. Nothing
## here can be used: it only says. A station without names shows none of it.

const WIDE := 460.0
const TILE := Vector2(53.0, 53.0)
const APART := 4
const MARK_WIDE := 44.0
## The words below have room for so much, or everything would move as he points.
const WORDS_HIGH := 72.0
const NOT_IN_HAND := 0.55

var run: KitRun

var _title: Label
var _name: Label
var _line: Label
## [tile, name, line] of each, in order (for checks).
var _tiles: Array[Array] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 4)


## Everything as he has it now.
func show_now(of: KitRun) -> void:
	run = of
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_tiles.clear()
	visible = run.hand != null and not run.story.has_rule(KitStation.Rule.NAMES) and not run.story.is_quiet()
	if not visible:
		return
	add_child(MenuLook.title(KitText.BUTTONS_TITLE, 2, MenuLook.HONOR))
	for kit in run.kits:
		if kit.owned:
			add_child(_row_of(kit))
	if not run.pairs.has.is_empty():
		var both: HBoxContainer = _row(&"combo", KitLook.elite_gold(), 1)
		for id in run.pairs.has:
			_tile(both, id, &"", KitText.PAIRS[id][0], KitText.PAIRS[id][1])
		add_child(both)
	# Whatever kit he has.
	var ways: HBoxContainer = _row(&"taln", MenuLook.TEXT, 1)
	for way: Array in KitText.WAYS:
		_tile(ways, way[1], way[0], way[2], way[3])
	add_child(ways)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.custom_minimum_size = Vector2(WIDE, WORDS_HIGH)
	_name = MenuLook.label("", 16, MenuLook.SAID)
	words.add_child(_name)
	_line = MenuLook.label("", 14, MenuLook.TEXT)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size.x = WIDE
	words.add_child(_line)
	add_child(words)
	_tell(KitText.NAMES[run.hand.id], KitText.KIT_LINES[run.hand.id])


func _row_of(kit: Kit) -> HBoxContainer:
	var row: HBoxContainer = _row(kit.id, KitLook.kit_color(kit.id))
	if not kit.in_hand:
		row.get_child(0).modulate.a = NOT_IN_HAND
	var with_keys: Array[StringName] = [Kit.LEFT, Kit.RIGHT]
	with_keys.append_array(kit.keys.keys())
	for ability in with_keys:
		if kit.knows(ability):
			var words: Array = KitText.of(kit.id, ability)
			_tile(row, KitIcons.ability(kit.id, ability), kit.keys.get(ability, ability), words[0], words[1])
	# What it has without a button: the kinds in his army, and the way he picked.
	for ability in kit.order:
		if not kit.keys.has(ability) and kit.knows(ability):
			var words: Array = KitText.of(kit.id, ability)
			_tile(row, KitIcons.ability(kit.id, ability), &"", words[0], words[1])
	for way in kit.all_ways():
		_tile(row, way, &"", KitText.KNACKS[way][0], KitText.KNACKS[way][1])
	return row


func _row(icon: StringName, color: Color, times: int = 2) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", APART)
	var mark := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = color
	style.border_width_left = 4
	style.content_margin_left = 8.0
	style.content_margin_right = 4.0
	mark.add_theme_stylebox_override(&"panel", style)
	var picture: KitIcon = KitIcons.image(icon, times)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.custom_minimum_size.x = MARK_WIDE
	mark.add_child(picture)
	row.add_child(mark)
	return row


func _tile(row: HBoxContainer, icon: StringName, button: StringName, called: String, line: String) -> void:
	var tile: Button = MenuLook.button("", TILE.x)
	tile.custom_minimum_size = TILE
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	tile.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture: KitIcon = KitIcons.image(icon, 2)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	if button != &"":
		column.add_child(_key(button))
	var name_and_key: String = called if button == &"" else "%s  (%s)" % [called, KitText.button(button)]
	tile.focus_entered.connect(_tell.bind(name_and_key, line))
	tile.mouse_entered.connect(_tell.bind(name_and_key, line))
	row.add_child(tile)
	_tiles.append([tile, name_and_key, line])


## Its key, or a picture of it where there is one.
func _key(button: StringName) -> Control:
	var picture: StringName = KitHud.picture_of_key(button)
	if picture != &"":
		var drawn: KitIcon = KitIcons.image(picture, 1)
		drawn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		return drawn
	var word: Label = MenuLook.label(KitText.button(button, true), 12, MenuLook.TEXT)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.clip_text = true
	return word


func _tell(called: String, line: String) -> void:
	_name.text = called
	_line.text = KitText.with_buttons(line)
