extends "res://tools/checks/p2_41_base.gd"
## P2-53: a controller on the four-kit run (spec v1.68): its buttons, the
## D-pad, the right stick in every view, the cursor over the map, the gyro and
## when it counts, recenter, the Controller page and what buttons are called.
## No controller is plugged in here: events are sent as one would send them,
## and the gyro is told. MANUAL: a real one, its gyro and its shaking.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_53_checks.gd

const STORE := "user://checks_controller.json"

var pad: KitPad


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	PadSettings.redirect(STORE)
	_check_names()
	await _begin(&"plague")
	await _check_buttons()
	await _check_ways()
	await _check_stick()
	await _check_ring()
	await _check_cursor()
	await _check_gyro()
	await _check_recenter()
	await _check_hud()
	await _check_light()
	_check_settings()
	await _check_menus()
	KitPad.on = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


func _begin(first: StringName) -> void:
	await _fresh(first, true)
	pad = hands.pad
	camera.aim_override = null
	hands.by_player = true
	pad.use(true, 0)
	camera.yaw = 0.0
	camera.pitch = 0.0
	await _ticks(2)


func _button(which: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = which
	event.pressed = down
	Input.parse_input_event(event)


func _axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)


func _tap_pad(which: JoyButton, ticks: int = 3) -> void:
	_button(which, true)
	await _ticks(ticks)
	_button(which, false)
	await _ticks(3)


# --- names -----------------------------------------------------------------------

func _check_names() -> void:
	var makers: Array[StringName] = []
	for called: String in ["Xbox Series X Controller", "DualSense Wireless Controller", "PS4 Controller", "Nintendo Switch Pro Controller", "8BitDo Ultimate", "Xbox Wireless Controller"]:
		makers.append(KitPad.maker_of(called))
	var right: Array[StringName] = [&"xbox", &"playstation", &"playstation", &"nintendo", &"xbox", &"xbox"]
	_check("Names: a controller's own name says how its buttons are called", makers == right, str(makers))
	var missing: Array[String] = []
	for maker: StringName in KitText.PAD_BUTTONS:
		for id: StringName in KitText.BUTTONS:
			if not KitText.PAD_BUTTONS[maker].has(id) and id not in [&"switch", &"auto"]:
				missing.append("%s %s" % [maker, id])
	_check("Names: each kind has a name for every button", missing.is_empty(), ", ".join(missing))
	KitPad.on = false
	var keys: String = KitText.with_buttons(KitText.HINT_UNDER)
	KitPad.on = true
	var pads: String = KitText.with_buttons(KitText.HINT_UNDER)
	var left: Array[String] = []
	for text: String in [KitText.HINT_UNDER, KitText.HINT_CLEAR, KitText.HINT_SPACE, KitText.HINT_OVER, KitText.HINT_SWITCH, KitText.HINT_AUTO, KitText.ASK_NOW, KitText.FOES[&"kit_porter"][1]]:
		for on: bool in [false, true]:
			KitPad.on = on
			if KitText.with_buttons(text).contains("{"):
				left.append(text)
	_check("Names: a hint names the key, or the controller's button", keys.begins_with("Hold Shift") and pads.begins_with("Hold LB") and left.is_empty(), "%s | %s %s" % [keys, pads, left])


# --- buttons ---------------------------------------------------------------------

