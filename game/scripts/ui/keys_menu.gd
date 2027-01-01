class_name KeysMenu
extends SettingsPage
## The Keys page (P2-73, spec v1.87): what each key and mouse button does. Pick
## one, press the key it should have; the one that had it gets the old one.
## Kept with the settings (KeySettings, PlaySettings).

const AS_MADE := &"as_made"
const HALF := 330.0
const APART := 8.0

## The action that waits for its key, or &"".
var waits_for: StringName = &""
var _refused: bool = false


func _title() -> String:
	return UiText.KEYS_TITLE


func _hint() -> String:
	return UiText.KEYS_HINT


func _build(column: VBoxContainer) -> void:
	var two := HBoxContainer.new()
	two.add_theme_constant_override(&"separation", int(APART))
	column.add_child(two)
	var sides: Array[VBoxContainer] = []
	for i in 2:
		var side := VBoxContainer.new()
		side.add_theme_constant_override(&"separation", int(APART))
		two.add_child(side)
		sides.append(side)
	# What his legs do on the left, what his hands do on the right.
	for action in KeySettings.ACTIONS:
		var hands: bool = action in [&"kit_left", &"kit_right", &"kit_q", &"kit_e", &"kit_r", &"kit_f"]
		_add(sides[int(hands)], action, UiText.KEYS[action], &"", HALF)
		_values[action].is_key = true
	_add(sides[1], AS_MADE, UiText.KEYS_AS_MADE, &"again", HALF)
	_add(sides[1], BACK, UiText.SETTINGS_BACK, &"back", HALF)


func open() -> void:
	PlaySettings.read()
	waits_for = &""
	super.open()


func _value(id: StringName) -> Array:
	if id == AS_MADE:
		return []
	if id == waits_for:
		return [UiText.KEYS_NOT_THAT if _refused else UiText.KEYS_WAITS, 0, 0]
	return [KeySettings.called(KeySettings.of(id)), 0, 0]


func _turn(id: StringName, _by: int) -> void:
	if id == AS_MADE:
		KeySettings.all_as_made()
		PlaySettings.save()
	else:
		waits_for = id
		_refused = false


func _input(event: InputEvent) -> void:
	if not is_open or waits_for == &"":
		if is_open and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
			# From one side to the other, as the arrows go.
			return
		super._input(event)
		return
	if not event.is_pressed() or event.is_echo() or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	var code: int = KeySettings.code_of(event)
	if code == 0 or code == KEY_ESCAPE:
		waits_for = &""
	elif KeySettings.give(waits_for, code):
		PlaySettings.save()
		waits_for = &""
	else:
		_refused = true
	_write()
