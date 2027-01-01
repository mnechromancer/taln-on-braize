class_name PadMenu
extends SettingsPage
## The Controller page (P2-53, spec v1.68): the gyro, how fast the sticks and
## the gyro turn the view, which way is up, whether it shakes, and its light.
## What he sets is kept (PadSettings).


func _title() -> String:
	return UiText.PAD_TITLE


func _hint() -> String:
	return UiText.PAD_HINT


func _rows_of() -> Array[Array]:
	return [
		[&"gyro", UiText.PAD_GYRO, &"gyro"],
		[&"gyro_speed", UiText.PAD_GYRO_SPEED, &"gyro_speed"],
		[&"stick_speed", UiText.PAD_STICK_SPEED, &"stick"],
		[&"turned_round", UiText.PAD_UP, &"up_down"],
		[&"shakes", UiText.PAD_SHAKES, &"rumble"],
		[&"light", UiText.PAD_LIGHT, &"glow"],
	]


## Many have no light.
func _is_there(id: StringName) -> bool:
	return id != &"light" or KitPad.has_light()


func open() -> void:
	PadSettings.read()
	super.open()


func _value(id: StringName) -> Array:
	match id:
		&"gyro":
			return [UiText.PAD_GYRO_WHEN[PadSettings.gyro] if KitPad.has_gyro() else UiText.PAD_NO_GYRO, 0, 0]
		&"gyro_speed":
			return ["%.1f" % PadSettings.gyro_speed, PadSettings.step_of(PadSettings.GYRO_SPEEDS, PadSettings.gyro_speed), PadSettings.GYRO_SPEEDS.size()]
		&"stick_speed":
			return ["%.2f" % PadSettings.stick_speed, PadSettings.step_of(PadSettings.SPEEDS, PadSettings.stick_speed), PadSettings.SPEEDS.size()]
		&"turned_round":
			return [UiText.LOOK_DOWN if PadSettings.turned_round else UiText.LOOK_UP, 0, 0]
		&"shakes":
			return [UiText.ON if PadSettings.shakes else UiText.OFF, 0, 0]
		&"light":
			return [UiText.PAD_LIGHT_IS if PadSettings.light else UiText.OFF, 0, 0]
	return []


func _turn(id: StringName, by: int) -> void:
	match id:
		&"gyro":
			PadSettings.gyro = posmod(PadSettings.gyro + by, PadSettings.Gyro.size()) as PadSettings.Gyro
		&"gyro_speed":
			PadSettings.gyro_speed = PadSettings.next_of(PadSettings.GYRO_SPEEDS, PadSettings.gyro_speed, by)
		&"stick_speed":
			PadSettings.stick_speed = PadSettings.next_of(PadSettings.SPEEDS, PadSettings.stick_speed, by)
		&"turned_round":
			PadSettings.turned_round = not PadSettings.turned_round
		&"shakes":
			PadSettings.shakes = not PadSettings.shakes
		&"light":
			PadSettings.light = not PadSettings.light
	PadSettings.save()