func _check_buttons() -> void:
	var wrong: Array[String] = []
	for one: Array in [[JOY_BUTTON_Y, &"q"], [JOY_BUTTON_X, &"e"], [JOY_BUTTON_RIGHT_SHOULDER, &"r"], [JOY_BUTTON_RIGHT_STICK, &"f"]]:
		_button(one[0], true)
		await _ticks(2)
		var down: bool = hands.held(one[1])
		_button(one[0], false)
		await _ticks(2)
		if not down or hands.held(one[1]):
			wrong.append(one[1])
	_check("Buttons: Y, X, RB and the right stick are Q, E, R and F", wrong.is_empty(), ", ".join(wrong))

	_axis(JOY_AXIS_TRIGGER_LEFT, 0.6)
	await _ticks(2)
	var sighted: bool = camera.sighted
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.9)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.7)
	await _ticks(2)
	var shoots: bool = hands.held(KitHands.LEFT)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _ticks(3)
	_check("Buttons: the left trigger is his sight, the right one shoots, both let go", sighted and shoots and not camera.sighted and not hands.held(KitHands.LEFT), "")

	# A trigger that's still down is an old press for the kit he takes meanwhile.
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.6)
	await _ticks(2)
	hands.take(run.earth())
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.7)
	await _ticks(2)
	var again: bool = hands.held(KitHands.RIGHT)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _ticks(2)
	_check("Buttons: a trigger still held doesn't press for the next kit", not again, "")
	hands.take(run.plague())

	_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await _ticks(3)
	var under: bool = taln.state == KitTaln.State.UNDER
	_button(JOY_BUTTON_LEFT_SHOULDER, false)
	await _seconds(1.0)
	_check("Buttons: LB held is under the map, let go is up", under and taln.state != KitTaln.State.UNDER, "")
	await _tap_pad(JOY_BUTTON_BACK)
	var over: bool = camera.view == KitCamera.View.OVER
	await _tap_pad(JOY_BUTTON_BACK)
	_check("Buttons: View is the map from above, and again is back", over and camera.view == KitCamera.View.BEHIND, "")
	await _tap_pad(JOY_BUTTON_TOUCHPAD)
	over = camera.view == KitCamera.View.OVER
	await _tap_pad(JOY_BUTTON_TOUCHPAD)
	_check("Buttons: so is a press on a DualSense's touchpad", over and camera.view == KitCamera.View.BEHIND, "")
	await _seconds(0.5)
	await _tap_pad(JOY_BUTTON_B)
	_check("Buttons: B is the leap", taln.airborne, "")
	await _seconds(1.5)


func _check_ways() -> void:
	var taken: Array[StringName] = []
	for way: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]:
		await _tap_pad(way)
		taken.append(run.hand.id)
	var ids: Array[StringName] = []
	for kit in run.kits:
		ids.append(kit.id)
	_check("D-pad: up, right, down and left are his four kits", taken == ids, str(taken))
	var before: bool = run.kits[0].auto_on
	var hand: Kit = run.hand
	await _tap_pad(JOY_BUTTON_DPAD_UP, 40)
	_check("D-pad: held, that kit's auto turns and he keeps the one in his hand", run.kits[0].auto_on != before and run.hand == hand, "")
	await _tap_pad(JOY_BUTTON_DPAD_UP, 40)
	_check("D-pad: held again, it's back", run.kits[0].auto_on == before, "")
	run.kits[0].owned = false
	await _tap_pad(JOY_BUTTON_DPAD_UP)
	_check("D-pad: a kit he doesn't have isn't taken", run.hand == hand, "")
	run.kits[0].owned = true
	hands.take(run.plague())
	hands.press(KitHands.RIGHT)
	hands.by_player = false
	await _ticks(2)
	var zoom: float = camera.zoom
	pad.press_way(0)
	pad.release_way(0)
	var closer: float = camera.zoom
	pad.press_way(2)
	pad.release_way(2)
	_check("D-pad: in the sight, up and down zoom", closer > zoom and is_equal_approx(camera.zoom, zoom) and run.hand == run.plague(), "%.2f, %.2f" % [zoom, closer])
	hands.release(KitHands.RIGHT)
	hands.by_player = true
	await _seconds(0.4)


# --- the right stick -------------------------------------------------------------

## How far the view goes with the stick there for so long (degrees).
func _stick(at: Vector2, seconds: float) -> Vector2:
	camera.yaw = 0.0
	camera.pitch = 0.0
	await _ticks(3)
	pad.stick_told = at
	await _seconds(seconds)
	pad.stick_told = Vector2.ZERO
	var went := Vector2(rad_to_deg(-camera.yaw), rad_to_deg(camera.pitch))
	pad.stick_told = null
	return went


func _check_stick() -> void:
	pad.gyro_told = Vector3.ZERO
	var full: Vector2 = await _stick(Vector2(1, 0), 0.25)
	var half: Vector2 = await _stick(Vector2(0.5, 0), 0.25)
	_check("Stick: right turns him right, and half of it a lot less than half", full.x > 20.0 and half.x > 2.0 and half.x < full.x * 0.45, "%.0f and %.0f degrees" % [full.x, half.x])
	var long: Vector2 = await _stick(Vector2(1, 0), 0.6)
	_check("Stick: kept right over it goes faster", long.x > full.x / 0.25 * 0.6 * 1.1, "%.0f degrees" % long.x)
	var up: Vector2 = await _stick(Vector2(0, -1), 0.2)
	PadSettings.turned_round = true
	var down: Vector2 = await _stick(Vector2(0, -1), 0.2)
	PadSettings.turned_round = false
	_check("Stick: up looks up, or down if he set it so", up.y > 5.0 and down.y < -5.0, "%.0f and %.0f" % [up.y, down.y])
	PadSettings.stick_speed = 2.0
	var quick: Vector2 = await _stick(Vector2(1, 0), 0.25)
	PadSettings.stick_speed = 1.0
	_check("Stick: twice the speed is twice as far", absf(quick.x / full.x - 2.0) < 0.1, "%.0f degrees" % quick.x)
	# Somebody big in the middle of the view.
	camera.yaw = 0.0
	camera.pitch = 0.0
	await _seconds(0.3)
	var at: Vector3 = camera.view_camera().global_position - camera.view_camera().global_basis.z * 14.0
	_put(run.brute, Vector3(at.x, 0.0, at.z))
	await _ticks(3)
	var near: bool = pad._looks_at_foe()
	var held_back: Vector2 = await _stick(Vector2(0.4, 0), 0.1)
	_quiet(taln.global_position)
	await _ticks(3)
	pad._on_foe = false
	pad._foe_left = 0.0
	var free: Vector2 = await _stick(Vector2(0.4, 0), 0.1)
	_check("Stick: slower while he looks at somebody", near and held_back.x < free.x * 0.75, "%.1f and %.1f degrees" % [held_back.x, free.x])


