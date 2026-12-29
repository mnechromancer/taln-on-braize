class_name SoundMenu
extends SettingsPage
## The Sound page (P2-87, spec v2.01), from Settings: how loud all of it is, how
## loud the music is under it, and whether Taln and Toa'uma can be heard. Every
## turn is heard at once and kept (PlaySettings).

const LIST: Array[Array] = [
	[&"sound", UiText.SOUND_ALL, &"sound"],
	[&"music", UiText.SOUND_MUSIC, &"music"],
	[&"voices", UiText.SOUND_VOICES, &"talk"],
]


func _title() -> String:
	return UiText.SOUND_TITLE


func _hint() -> String:
	return UiText.PAD_HINT


func _rows_of() -> Array[Array]:
	return LIST


func open() -> void:
	PlaySettings.read()
	super.open()


func _value(id: StringName) -> Array:
	match id:
		&"sound":
			return _steps(PlaySettings.sound)
		&"music":
			return _steps(PlaySettings.music)
		&"voices":
			return [UiText.ON if PlaySettings.voices else UiText.SOUND_ONLY_READ, 0, 0]
	return []


static func _steps(now: int) -> Array:
	return [UiText.OFF if now == 0 else str(now), now, PlaySettings.LOUDEST + 1]


func _turn(id: StringName, by: int) -> void:
	match id:
		&"sound":
			PlaySettings.sound = clampi(PlaySettings.sound + by, 0, PlaySettings.LOUDEST)
			# Whoever turns this wants to hear it, M or not.
			AudioServer.set_bus_mute(AudioServer.get_bus_index(PlaySettings.BUS), false)
		&"music":
			PlaySettings.music = clampi(PlaySettings.music + by, 0, PlaySettings.LOUDEST)
		&"voices":
			PlaySettings.voices = not PlaySettings.voices
	PlaySettings.save()
	PlaySettings.apply(get_window())
