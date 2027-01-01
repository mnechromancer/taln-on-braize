extends "res://tools/checks/p2_41_base.gd"
## P2-136: what each of his buttons does, in the pause (spec v2.50): a row for
## each kit he has, a picture for each thing it can do, his ways out, the words
## for the one he points at, nothing of it at the station without names, and a
## page of its own that has the screen to itself.
## MANUAL: whether one finds the picture one looks for.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_136_checks.gd

const FITS := Vector2(1280.0, 720.0)

var pause: PauseMenu
var sheet: KitButtons


func _run() -> void:
	await _check_first()
	await _check_all()
	await _check_keys()
	await _check_where_not()
	await _check_pages()


func _open() -> void:
	if pause and is_instance_valid(pause) and pause.is_open:
		pause.close()
	pause = run.pause_menu
	sheet = pause._buttons
	pause.open()
	await process_frame
	await process_frame


func _at(id: StringName, way: KitMarch.State = null) -> void:
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	var station: KitStation = (load("res://data/tuning/kits/kit_story_tuning.tres") as KitStoryTuning).station(id)
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	run.hands.by_player = false
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station, false, null, way)
	await _ticks(6)


func _names() -> Array:
	return sheet._tiles.map(func(one: Array) -> String: return (one[1] as String).get_slice("  (", 0))


func _everything() -> void:
	for kit in run.kits:
		kit.owned = true
		for ability in kit.order:
			kit.known[ability] = true


func _size() -> Vector2:
	return (pause._cover.get_child(0).get_child(0) as Control).size


func _check_first() -> void:
	await _fresh(&"meteor", false)
	run.hand.known.clear()
	await _open()
	var ways: Array = KitText.WAYS.map(func(one: Array) -> String: return one[2])
	_check("First kit: its two buttons and the three he always has, and no others", _names() == [KitText.LEFT[&"meteor"][0], KitText.RIGHT[&"meteor"][0]] + ways, str(_names()))
	_check("First kit: it says what the kit is about before he points at anything", sheet._name.text == KitText.NAMES[&"meteor"] and sheet._line.text == KitText.KIT_LINES[&"meteor"], sheet._line.text)
	run.hand.known[&"cairn"] = true
	await _open()
	_check("First kit: what it learns is there the next time", _names().has(KitText.ABILITIES[&"cairn"][0]), str(_names()))
	pause.close()


func _check_all() -> void:
	_everything()
	for kit in run.kits:
		kit.knack = KitKnack.OF[kit.id][0]
	await _open()
	var names: Array = _names()
	var missing: Array = []
	for kit in run.kits:
		for ability: StringName in [Kit.LEFT, Kit.RIGHT] + kit.keys.keys() + kit.order:
			if not names.has(KitText.of(kit.id, ability)[0]):
				missing.append("%s %s" % [kit.id, ability])
		if not names.has(KitText.KNACKS[kit.knack][0]):
			missing.append(kit.knack)
	_check("All four: everything each of them can do, once", missing.is_empty() and names.size() == 5 * 2 + 1 + 1 + 2 + 3 + 3 + 4 + 4 + 0, "%d, missing %s" % [names.size(), missing])
	_check("All four: it fits the smallest screen", _size().x <= FITS.x and _size().y <= FITS.y, str(_size()))
	var bad: Array = []
	var before: float = _size().y
	for one: Array in sheet._tiles:
		(one[0] as Button).grab_focus()
		await process_frame
		if sheet._name.text != one[1] or sheet._line.text.is_empty() or sheet._line.text.contains("{") or absf(_size().y - before) > 0.5:
			bad.append("%s %.0f, %.0f before, words %.0f" % [one[1], _size().y, before, sheet._line.size.y])
	_check("All four: each says what it does, and nothing moves for it", bad.is_empty(), str(bad))
	pause.close()


func _check_keys() -> void:
	var kept: int = KeySettings.of(&"kit_q")
	KeySettings.give(&"kit_q", KEY_V)
	await _open()
	var there: Array = sheet._tiles.map(func(one: Array) -> String: return one[1])
	_check("Keys: by the name of the key he gave it", there.has("%s  (V)" % KitText.ABILITIES[&"cairn"][0]), str(there.slice(0, 4)))
	pause.close()
	KeySettings.give(&"kit_q", kept)
	KitPad.on = true
	await _open()
	there = sheet._tiles.map(func(one: Array) -> String: return one[1])
	_check("Keys: and by the controller's where he plays with one", there.has("%s  (%s)" % [KitText.ABILITIES[&"cairn"][0], KitText.PAD_BUTTONS[KitPad.maker()][&"q"]]), str(there.slice(0, 4)))
	pause.close()
	KitPad.on = false


func _check_where_not() -> void:
	await _at(&"stair")
	await _open()
	_check("The station without names: none of it", not sheet.visible and pause._here.visible, "")
	pause.close()
	var tuning: KitStoryTuning = run.story.tuning
	await _at(&"count", KitMarch.fresh(tuning, 8))
	_everything()
	run.story.without.assign(run.story.without.filter(func(one: KitStation) -> bool: return one.rule != KitStation.Rule.NAMES))
	await _open()
	_check("The whole way: beside everything he goes without it still fits", pause._here.visible and sheet.visible and _size().x <= FITS.x and _size().y <= FITS.y, "%s, %d things" % [_size(), run.story.without.size()])
	pause.close()


func _check_pages() -> void:
	await _fresh(&"meteor", true)
	await _open()
	pause.press(&"settings")
	await process_frame
	await process_frame
	_check("Pages: the pause is gone from behind the settings", pause.is_open and pause._cover.modulate.a == 0.0 and pause.settings._cover.modulate.a == 1.0, "")
	pause.settings.change(&"picture", 1)
	await process_frame
	await process_frame
	_check("Pages: and the settings from behind the picture's page", pause.settings.picture.is_open and pause.settings._cover.modulate.a == 0.0, "")
	pause.settings.picture.close()
	pause.settings.close()
	await process_frame
	await process_frame
	_check("Pages: back again, on the row he came from", pause._cover.modulate.a == 1.0 and pause._rows[&"settings"].has_focus(), "")
	pause.close()
	var font: Font = ThemeDB.fallback_font
	var wide: float = font.get_string_size(UiText.PAD_NO_GYRO, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x
	_check("Pages: a controller without a gyro says so in the room there is", wide <= SettingValue.WIDE - SettingValue.ARROW * 2.0, "%.0f" % wide)
