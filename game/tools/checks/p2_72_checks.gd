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
	await _check_away()
	await _check_view()
	await _check_stays()
	_check_size()
	await _check_picture()
	await _check_slow()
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
	var at: int = texts.find(UiText.SETTINGS_TITLE)
	menu._held = 0.0
	menu.press(at)
	var settings: SettingsMenu = run.pause_menu.settings
	var opened: bool = settings.is_open
	# The numbers are the menu's under it: they do nothing there now.
	await _tap_key(KEY_3)
	var still: bool = settings.is_open and menu.asks == &"start"
	await _tap_key(KEY_ESCAPE)
	_check("Start: Settings opens from there, and Escape goes back to it", at == 10 and opened and still and not settings.is_open and menu.asks == &"start",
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
			and rows.has("Mouse forward: you look up") and rows.has(UiText.PICTURE_TITLE), str(rows))
	page.change(&"picture", 1)
	rows = page.picture.row_texts()
	_check("Page: the picture has one of its own", page.picture.is_open and page.is_behind() and rows.size() == PictureMenu.LIST.size() + 1
			and rows.has("How much you see: 94°") and rows.has("Pixels: by itself"), str(rows))
	page.picture.close()
	page.change(&"keys", 1)
	var on_keys: bool = keys.is_open
	await _tap_key(KEY_ESCAPE)
	var back: bool = not keys.is_open and page.is_open and page._rows[&"keys"].has_focus()
	await _tap_key(KEY_ESCAPE)
	var back_again: bool = not page.is_open and pause.is_open and pause._rows[&"settings"].has_focus()
	await _tap_key(KEY_ESCAPE)
	_check("Page: Escape goes back one page at a time, to the row it came from", on_keys and back and back_again and not pause.is_open and not paused, "%s" % [[on_keys, back, back_again, pause.is_open, paused]])
	var without: Array = (SettingsMenu.LIST + PictureMenu.LIST).map(func(one: Array) -> StringName: return one[2])
	_check("Page: each row has an icon", without.all(func(icon: StringName) -> bool: return KitIcons.has(icon)), "")


## P2-127: he goes to another window in the middle of a run.
func _check_away() -> void:
	var pause: PauseMenu = run.pause_menu
	# A bot looks at nothing.
	pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	await process_frame
	var bot: bool = pause.is_open
	run.hands.by_player = true
	pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	await process_frame
	var stops: bool = pause.is_open and paused
	# Out and in again while it stands still: it stays as it is.
	pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	pause.close()
	await process_frame
	await process_frame
	_check("Away: the run stops when he goes to another window, once", not bot and stops and not pause.is_open and not paused, "%s" % [[bot, stops, pause.is_open]])
	run.hands.by_player = false


