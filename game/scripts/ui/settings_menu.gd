class_name SettingsMenu
extends SettingsPage
## The Settings page (P2-72, spec v1.87; P2-89), from the pause and from the start
## screen: the pages for the picture, sound, keys and controller, and the mouse.
## Every turn counts at once and is kept (PlaySettings).

const LIST: Array[Array] = [
	[&"picture", UiText.PICTURE_TITLE, &"picture"],
	[&"sound", UiText.SOUND_TITLE, &"sound"],
	[&"keys", UiText.KEYS_TITLE, &"keys"],
	[&"controller", UiText.PAD_TITLE, &"controller"],
	[&"mouse_speed", UiText.SETTINGS_MOUSE, &"mouse"],
	[&"turned_round", UiText.SETTINGS_UP, &"up_down"],
	[&"stays", UiText.SETTINGS_STAYS, &"under"],
	[&"hard", UiText.SETTINGS_HARD, &"they"],
	[&"answers", UiText.SETTINGS_ANSWERS, &"again"],
]

var picture: PictureMenu
var controller: PadMenu
var keys: KeysMenu
var sound: SoundMenu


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


func _process(_delta: float) -> void:
	_cover.modulate.a = 0.0 if is_behind() else 1.0


## One of the pages it leads to lies over it.
func is_behind() -> bool:
	return picture.is_open or sound.is_open or keys.is_open or controller.is_open


## Back from one of the pages it leads to.
func come_back(from: StringName) -> void:
	_write()
	_rows[from].grab_focus()


func _value(id: StringName) -> Array:
	match id:
		&"mouse_speed":
			return ["%.2f" % PlaySettings.mouse_speed, PadSettings.step_of(PlaySettings.MOUSE_SPEEDS, PlaySettings.mouse_speed), PlaySettings.MOUSE_SPEEDS.size()]
		&"turned_round":
			return [UiText.LOOK_DOWN if PlaySettings.turned_round else UiText.LOOK_UP, 0, 0]
		&"stays":
			return [UiText.STAYS[int(PlaySettings.stays)], 0, 0]
		&"hard":
			return [UiText.HARD[PlaySettings.hard], PlaySettings.hard, UiText.HARD.size()]
		&"answers":
			return [UiText.ANSWERS[int(PlaySettings.answers)], 0, 0]
	return []


func _turn(id: StringName, by: int) -> void:
	match id:
		&"picture":
			picture.open()
			return
		&"sound":
			sound.open()
			return
		&"keys":
			keys.open()
			return
		&"controller":
			controller.open()
			return
		&"mouse_speed":
			PlaySettings.mouse_speed = step(PlaySettings.MOUSE_SPEEDS, PlaySettings.mouse_speed, by)
		&"turned_round":
			PlaySettings.turned_round = not PlaySettings.turned_round
		&"stays":
			PlaySettings.stays = not PlaySettings.stays
		&"hard":
			PlaySettings.hard = clampi(PlaySettings.hard + by, 0, PlaySettings.HARD - 1)
		&"answers":
			PlaySettings.answers = not PlaySettings.answers
	PlaySettings.save()
	PlaySettings.apply(get_window())


## Nothing here while one of its pages lies over it.
func _input(event: InputEvent) -> void:
	if not is_behind():
		super._input(event)


## The next step, and not round again: louder than loudest isn't silent.
static func step(steps: Array[float], now: float, by: int) -> float:
	return steps[clampi(PadSettings.step_of(steps, now) + by, 0, steps.size() - 1)]
