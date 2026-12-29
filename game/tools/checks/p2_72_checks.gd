extends "res://tools/checks/p2_41_base.gd"
## P2-72 and P2-73: what the player sets for himself on the four-kit run (spec
## v1.87): the Settings page and the Keys page, from the pause and from the
## start screen, what each row does at once, that it is kept, how big text and
## icons are in a window, and that nobody's keys get lost.
## MANUAL: full screen and back (F11) on a real screen, and the sound.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_72_checks.gd

var page: SettingsMenu
var keys: KeysMenu


func _run() -> void:
	await _check_start()
	await _fresh(&"meteor", true)
	page = run.pause_menu.settings
	keys = page.keys
	await _check_pages()
	await _check_view()
	_check_size()
	await _check_picture()
	_check_sound()
	_check_kept()
	await _check_keys()
	KeySettings.all_as_made()
	root.content_scale_factor = 1.0
	root.size = Vector2i(64, 64)


func _tap_key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
		await process_frame


func _check_start() -> void:
	run = (load(KitMapLayout.scene_of(&"two")) as PackedScene).instantiate()
	root.add_child(run)
	run.hands.by_player = false
	for i in 14:
		await process_frame
	var menu: KitMenu = run.get_node(^"KitMenu")
	var texts: Array[String] = menu.option_texts()
	var at: int = texts.find("9   " + UiText.SETTINGS_TITLE)
	menu._held = 0.0
	menu.press(at)
	var settings: SettingsMenu = run.pause_menu.settings
	var opened: bool = settings.is_open
	# The numbers are the menu's under it: they do nothing there now.
	await _tap_key(KEY_3)
	var still: bool = settings.is_open and menu.asks == &"start"
	await _tap_key(KEY_ESCAPE)
	_check("Start: Settings opens from there, and Escape goes back to it", at == 8 and opened and still and not settings.is_open and menu.asks == &"start",
			"row %d, opened %s, still %s, asks %s, open %s" % [at, opened, still, menu.asks, settings.is_open])
	_check("Start: Quit has no number", texts[-1] == KitText.QUIT, texts[-1])
	run.queue_free()
	await process_frame
	paused = false


func _check_pages() -> void:
	var pause: PauseMenu = run.pause_menu
	pause.open()
	pause.press(&"settings")
	var rows: Array[String] = page.row_texts()
	_check("Page: every row says what it is set to", page.is_open and rows.size() == SettingsMenu.LIST.size()
			and rows.has("Sound: 10") and rows.has("Mouse forward: you look up") and rows.has("How much you see: 94°"), str(rows))
	page.change(&"keys", 1)
	var on_keys: bool = keys.is_open
	await _tap_key(KEY_ESCAPE)
	var back: bool = not keys.is_open and page.is_open and page._rows[&"keys"].has_focus()
	await _tap_key(KEY_ESCAPE)
	var back_again: bool = not page.is_open and pause.is_open and pause._rows[&"settings"].has_focus()
	await _tap_key(KEY_ESCAPE)
	_check("Page: Escape goes back one page at a time, to the row it came from", on_keys and back and back_again and not pause.is_open and not paused, "")
	var without: Array = SettingsMenu.LIST.map(func(one: Array) -> StringName: return one[2])
	_check("Page: each row has an icon", without.all(func(icon: StringName) -> bool: return KitIcons.has(icon)), "")