func _check_ring() -> void:
	hands.take(run.meteor())
	camera.yaw = 0.0
	hands.press(KitHands.RIGHT)
	hands.by_player = false
	await _seconds(0.8)
	hands.by_player = true
	var meteor: MeteorKit = run.meteor()
	var out: bool = camera.view == KitCamera.View.MAP and meteor.aiming
	Input.action_press(&"kit_right")
	pad.stick_told = Vector2(0, 0)
	# Hands that only tremble leave it to the wind-up.
	pad.gyro_told = Vector3(0.05, 0.05, 0)
	await _ticks(20)
	var trembled: float = meteor._dragged
	pad.gyro_told = Vector3.ZERO
	var was: Vector3 = meteor.aim
	pad.stick_told = Vector2(1, 0)
	await _ticks(20)
	pad.stick_told = Vector2.ZERO
	var by_stick: float = meteor.aim.x - was.x
	was = meteor.aim
	pad.gyro_told = Vector3(0, 0.8, 0)
	await _ticks(20)
	pad.gyro_told = Vector3.ZERO
	var by_gyro: float = meteor.aim.x - was.x
	_check("Ring: the stick moves the landing on the whole map", out and by_stick > 2.0 and is_zero_approx(camera.yaw), "%.1f m" % by_stick)
	_check("Ring: turned left, the controller takes it left; a tremble doesn't", by_gyro < -1.0 and is_zero_approx(trembled), "%.1f m, %.2f" % [by_gyro, trembled])
	pad.recenter()
	await _ticks(2)
	_check("Ring: recenter has it straight ahead again, going out with the wind-up", absf(meteor.aim.x) < 0.5 and meteor.aim.z < -3.0, "%.1v" % meteor.aim)
	Input.action_release(&"kit_right")
	await _seconds(2.5)
	pad.stick_told = null


func _check_cursor() -> void:
	hands.take(run.plague())
	hands.press(&"over")
	hands.release(&"over")
	await _seconds(0.6)
	var middle: Vector2 = camera.cursor_at()
	var first: Vector3 = camera.cursor_point()
	pad.stick_told = Vector2(1, 0)
	await _ticks(20)
	pad.stick_told = Vector2.ZERO
	var then: Vector3 = camera.cursor_point()
	_check("Over: the controller has a cursor, first in the middle", middle.is_equal_approx(root.get_visible_rect().size * 0.5) and then.x > first.x + 2.0, "%.1f m to the right" % (then.x - first.x))
	var at: Vector3 = camera.over_at
	pad.stick_told = Vector2(-1, 0)
	await _ticks(160)
	pad.stick_told = Vector2.ZERO
	_check("Over: at the edge the map moves", camera.over_at.x < at.x - 1.0 and camera.cursor_at().x < 5.0, "%.1f m" % (camera.over_at.x - at.x))
	pad.recenter()
	_check("Over: recenter is the middle, and him", camera.pad_cursor == Vector2.ZERO and camera.over_at.distance_to(taln.global_position) < 1.0, "")
	pad.gyro_told = Vector3(0.5, 0, 0)
	await _ticks(20)
	pad.gyro_told = Vector3.ZERO
	_check("Over: tipped up, the controller takes the cursor up", camera.pad_cursor.y < -0.02, "%.2v" % camera.pad_cursor)
	hands.press(&"over")
	hands.release(&"over")
	await _seconds(0.6)
	pad.stick_told = null


# --- the gyro --------------------------------------------------------------------

