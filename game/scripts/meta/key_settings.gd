class_name KeySettings
extends RefCounted
## Which key or mouse button does what (P2-73, spec v1.87), where the player
## has changed it. A code is a key's place on the keyboard (physical keycode),
## or a mouse button below 0. What he changed is PlaySettings.keys, kept in its
## file; the rest is as setup_input_map.gd made it. A key does one thing: given
## to another action, the two change places.

## The actions he can change, in the order of the page.
const ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"kit_space", &"kit_under", &"kit_over", &"kit_next", &"kit_prev",
	&"kit_left", &"kit_right", &"kit_q", &"kit_e", &"kit_r", &"kit_f",
]
## These stay: the pause, sound, the numbers and the function keys.
const TAKEN: Array[Key] = [KEY_ESCAPE, KEY_P, KEY_M, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0,
	KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12, KEY_CTRL, KEY_META, KEY_ALT]
const MOUSE: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "Left button", MOUSE_BUTTON_RIGHT: "Right button", MOUSE_BUTTON_MIDDLE: "Middle button",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_XBUTTON1: "Side button", MOUSE_BUTTON_XBUTTON2: "Other side button",
}

## In a small box on the HUD.
const SHORT: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "LEFT", MOUSE_BUTTON_RIGHT: "RIGHT", MOUSE_BUTTON_MIDDLE: "WHEEL", MOUSE_BUTTON_WHEEL_UP: "UP",
	MOUSE_BUTTON_WHEEL_DOWN: "DOWN", MOUSE_BUTTON_XBUTTON1: "SIDE", MOUSE_BUTTON_XBUTTON2: "SIDE 2",
}

static var _called: Dictionary[int, String] = {}
static var _is_put: bool = false


## The key of an action now.
static func of(action: StringName) -> int:
	return int(PlaySettings.keys.get(action, made(action)))


## The key it came with.
static func made(action: StringName) -> int:
	var setting: Dictionary = ProjectSettings.get_setting("input/" + action, {})
	for event: InputEvent in setting.get("events", []):
		var code: int = code_of(event)
		if code != 0:
			return code
	return 0


## A key's or a mouse button's code; 0 for anything else.
static func code_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode
	if event is InputEventMouseButton:
		return -(event as InputEventMouseButton).button_index
	return 0


## False: this one can't be had.
static func can_have(code: int) -> bool:
	return MOUSE.has(-code) if code < 0 else code > 0 and code not in TAKEN


## Gives it to an action; whichever had it gets that action's old one.
static func give(action: StringName, code: int) -> bool:
	if not can_have(code):
		return false
	var before: int = of(action)
	for other in ACTIONS:
		if other != action and of(other) == code:
			_keep(other, before)
	_keep(action, code)
	put()
	return true


static func _keep(action: StringName, code: int) -> void:
	if code == made(action):
		PlaySettings.keys.erase(action)
	else:
		PlaySettings.keys[action] = code


static func all_as_made() -> void:
	PlaySettings.keys.clear()
	put()


## Into the InputMap, for as long as the game runs. A controller's buttons stay.
static func put() -> void:
	if PlaySettings.keys.is_empty() and not _is_put:
		return
	_is_put = true
	for action in ACTIONS:
		var code: int = of(action)
		var has: Array[InputEvent] = InputMap.action_get_events(action).filter(func(one: InputEvent) -> bool: return code_of(one) != 0)
		if has.size() == 1 and code_of(has[0]) == code:
			continue
		for old in has:
			InputMap.action_erase_event(action, old)
		InputMap.action_add_event(action, _event(code))


static func _event(code: int) -> InputEvent:
	if code < 0:
		var button := InputEventMouseButton.new()
		button.device = -1
		button.button_index = -code as MouseButton
		return button
	var key := InputEventKey.new()
	key.device = -1
	key.physical_keycode = code as Key
	return key


## What it says on that key of his own keyboard.
static func called(code: int, short: bool = false) -> String:
	if code < 0:
		return SHORT[-code] if short else MOUSE[-code]
	if not _called.has(code):
		var here: Key = code as Key
		if DisplayServer.get_name() != "headless":
			var on_his: Key = DisplayServer.keyboard_get_keycode_from_physical(here)
			here = on_his if on_his != KEY_NONE else here
		_called[code] = OS.get_keycode_string(here)
	return _called[code]