func _check_view() -> void:
	camera.aim_override = null
	camera.yaw = 0.0
	camera.pitch = 0.0
	camera.look_by(Vector2(100, 100))
	var yaw: float = camera.yaw
	var pitch: float = camera.pitch
	page.change(&"mouse_speed", 1)
	page.change(&"turned_round", 1)
	camera.yaw = 0.0
	camera.pitch = 0.0
	camera.look_by(Vector2(100, 100))
	_check("Mouse: faster, and forward looks down", is_equal_approx(camera.yaw, yaw * PlaySettings.mouse_speed) and PlaySettings.mouse_speed > 1.0
			and is_equal_approx(camera.pitch, -pitch * PlaySettings.mouse_speed) and pitch < 0.0, "%.3f, %.3f before" % [camera.yaw, yaw])
	# Text twice as big makes the canvas half as big, and a hand's way across the table no longer.
	root.size = Vector2i(3840, 2160)
	PlaySettings.apply(root)
	var twice: float = root.content_scale_factor
	camera.yaw = 0.0
	camera.look_by(Vector2(100, 0) / twice)
	_check("Mouse: as far as the hand goes, whatever size text has", twice > 2.0 and is_equal_approx(camera.yaw, yaw * PlaySettings.mouse_speed), "%.3f, text %.2f times" % [camera.yaw, twice])
	root.size = Vector2i(64, 64)
	PlaySettings.apply(root)
	page.change(&"mouse_speed", -1)
	page.change(&"turned_round", 1)

	camera.pitch = deg_to_rad(-9.0)
	await _seconds(1.0)
	var wide: float = camera.view_camera().fov
	page.change(&"view", 1)
	page.change(&"view", 1)
	await _seconds(1.5)
	_check("View: he sees 10 degrees more", absf(camera.view_camera().fov - wide - 10.0) < 0.5, "%.1f, %.1f before" % [camera.view_camera().fov, wide])
	page.change(&"view", -1)
	page.change(&"view", -1)

	var still: Basis = camera.view_camera().global_basis
	page.change(&"shake", -1)
	page.change(&"shake", -1)
	await _seconds(1.0)
	still = camera.view_camera().global_basis
	run.shake(1.0)
	await _ticks(4)
	var never: float = still.z.angle_to(camera.view_camera().global_basis.z)
	page.change(&"shake", 1)
	page.change(&"shake", 1)
	run.shake(1.0)
	await _ticks(4)
	var shaken: float = still.z.angle_to(camera.view_camera().global_basis.z)
	_check("View: it doesn't shake if he wants none", never < 0.0005 and shaken > 0.002, "%.4f, %.4f with it" % [never, shaken])


func _check_size() -> void:
	PlaySettings.size = 1
	var small: float = PlaySettings.scale_in(Vector2i(1280, 720))
	var full: float = PlaySettings.scale_in(Vector2i(1920, 1080))
	var four: float = PlaySettings.scale_in(Vector2i(3840, 2160))
	_check("Size: as made up to 900 lines, from there with the window", small == 1.0 and is_equal_approx(full, 1.2) and is_equal_approx(four, 2.4), "%.2f, %.2f, %.2f" % [small, full, four])
	var fits: bool = true
	for size in PlaySettings.SIZES.size():
		PlaySettings.size = size
		for window: Vector2i in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1512, 950), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(3440, 1440), Vector2i(1280, 1024)]:
			var left: Vector2 = Vector2(window) / PlaySettings.scale_in(window)
			fits = fits and left.x > 1279.0 and left.y > 719.0
	_check("Size: every screen still fits, however big he wants it", fits, "")
	PlaySettings.size = 3
	var row: String = "" if page == null else page._value(&"size")[0]
	PlaySettings.size = 1
	_check("Size: the row says when there is no room for more", PlaySettings.is_held_back(Vector2i(1280, 720)) == false and row == UiText.SETTINGS_AS_FITS, row)

	# In a window of 1080 lines the world has all of them, and lies over all of the window.
	var view: PixelView = run.find_children("*", "PixelView", true, false)[0]
	root.size = Vector2i(1920, 1080)
	PlaySettings.apply(root)
	view._resize()
	var covers: Vector2 = view.display.size * root.content_scale_factor
	_check("Size: the picture of the world stays as it was", is_equal_approx(root.content_scale_factor, 1.2) and view.internal_size == Vector2i(1920, 1080)
			and covers.distance_to(Vector2(1920, 1080)) < 1.0, "%s, over %.0v, text %.2f times" % [view.internal_size, covers, root.content_scale_factor])


func _check_picture() -> void:
	var place: KitPlace = run.get_node(^"KitPlace")
	var before: bool = place.fine and place._specks.visible
	page.change(&"fine", 1)
	await _ticks(2)
	var fast: bool = not place.fine and not place._specks.visible
	page.change(&"fine", 1)
	await _ticks(2)
	_check("Picture: without glow and dust at once, and with them again", before and fast and place.fine and place._specks.visible, "")


func _check_sound() -> void:
	var bus: int = AudioServer.get_bus_index(PlaySettings.BUS)
	for i in 20:
		page.change(&"sound", -1)
	var silent: float = AudioServer.get_bus_volume_db(bus)
	var least: int = PlaySettings.sound
	page.change(&"sound", 1)
	var quiet: float = AudioServer.get_bus_volume_db(bus)
	for i in 20:
		page.change(&"sound", 1)
	_check("Sound: from nothing to what it was made for, and not round again", least == 0 and silent < -60.0 and quiet < -20.0 and quiet > -50.0
			and PlaySettings.sound == PlaySettings.LOUDEST and is_zero_approx(AudioServer.get_bus_volume_db(bus)), "%.0f dB, one step %.0f dB" % [silent, quiet])


