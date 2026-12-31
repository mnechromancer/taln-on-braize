class_name PictureMenu
extends SettingsPage
## The Picture page (P2-89, spec v2.03), from Settings: the window, how big text
## and icons are, how big the picture's pixels, its glow, how much of the place
## it shows and whether it shakes. Every turn shows at once and is kept (PlaySettings).

## Something he sees was turned.
signal turned(id: StringName)

const LIST: Array[Array] = [
	[&"full", UiText.SETTINGS_FULL, &"full"],
	[&"size", UiText.SETTINGS_SIZE, &"text_size"],
	[&"pixels", UiText.SETTINGS_PIXELS, &"pixels"],
	[&"fine", UiText.SETTINGS_FINE, &"glow"],
	[&"view", UiText.SETTINGS_VIEW, &"eye"],
	[&"shake", UiText.SETTINGS_SHAKE, &"rumble"],
	[&"flashes", UiText.SETTINGS_FLASHES, &"flash"],
]

## What the camera's tuning has, up and down (degrees): the row says it left and right.
var tuned_view: float = 62.0


func _title() -> String:
	return UiText.PICTURE_TITLE


func _hint() -> String:
	return UiText.PAD_HINT


func _rows_of() -> Array[Array]:
	return LIST


func open() -> void:
	PlaySettings.read()
	super.open()


func _value(id: StringName) -> Array:
	match id:
		&"full":
			return [UiText.ON if is_inside_tree() and PlaySettings.is_full(get_window()) else UiText.OFF, 0, 0]
		&"size":
			var cut: bool = is_inside_tree() and PlaySettings.is_held_back(get_window().size)
			return [UiText.SETTINGS_AS_FITS if cut else UiText.SETTINGS_SIZES[PlaySettings.size], PlaySettings.size, PlaySettings.SIZES.size()]
		&"pixels":
			var called: String = UiText.SETTINGS_PIXEL_SIZES[PlaySettings.pixels]
			if PlaySettings.pixels == 0 and PlaySettings.slower > 0:
				called = UiText.SETTINGS_BY_ITSELF % UiText.SETTINGS_PIXEL_SIZES[mini(PlaySettings.slower + 1, PlaySettings.PIXELS.size())]
			return [called, PlaySettings.pixels, PlaySettings.PIXELS.size() + 1]
		&"fine":
			return [UiText.SETTINGS_ALL if PlaySettings.is_fine() else UiText.SETTINGS_FAST, 0, 0]
		&"view":
			return ["%d°" % PlaySettings.view_across(PlaySettings.view_of(tuned_view)), PadSettings.step_of(PlaySettings.VIEWS, PlaySettings.view), PlaySettings.VIEWS.size()]
		&"shake":
			var step: int = PadSettings.step_of(PlaySettings.SHAKES, PlaySettings.shake)
			return [UiText.SETTINGS_SHAKES[step], step, PlaySettings.SHAKES.size()]
		&"flashes":
			var step: int = PadSettings.step_of(PlaySettings.FLASHES, PlaySettings.flashes)
			return [UiText.SETTINGS_SHAKES[step], step, PlaySettings.FLASHES.size()]
	return []


func _turn(id: StringName, by: int) -> void:
	match id:
		&"full":
			PlaySettings.full = 0 if PlaySettings.is_full(get_window()) else 1
		&"size":
			PlaySettings.size = clampi(PlaySettings.size + by, 0, PlaySettings.SIZES.size() - 1)
		&"pixels":
			PlaySettings.pixels = clampi(PlaySettings.pixels + by, 0, PlaySettings.PIXELS.size())
		&"fine":
			# The game took it, and he wants it back: then he has it.
			if PlaySettings.fine and not PlaySettings.is_fine():
				PlaySettings.slower = PlaySettings.PIXELS.size() - 1
			else:
				PlaySettings.fine = not PlaySettings.fine
		&"view":
			PlaySettings.view = SettingsMenu.step(PlaySettings.VIEWS, PlaySettings.view, by)
		&"shake":
			PlaySettings.shake = SettingsMenu.step(PlaySettings.SHAKES, PlaySettings.shake, by)
		&"flashes":
			PlaySettings.flashes = SettingsMenu.step(PlaySettings.FLASHES, PlaySettings.flashes, by)
	PlaySettings.save()
	PlaySettings.apply(get_window())
	turned.emit(id)


## F11 and Alt+Enter, whether this page is open or not.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_full", false, true):
		change(&"full", 1)
		get_viewport().set_input_as_handled()
		return
	super._input(event)