func _send(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	event.strength = 1.0 if down else 0.0
	Input.parse_input_event(event)


## A finger down and up again, as a player's.
func _touch(action: StringName, ready: bool = true) -> void:
	if ready:
		taln.under_left = 0.0
	_send(action, true)
	await _ticks(3)
	_send(action, false)
	await _ticks(12)


## Pressed once and pressed again to stop (P2-138): the way under the map and the sight.
func _check_stays() -> void:
	paused = false
	hands.by_player = true
	taln.health.set_invulnerable(&"checks", true)
	await _until_down()
	await _ticks(30)
	await _touch(&"kit_under")
	_check("Held: up again as soon as he lets go", taln.state != KitTaln.State.UNDER, "")
	page.change(&"stays", 1)
	await _until_down()
	await _seconds(1.0)
	await _touch(&"kit_under")
	await _seconds(1.0)
	var under: bool = taln.state == KitTaln.State.UNDER and camera.view == KitCamera.View.UNDER
	await _touch(&"kit_under")
	_check("Pressed once: he stays under the map until he presses again", under and taln.state != KitTaln.State.UNDER and not hands.held(&"under"), "%s" % under)
	await _until_down()
	await _seconds(1.0)
	await _touch(&"kit_under")
	under = taln.state == KitTaln.State.UNDER
	await _touch(&"kit_space")
	await _until_down()
	await _seconds(1.0)
	_check("Pressed once: up by the other button, he doesn't go down again", under and taln.state == KitTaln.State.GROUND and not hands.held(&"under"), "%s" % under)
	await _touch(&"kit_under")
	under = taln.state == KitTaln.State.UNDER
	page.change(&"stays", 1)
	await _ticks(4)
	_check("Pressed once: set back while he is under, he comes up", under and taln.state != KitTaln.State.UNDER and not hands.held(&"under"), "%s" % under)
	page.change(&"stays", 1)
	await _until_down()
	await _seconds(1.0)
	await _touch(&"kit_under", false)
	var early: bool = taln.under_left > 0.0 and not hands.held(&"under")
	await _seconds(4.0)
	_check("Pressed once: too early is forgotten, he doesn't go down seconds later", early and taln.state == KitTaln.State.GROUND, "%s" % early)
	hands.take(run.plague())
	await _touch(&"kit_right")
	await _seconds(0.5)
	var sees: bool = camera.sighted
	await _touch(&"kit_right")
	var stops: bool = not camera.sighted and is_equal_approx(taln.pace, 1.0)
	await _touch(&"kit_right")
	var again: bool = camera.sighted
	await _touch(&"kit_under")
	var gone: bool = not camera.sighted and taln.state == KitTaln.State.UNDER
	await _touch(&"kit_under")
	await _until_down()
	await _seconds(1.0)
	_check("Pressed once: the sight stays too, and ends where he goes under", sees and stops and again and gone and not hands.holds_any(), "%s" % [[sees, stops, again, gone, hands.holds_any()]])
	_check("Pressed once: that is what he is told", KitText.with_buttons(KitText.HINT_UNDER).begins_with("Press ") and not KitText.with_buttons(KitText.WAYS[1][3]).contains("Hold"),
			KitText.with_buttons(KitText.HINT_UNDER))
	var font: Font = page._rows[&"stays"].get_theme_font(&"font")
	_check("Its two words fit into their row", UiText.STAYS.all(func(word: String) -> bool: return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x < 172.0), "")
	page.change(&"stays", 1)
	_check("Held: and that again", KitText.with_buttons(KitText.HINT_UNDER).begins_with("Hold "), "")
	hands.take(run.meteor())
	hands.by_player = false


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
	page.picture.change(&"view", 1)
	page.picture.change(&"view", 1)
	await _seconds(1.5)
	_check("View: he sees 10 degrees more", absf(camera.view_camera().fov - wide - 10.0) < 0.5, "%.1f, %.1f before" % [camera.view_camera().fov, wide])
	page.picture.change(&"view", -1)
	page.picture.change(&"view", -1)

	var still: Basis = camera.view_camera().global_basis
	page.picture.change(&"shake", -1)
	page.picture.change(&"shake", -1)
	await _seconds(1.0)
	still = camera.view_camera().global_basis
	run.shake(1.0)
	await _ticks(4)
	var never: float = still.z.angle_to(camera.view_camera().global_basis.z)
	page.picture.change(&"shake", 1)
	page.picture.change(&"shake", 1)
	run.shake(1.0)
	await _ticks(4)
	var shaken: float = still.z.angle_to(camera.view_camera().global_basis.z)
	page.picture.change(&"flashes", -1)
	var half: float = PlaySettings.flashes
	page.picture.change(&"flashes", -1)
	page.picture.change(&"flashes", -1)
	var none: float = PlaySettings.flashes
	page.picture.change(&"flashes", 1)
	page.picture.change(&"flashes", 1)
	_check("View: how white they get: no, a little, yes", half == PlaySettings.FLASHES[1] and none == 0.0 and PlaySettings.flashes == 1.0, "%.1f %.1f" % [half, none])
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
	var row: String = "" if page == null else page.picture._value(&"size")[0]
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
	page.picture.change(&"fine", 1)
	await _ticks(2)
	var fast: bool = not place.fine and not place._specks.visible
	page.picture.change(&"fine", 1)
	await _ticks(2)
	_check("Picture: without glow and dust at once, and with them again", before and fast and place.fine and place._specks.visible, "")


## P2-89: bigger pixels when he asks for them, and by themselves on a slow computer.
func _check_slow() -> void:
	var view: PixelView = run.find_children("*", "PixelView", true, false)[0]
	var place: KitPlace = run.get_node(^"KitPlace")
	var all: int = view.internal_size.y
	page.picture.change(&"pixels", 1)
	var small: int = view.internal_size.y
	page.picture.change(&"pixels", 1)
	var bigger: int = view.internal_size.y
	page.picture.change(&"pixels", 1)
	var big: int = view.internal_size.y
	page.picture.change(&"pixels", 1)
	_check("Pixels: as they were, twice and three times as big in a window of 1080", [all, small, bigger, big] == [1080, 1080, 540, 360] and PlaySettings.pixels == 3,
			"%s" % [[all, small, bigger, big]])
	KitSpeed.forget()
	_play(0.05, 60.0)
	_check("Slow: what he has set himself stays", PlaySettings.slower == 0 and view.internal_size.y == 360, "")
	for i in 3:
		page.picture.change(&"pixels", -1)

	var speed: KitSpeed = run.speed
	var told: Array[int] = [0]
	speed.helped.connect(func() -> void: told[0] += 1)
	_play(0.0167, 60.0)
	_check("Slow: at 60 a second it does nothing", PlaySettings.slower == 0 and view.internal_size.y == 1080, "")
	# Pictures that hang, and one slow look between two that aren't.
	for i in 20:
		speed.see(1.5)
	_play(0.04, 3.1)
	_play(0.0167, 3.1)
	_play(0.04, 3.1)
	_play(0.0167, 3.1)
	_check("Slow: a hitch and a slow moment aren't enough", PlaySettings.slower == 0, "%d" % PlaySettings.slower)
	_play(0.04, 6.3)
	var one: bool = PlaySettings.slower == 1 and view.internal_size.y == 540 and told[0] == 0
	_play(0.03, 3.1)
	_check("Slow: after two slow looks the pixels are bigger, and he hears of it once it helped", one and told[0] == 1
			and page.picture._value(&"pixels")[0] == "by itself, bigger now", "%s, %d, %s" % [one, told[0], page.picture._value(&"pixels")[0]])
	_play(0.03, 3.1)
	var two: bool = PlaySettings.slower == 2 and view.internal_size.y == 360
	_play(0.026, 6.3)
	await _ticks(2)
	_check("Slow: then they are bigger again, and then the glow is off", two and PlaySettings.slower == 3 and not place.fine and not place._specks.visible, "%s, %d" % [two, PlaySettings.slower])
	_play(0.0167, 3.1)
	page.picture.change(&"fine", 1)
	await _ticks(2)
	_check("Slow: he can have the glow back", PlaySettings.fine and place.fine and PlaySettings.slower == 2, "")

	KitSpeed.forget()
	run._draw_as_set()
	_play(0.04, 6.3)
	var tried: bool = PlaySettings.slower == 1 and view.internal_size.y == 540
	told[0] = 0
	_play(0.04, 3.1)
	_check("Slow: where that doesn't help it goes back, says nothing and leaves it alone", tried and PlaySettings.slower == 0 and view.internal_size.y == 1080 and told[0] == 0, "%s, %d" % [tried, PlaySettings.slower])
	_play(0.04, 30.0)
	_check("Slow: for good", PlaySettings.slower == 0, "")
	KitSpeed.forget()


## So many seconds of pictures that each take this long.
func _play(each: float, seconds: float) -> void:
	run.speed._took.clear()
	run.speed._looked = 0.0
	for i in ceili(seconds / each):
		run.speed.see(each)


func _check_sound() -> void:
	var bus: int = AudioServer.get_bus_index(PlaySettings.BUS)
	for i in 20:
		page.sound.change(&"sound", -1)
	var silent: float = AudioServer.get_bus_volume_db(bus)
	var least: int = PlaySettings.sound
	page.sound.change(&"sound", 1)
	var quiet: float = AudioServer.get_bus_volume_db(bus)
	for i in 20:
		page.sound.change(&"sound", 1)
	_check("Sound: from nothing to what it was made for, and not round again", least == 0 and silent < -60.0 and quiet < -20.0 and quiet > -50.0
			and PlaySettings.sound == PlaySettings.LOUDEST and is_zero_approx(AudioServer.get_bus_volume_db(bus)), "%.0f dB, one step %.0f dB" % [silent, quiet])


func _check_kept() -> void:
	PlaySettings.mouse_speed = 1.5
	PlaySettings.size = 2
	PlaySettings.shake = 0.5
	PlaySettings.flashes = 0.4
	PlaySettings.keys = {&"kit_q": KEY_C}
	PlaySettings.save()
	PlaySettings.redirect(SETTINGS)
	_check("Kept: what he set is there the next time", PlaySettings.mouse_speed == 1.5 and PlaySettings.size == 2 and PlaySettings.shake == 0.5 and PlaySettings.flashes == 0.4
			and PlaySettings.keys == ({&"kit_q": KEY_C} as Dictionary[StringName, int]), str(PlaySettings.keys))
	FileAccess.open(SETTINGS, FileAccess.WRITE).store_string('{ "sound": 99, "pixels": 12, "view": -700, "full": 4, "keys": { "kit_q": %d, "kit_w": 65, "kit_e": 0 } }' % KEY_ESCAPE)
	PlaySettings.redirect(SETTINGS)
	_check("Kept: a file with nonsense in it does no harm", PlaySettings.sound == PlaySettings.LOUDEST and PlaySettings.view == PlaySettings.VIEWS[0]
			and PlaySettings.full == 1 and PlaySettings.pixels == PlaySettings.PIXELS.size() and PlaySettings.keys.is_empty(), "")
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
