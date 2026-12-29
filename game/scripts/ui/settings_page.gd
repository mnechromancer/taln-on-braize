class_name SettingsPage
extends CanvasLayer
## A page of settings over whatever is open (P2-72): a row for each, its icon,
## its name and what it is set to. A press goes on to the next, left and right
## go back and on, and so do the two arrows for the mouse. Whoever extends this
## says which rows there are (_rows_of), what they are set to (_value) and what
## a turn does (_turn).

signal closed

const WIDTH := 560.0
const SHADE := 0.75
const BACK := &"back"

var is_open: bool = false

var _cover: ColorRect
var _rows: Dictionary[StringName, Button] = {}
var _names: Dictionary[StringName, String] = {}
var _values: Dictionary[StringName, SettingValue] = {}
var _hint_label: Label


func _title() -> String:
	return ""


func _hint() -> String:
	return ""


## [id, name, icon] of each, without the way back.
func _rows_of() -> Array[Array]:
	return []


## [words, step, how many steps] of a row; empty for one that leads somewhere.
func _value(_id: StringName) -> Array:
	return []


func _turn(_id: StringName, _by: int) -> void:
	pass


func _is_there(_id: StringName) -> bool:
	return true


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column: VBoxContainer = MenuLook.panel(self, SHADE)
	column.add_theme_constant_override(&"separation", 8)
	_cover = MenuLook.cover_of(column)
	column.add_child(MenuLook.label(_title(), 28, MenuLook.HONOR))
	_build(column)
	_hint_label = MenuLook.label(_hint(), 13, MenuLook.TEXT)
	column.add_child(_hint_label)
	_cover.visible = false


## Every row, one under the other.
func _build(column: VBoxContainer) -> void:
	for one: Array in _rows_of():
		_add(column, one[0], one[1], one[2])
	_add(column, BACK, UiText.SETTINGS_BACK, &"back")


func _add(into: Container, id: StringName, called: String, icon: StringName, wide: float = WIDTH) -> void:
	var row: Button = MenuLook.button(called, wide, icon)
	row.pressed.connect(func() -> void: change(id, _way_of_press(id)))
	into.add_child(row)
	_rows[id] = row
	_names[id] = called
	if id == BACK or _value(id).is_empty():
		return
	var value := SettingValue.new()
	value.position = Vector2(wide - SettingValue.WIDE - 6.0, 0.0)
	row.add_child(value)
	_values[id] = value
	for lights: Signal in [row.focus_entered, row.mouse_entered, row.focus_exited, row.mouse_exited]:
		lights.connect(func() -> void: value.is_lit = row.has_focus() or row.is_hovered())


## The mouse on a row's left arrow goes back.
func _way_of_press(id: StringName) -> int:
	if not _values.has(id) or not _rows[id].is_hovered():
		return 1
	var x: float = _values[id].get_local_mouse_position().x
	return -1 if x >= -6.0 and x < SettingValue.ARROW + 6.0 else 1


func open() -> void:
	is_open = true
	UiSounds.hush()
	_cover.visible = true
	_write()
	for id in _rows:
		if _rows[id].visible:
			_rows[id].grab_focus()
			break


func close() -> void:
	if not is_open:
		return
	is_open = false
	_cover.visible = false
	closed.emit()


## Turns a row by one, on or back.
func change(id: StringName, by: int) -> void:
	if id == BACK:
		UiSounds.press(_rows[id])
		close()
		return
	_turn(id, by)
	if not _values.has(id) or not _rows[id].has_focus():
		return _write()
	UiSounds.play(&"ui_move", _rows[id])
	_write()


## What the rows say, in order (for checks).
func row_texts() -> Array[String]:
	var texts: Array[String] = []
	for id in _rows:
		if _rows[id].visible:
			texts.append("%s: %s" % [_names[id], _values[id].text] if _values.has(id) else _names[id])
	return texts


func _write() -> void:
	for id in _rows:
		_rows[id].visible = id == BACK or _is_there(id)
	for id in _values:
		var now: Array = _value(id)
		_values[id].show_as(now[0], now[1], now[2])


## Before the rows themselves: left and right are theirs.
func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel") or KitPad.is_back(event) or event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		for id in _values:
			if _rows[id].has_focus():
				change(id, 1 if event.is_action_pressed("ui_right", true) else -1)
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).physical_keycode in range(KEY_1, KEY_9 + 1):
		# The numbers belong to the menu under it.
		pass
	else:
		return
	get_viewport().set_input_as_handled()
