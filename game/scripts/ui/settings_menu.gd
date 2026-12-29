class_name SettingsMenu
extends SettingsPage
## The Settings page (P2-72, spec v1.87), from the pause and from the start
## screen: the window, text and icons, the picture, sound, the mouse and the
## view. Every turn counts at once and is kept (PlaySettings).

## Something he sees or hears was turned.
signal turned(id: StringName)

const LIST: Array[Array] = [
	[&"full", UiText.SETTINGS_FULL, &"full"],
	[&"size", UiText.SETTINGS_SIZE, &"text_size"],
	[&"fine", UiText.SETTINGS_FINE, &"picture"],
	[&"view", UiText.SETTINGS_VIEW, &"eye"],
	[&"shake", UiText.SETTINGS_SHAKE, &"rumble"],
	[&"sound", UiText.SETTINGS_SOUND, &"sound"],
	[&"voices", UiText.SETTINGS_VOICES, &"talk"],
	[&"mouse_speed", UiText.SETTINGS_MOUSE, &"mouse"],
	[&"turned_round", UiText.SETTINGS_UP, &"up_down"],
	[&"keys", UiText.KEYS_TITLE, &"keys"],
	[&"controller", UiText.PAD_TITLE, &"controller"],
]

## What the camera's tuning has, up and down (degrees): the row says it left and right.
var tuned_view: float = 62.0
var controller: PadMenu
var keys: KeysMenu


func _title() -> String:
	return UiText.SETTINGS_TITLE


func _hint() -> String:
	return UiText.PAD_HINT


func _rows_of() -> Array[Array]:
	return LIST


func _ready() -> void:
	super._ready()
	# The pages it leads to lie over it.
	layer -= 1


func _is_there(id: StringName) -> bool:
	return id != &"controller" or KitPad.is_there()


func open() -> void:
	PlaySettings.read()
	super.open()


## Back from one of the pages it leads to.
func come_back(from: StringName) -> void:
	_write()
	_rows[from].grab_focus()


func _value(id: StringName) -> Array:
	match id:
		&"full":
			return [UiText.ON if is_inside_tree() and PlaySettings.is_full(get_window()) else UiText.OFF, 0, 0]
		&"size":
			var cut: bool = is_inside_tree() and PlaySettings.is_held_back(get_window().size)
			return [UiText.SETTINGS_AS_FITS if cut else UiText.SETTINGS_SIZES[PlaySettings.size], PlaySettings.size, PlaySettings.SIZES.size()]
		&"fine":
			return [UiText.SETTINGS_ALL if PlaySettings.fine else UiText.SETTINGS_FAST, 0, 0]
		&"view":
			return ["%d°" % PlaySettings.view_across(PlaySettings.view_of(tuned_view)), PadSettings.step_of(PlaySettings.VIEWS, PlaySettings.view), PlaySettings.VIEWS.size()]
		&"shake":
			var step: int = PadSettings.step_of(PlaySettings.SHAKES, PlaySettings.shake)
			return [UiText.SETTINGS_SHAKES[step], step, PlaySettings.SHAKES.size()]
		&"sound":
			return [UiText.OFF if PlaySettings.sound == 0 else str(PlaySettings.sound), PlaySettings.sound, PlaySettings.LOUDEST + 1]
		&"voices":
			return [UiText.ON if PlaySettings.voices else UiText.SETTINGS_ONLY_READ, 0, 0]
		&"mouse_speed":
			return ["%.2f" % PlaySettings.mouse_speed, PadSettings.step_of(PlaySettings.MOUSE_SPEEDS, PlaySettings.mouse_speed), PlaySettings.MOUSE_SPEEDS.size()]
		&"turned_round":
			return [UiText.LOOK_DOWN if PlaySettings.turned_round else UiText.LOOK_UP, 0, 0]
	return []


func _turn(id: StringName, by: int) -> void:
	match id:
		&"keys":
			keys.open()
			return
		&"controller":
			controller.open()
			return
		&"full":
			PlaySettings.full = 0 if PlaySettings.is_full(get_window()) else 1
		&"size":
			PlaySettings.size = clampi(PlaySettings.size + by, 0, PlaySettings.SIZES.size() - 1)
		&"fine":
			PlaySettings.fine = not PlaySettings.fine
		&"view":
			PlaySettings.view = _step(PlaySettings.VIEWS, PlaySettings.view, by)
		&"shake":
			PlaySettings.shake = _step(PlaySettings.SHAKES, PlaySettings.shake, by)
		&"sound":
			PlaySettings.sound = clampi(PlaySettings.sound + by, 0, PlaySettings.LOUDEST)
			AudioServer.set_bus_mute(AudioServer.get_bus_index(PlaySettings.BUS), false)
		&"voices":
			PlaySettings.voices = not PlaySettings.voices
		&"mouse_speed":
			PlaySettings.mouse_speed = _step(PlaySettings.MOUSE_SPEEDS, PlaySettings.mouse_speed, by)
		&"turned_round":
			PlaySettings.turned_round = not PlaySettings.turned_round
	PlaySettings.save()
	PlaySettings.apply(get_window())
	turned.emit(id)


## F11 and Alt+Enter, whether this page is open or not.
func _input(event: InputEvent) -> void:
	if keys.is_open or controller.is_open:
		return
	if event.is_action_pressed("toggle_full", false, true):
		change(&"full", 1)
		get_viewport().set_input_as_handled()
		return
	super._input(event)


## The next step, and not round again: louder than loudest isn't silent.
static func _step(steps: Array[float], now: float, by: int) -> float:
	return steps[clampi(PadSettings.step_of(steps, now) + by, 0, steps.size() - 1)]