func _check_kept() -> void:
	PlaySettings.mouse_speed = 1.5
	PlaySettings.size = 2
	PlaySettings.shake = 0.5
	PlaySettings.keys = {&"kit_q": KEY_C}
	PlaySettings.save()
	PlaySettings.redirect(SETTINGS)
	_check("Kept: what he set is there the next time", PlaySettings.mouse_speed == 1.5 and PlaySettings.size == 2 and PlaySettings.shake == 0.5
			and PlaySettings.keys == ({&"kit_q": KEY_C} as Dictionary[StringName, int]), str(PlaySettings.keys))
	FileAccess.open(SETTINGS, FileAccess.WRITE).store_string('{ "sound": 99, "view": -700, "full": 4, "keys": { "kit_q": %d, "kit_w": 65, "kit_e": 0 } }' % KEY_ESCAPE)
	PlaySettings.redirect(SETTINGS)
	_check("Kept: a file with nonsense in it does no harm", PlaySettings.sound == PlaySettings.LOUDEST and PlaySettings.view == PlaySettings.VIEWS[0]
			and PlaySettings.full == 1 and PlaySettings.keys.is_empty(), "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	PlaySettings.redirect(SETTINGS)


func _check_keys() -> void:
	_check("Keys: what the page lists is what there is", KeySettings.ACTIONS.all(func(one: StringName) -> bool:
		return InputMap.has_action(one) and KeySettings.made(one) != 0 and UiText.KEYS.has(one)), "")
	keys.open()
	keys.change(&"kit_q", 1)
	var waits: bool = keys.row_texts().has("First ability: " + UiText.KEYS_WAITS)
	await _tap_key(KEY_P)
	var refused: bool = keys.waits_for == &"kit_q" and keys.row_texts().has("First ability: " + UiText.KEYS_NOT_THAT)
	await _tap_key(KEY_C)
	_check("Keys: he presses the new one, and the pause can't be taken", waits and refused and KeySettings.of(&"kit_q") == KEY_C and keys.waits_for == &"", str(keys.row_texts()))
	_check("Keys: every text names the new one", KitText.with_buttons("{q}") == "C" and KitText.button(&"q", true) == "C", KitText.with_buttons("{q}"))
	keys.change(&"kit_q", 1)
	await _tap_key(KEY_E)
	_check("Keys: one that is taken changes places", KeySettings.of(&"kit_q") == KEY_E and KeySettings.of(&"kit_e") == KEY_C, "")
	keys.change(&"kit_left", 1)
	await _tap_key(KEY_ESCAPE)
	_check("Keys: Escape leaves it as it was", keys.is_open and keys.waits_for == &"" and KeySettings.of(&"kit_left") == -MOUSE_BUTTON_LEFT, "")
	keys.close()

	# In play the new key does it, the old one doesn't, and a controller's button still does.
	_quiet()
	hands.by_player = true
	KeySettings.give(&"kit_space", KEY_V)
	await _tap_key(KEY_SPACE)
	var old: bool = taln.airborne
	await _tap_key(KEY_V)
	await _ticks(2)
	var new: bool = taln.airborne
	_check("Keys: in play only the new one counts", not old and new, "")
	await _until_down()
	_check("Keys: a controller keeps its buttons", InputMap.action_get_events(&"kit_space").any(func(one: InputEvent) -> bool: return one is InputEventJoypadButton), "")
	KeySettings.give(&"kit_next", KEY_X)
	_check("Keys: the wheel can be given up too", KitText.button(&"switch") == "X and Wheel up change kits", KitText.button(&"switch"))
	KeySettings.all_as_made()
	var as_made: bool = true
	for action in KeySettings.ACTIONS:
		as_made = as_made and InputMap.action_get_events(action).any(func(one: InputEvent) -> bool: return KeySettings.code_of(one) == KeySettings.made(action))
	_check("Keys: all as they were", as_made and PlaySettings.keys.is_empty() and KitText.with_buttons("{space}") == "Space", "")
	hands.by_player = false