func _turned(by: Vector3, ticks: int = 15) -> Vector2:
	camera.yaw = 0.0
	camera.pitch = 0.0
	pad.gyro_told = by
	await _ticks(ticks)
	pad.gyro_told = Vector3.ZERO
	return Vector2(rad_to_deg(camera.yaw), rad_to_deg(camera.pitch))


func _check_gyro() -> void:
	PadSettings.gyro = PadSettings.Gyro.AIMING
	PadSettings.gyro_speed = 2.0
	var idle: Vector2 = await _turned(Vector3(0.5, 0.5, 0))
	Input.action_press(&"kit_right")
	hands.press(KitHands.RIGHT)
	await _seconds(0.5)
	var aims: Vector2 = await _turned(Vector3(0.5, 0.5, 0))
	PadSettings.gyro = PadSettings.Gyro.OFF
	var off: Vector2 = await _turned(Vector3(0.5, 0.5, 0))
	_check("Gyro: it counts down the sight and not while he runs", idle.is_zero_approx() and aims.x > 2.0 and aims.y > 2.0, "%.1v degrees" % aims)
	_check("Gyro: off is off", off.is_zero_approx(), "")
	Input.action_release(&"kit_right")
	hands.release(KitHands.RIGHT)
	await _seconds(0.5)
	PadSettings.gyro = PadSettings.Gyro.ALWAYS
	var always: Vector2 = await _turned(Vector3(0, 0.5, 0))
	PadSettings.gyro_speed = 4.0
	var quick: Vector2 = await _turned(Vector3(0, 0.5, 0))
	_check("Gyro: always counts always, and twice the speed is twice as far", always.x > 5.0 and absf(quick.x / always.x - 2.0) < 0.1, "%.0f and %.0f degrees" % [always.x, quick.x])
	PadSettings.gyro_speed = 2.0
	PadSettings.gyro = PadSettings.Gyro.AIMING
	# Tipped 45 degrees toward him, a turn to the left is half yaw and half roll.
	var tipped := Vector3(0, cos(PI / 4.0), sin(PI / 4.0))
	var level: Vector2 = KitPad.turned_by(tipped * 0.6, tipped)
	var under: Vector2 = KitPad.turned_by(tipped * 0.6, -tipped)
	_check("Gyro: tipped toward him, left is still all of left", is_equal_approx(level.x, 0.6) and is_equal_approx(under.x, 0.6) and is_zero_approx(level.y), "%.2v" % level)
	var small: Vector2 = KitPad.turned_by(Vector3(0, 0.01, 0), Vector3.UP)
	_check("Gyro: his hands' own tremble all but goes", small.x < 0.004, "%.4f of 0.01" % small.x)
	hands.take(run.earth())
	run.earth().stone = 10.0
	Input.action_press(&"kit_right")
	hands.press(KitHands.RIGHT)
	var draws: Vector2 = await _turned(Vector3(0, 0.5, 0))
	Input.action_release(&"kit_right")
	hands.release(KitHands.RIGHT)
	_check("Gyro: it draws a wall longer", draws.x > 2.0, "%.1f degrees" % draws.x)


func _check_recenter() -> void:
	camera.yaw = 1.0
	camera.pitch = -0.9
	await _tap_pad(JOY_BUTTON_LEFT_STICK)
	await _seconds(0.7)
	_check("Recenter: level again, and he looks the same way", absf(camera.pitch - deg_to_rad(camera.kit_tuning.start_pitch_deg)) < 0.01 and is_equal_approx(camera.yaw, 1.0), "%.2f" % camera.pitch)


# --- what he is shown ------------------------------------------------------------

func _check_hud() -> void:
	var hud: KitHud = run.get_node(^"KitHud")
	await _ticks(2)
	var of_pad: String = (hud._slots[&"left"].key as Label).text
	var kit: String = (hud._kits[1].name as Label).text
	pad.use(false)
	await _ticks(2)
	_check("HUD: the buttons are the ones he uses", of_pad == "RT" and kit.begins_with("Right") and (hud._slots[&"left"].key as Label).text == "LEFT"
			and (hud._kits[1].name as Label).text.begins_with("2"), "%s, %s" % [of_pad, kit])
	var nudge := InputEventMouseMotion.new()
	pad.use(true)
	nudge.relative = Vector2(3, 0)
	Input.parse_input_event(nudge)
	await _ticks(2)
	var knocked: bool = KitPad.on
	for i in 12:
		Input.parse_input_event(nudge.duplicate())
	await process_frame
	await process_frame
	_check("HUD: a knock on the mouse isn't a hand on it", knocked and not KitPad.on, "")
	pad.use(true)


## No controller here has a light: what it would be told.
func _check_light() -> void:
	var hues: Array[float] = []
	for kit in run.kits:
		hands.take(kit)
		var lit: Color = pad.light_now()
		hues.append(lit.h)
		_check("Light: %s's own color, and bright" % kit.id, absf(lit.h - KitLook.kit_color(kit.id).h) < 0.05 and is_equal_approx(lit.v, KitPad.TUNING.light), lit.to_html(false))
	hues.append(KitLook.foe_crack().h)
	var apart: float = 1.0
	for i in hues.size():
		for j in i:
			apart = minf(apart, absf(wrapf(hues[i] - hues[j], -0.5, 0.5)))
	_check("Light: the four are told apart, and from theirs", apart > 0.07, "%.2f" % apart)

	hands.go_under()
	await _ticks(2)
	var under: float = pad.light_now().v
	hands.come_up()
	await _ticks(30)
	var least: float = 1.0
	var most: float = 0.0
	taln.health.current = taln.health.tuning.max_health * 0.2
	for i in 60:
		await _ticks(1)
		taln.health.current = taln.health.tuning.max_health * 0.2
		least = minf(least, pad.light_now().v)
		most = maxf(most, pad.light_now().v)
	taln.health.refill()
	_check("Light: low under the map, down and up when he is badly hurt", is_equal_approx(under, KitPad.TUNING.light_low) and least < 0.35 and most > 0.8, "%.2f, %.2f to %.2f" % [under, least, most])

	run.watch.warns = true
	var theirs: int = 0
	for i in 60:
		pad._beat = i / 60.0
		if absf(pad.light_now().h - KitLook.foe_crack().h) < 0.01:
			theirs += 1
	run.watch.warns = false
	_check("Light: theirs half of the time while somebody is about to get into the Well", theirs > 20 and theirs < 40, "%d of 60" % theirs)


func _check_settings() -> void:
	PadSettings.gyro = PadSettings.Gyro.ALWAYS
	PadSettings.gyro_speed = 3.0
	PadSettings.turned_round = true
	PadSettings.light = false
	PadSettings.save()
	PadSettings.redirect(STORE)
	_check("Settings: they are kept", PadSettings.gyro == PadSettings.Gyro.ALWAYS and PadSettings.gyro_speed == 3.0 and PadSettings.turned_round and not PadSettings.light, "")
	FileAccess.open(STORE, FileAccess.WRITE).store_string("{ \"gyro\": 99, \"gyro_speed\": -4 ")
	PadSettings.redirect(STORE)
	var broken: bool = PadSettings.gyro == PadSettings.Gyro.AIMING
	FileAccess.open(STORE, FileAccess.WRITE).store_string("{ \"gyro\": 99, \"gyro_speed\": -4 }")
	PadSettings.redirect(STORE)
	_check("Settings: a broken file is only the ones it begins with", broken and PadSettings.gyro == PadSettings.Gyro.ALWAYS and PadSettings.gyro_speed == 1.0, "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))
	PadSettings.redirect(STORE)


func _check_menus() -> void:
	var menu: PauseMenu = run.pause_menu
	await _tap_pad(JOY_BUTTON_START)
	var stands: bool = menu.is_open and paused
	menu.press(&"controller")
	var page: PadMenu = menu.controller
	var first: String = page.row_texts()[0]
	_check("Pause: no row for a light nobody has", not page._rows[&"light"].visible, "")
	page.change(&"gyro_speed", 1)
	page.change(&"stick_speed", -1)
	_check("Pause: Start stops the game, and the Controller page turns what he sets", stands and page.is_open and first == "Gyro: your controller has none"
			and PadSettings.gyro_speed == 3.0 and is_equal_approx(PadSettings.stick_speed, 0.8), first)
	await _button_in_menu(JOY_BUTTON_B)
	var back: bool = not page.is_open and menu.is_open
	await _button_in_menu(JOY_BUTTON_B)
	_check("Pause: B goes back a page, and then on with the game", back and not menu.is_open and not paused and not taln.airborne, "")

	var menu_of_kits: KitMenu = run.get_node(^"KitMenu")
	menu_of_kits.ask_map()
	menu_of_kits._held = 0.0
	await _button_in_menu(JOY_BUTTON_B)
	_check("Menus: B goes back from the maps", menu_of_kits.asks != &"map", String(menu_of_kits.asks))
	paused = false


func _button_in_menu(which: JoyButton) -> void:
	_button(which, true)
	await process_frame
	await process_frame
	_button(which, false)
	await process_frame
	await process_frame
