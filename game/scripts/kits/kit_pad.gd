class_name KitPad
extends Node
## A controller on the four-kit run (P2-53, spec v1.68). Its buttons are input
## actions that KitHands hears like any key. This does the rest: it knows
## whether the controller or the mouse was used last, turns the view and moves
## the ring and the cursor with the right stick and the gyro, takes a kit with
## the D-pad (held: the kit's auto), shakes, and shines in the color of the kit
## in his hand. KitHands makes it.
##
## The gyro counts while he aims (down the sight, placing a landing, drawing a
## wall or a line, over the map) or always, as PadSettings says. Everything it
## does the stick does too: many controllers have none.

const TUNING: KitPadTuning = preload("res://data/tuning/kits/kit_pad_tuning.tres")
const TAKES: Array[StringName] = [&"kit_take_1", &"kit_take_2", &"kit_take_3", &"kit_take_4"]
## What a controller calls itself, by whose names its buttons have.
const MAKERS: Dictionary[StringName, Array] = {
	&"nintendo": ["nintendo", "switch", "joy-con", "pro controller"],
	&"playstation": ["playstation", "dualsense", "dualshock", "sony", "ps3", "ps4", "ps5", "wireless controller"],
}

## The controller was used last, not the mouse or a key.
static var on: bool = false
static var device: int = 0

var hands: KitHands
## Checks say these instead of a controller: Vector2, and radians a second.
var stick_told: Variant = null
var gyro_told: Variant = null

var _taken: int = -1
var _taken_for: float = 0.0
var _rushed: float = 0.0
var _foe_left: float = 0.0
var _on_foe: bool = false
var _mouse_gone: float = 0.0
var _gone: Vector2 = Vector2.ZERO
var _has_gone: bool = false
var _was_view: KitCamera.View = KitCamera.View.BEHIND
## What its light has been told to be, and the time it goes up and down by.
var _lit: Color = Color(-1.0, 0.0, 0.0)
var _beat: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PadSettings.read()
	Input.joy_connection_changed.connect(_on_connection)


func _exit_tree() -> void:
	if Input.is_joy_motion_sensors_enabled(device):
		Input.set_joy_motion_sensors_enabled(device, false)


static func is_there() -> bool:
	return not Input.get_connected_joypads().is_empty()


static func has_gyro() -> bool:
	return is_there() and Input.has_joy_motion_sensors(device)


## A DualSense and a DualShock 4 have one.
static func has_light() -> bool:
	return is_there() and Input.has_joy_light(device)


## &"xbox", &"playstation" or &"nintendo": how its buttons are called.
static func maker() -> StringName:
	return maker_of(Input.get_joy_name(device))


static func maker_of(called: String) -> StringName:
	var low: String = called.to_lower()
	for one: StringName in MAKERS:
		for word: String in MAKERS[one]:
			if low.contains(word) and not low.contains("xbox"):
				return one
	return &"xbox"


## The controller's B: back, in every menu (Godot's own ui_cancel has only Esc).
static func is_back(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B


# --- which of them he uses -------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.is_pressed():
		use(true, event.device)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) >= TUNING.in_use:
		use(true, event.device)
	elif event is InputEventMouseMotion:
		# A knock on the table isn't a hand on the mouse.
		_mouse_gone += (event as InputEventMouseMotion).relative.length()
		if _mouse_gone > TUNING.mouse_in_use:
			use(false)
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		use(false)


func use(pad: bool, its: int = 0) -> void:
	_mouse_gone = 0.0
	if pad and device != its:
		device = its
		_lit.r = -1.0
	if on == pad:
		return
	on = pad
	_set_mouse()


## Over the map the controller has a cursor of its own.
func _set_mouse() -> void:
	var camera: KitCamera = hands.run.camera()
	camera.by_pad = on
	camera.pad_cursor = Vector2.ZERO
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE and not get_tree().paused:
		Input.mouse_mode = camera.play_mouse_mode()


## Gone in the middle of a fight: the game waits.
func _on_connection(which: int, there: bool) -> void:
	# Plugged in again, its light is its own.
	_lit.r = -1.0
	if there or which != device or not on:
		return
	on = false
	_set_mouse()
	var menu: PauseMenu = hands.run.pause_menu
	if menu and menu.can_open() and hands.can_act():
		menu.open()


# --- the D-pad and the stick's button --------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not hands.by_player or not hands.can_act():
		return
	if event.is_action_pressed("kit_recenter"):
		recenter()
		return
	for i in TAKES.size():
		if event.is_action_pressed(TAKES[i]):
			press_way(i)
		elif event.is_action_released(TAKES[i]):
			release_way(i)


## Up, right, down, left: his kits, 0 to 3. In the sight, up and down zoom.
func press_way(way: int) -> void:
	var camera: KitCamera = hands.run.camera()
	if camera.sighted:
		if way == 0 or way == 2:
			camera.zoom_by(1.0 if way == 0 else -1.0)
		return
	_taken = way
	_taken_for = 0.0


func release_way(way: int) -> void:
	if _taken != way:
		return
	_taken = -1
	hands.take(hands.run.kits[way])


## The view level again and straight ahead; the ring and the cursor back where
## they begin. Wherever he holds the controller now is the middle.
func recenter() -> void:
	var camera: KitCamera = hands.run.camera()
	_forget_gyro()
	camera.pad_cursor = Vector2.ZERO
	match camera.view:
		KitCamera.View.MAP:
			hands.run.meteor().recenter()
		KitCamera.View.OVER:
			camera.over_at = hands.run.taln().global_position
		_:
			camera.level()


# --- every frame -----------------------------------------------------------------

func _process(delta: float) -> void:
	var dt: float = KitClock.real_delta(delta)
	_mouse_gone = maxf(0.0, _mouse_gone - TUNING.mouse_in_use * 2.0 * dt)
	_set_sensors()
	_shine(dt)
	if not hands.by_player or not hands.can_act():
		_taken = -1
		return
	if _taken >= 0:
		_taken_for += dt
		if _taken_for >= TUNING.hold_seconds:
			hands.toggle_auto(_taken)
			_taken = -1
	var camera: KitCamera = hands.run.camera()
	# A new run has a new camera.
	if camera.by_pad != on:
		_set_mouse()
	if camera.view != _was_view:
		_was_view = camera.view
		_forget_gyro()
	var stick: Vector2 = stick_told if stick_told != null else \
			Input.get_vector("cam_orbit_left", "cam_orbit_right", "cam_orbit_up", "cam_orbit_down")
	if not stick.is_zero_approx():
		_push(camera, stick, dt)
	else:
		_rushed = 0.0
		_foe_left = 0.0
	var turned: Vector2 = _gyro()
	if not turned.is_zero_approx() and gyro_counts():
		_turn(camera, turned * dt * PadSettings.gyro_speed)


## The right stick: x right, y down.
func _push(camera: KitCamera, stick: Vector2, dt: float) -> void:
	var far: float = minf(stick.length(), 1.0)
	var bent: Vector2 = stick.normalized() * pow(far, TUNING.bend) * PadSettings.stick_speed
	match camera.view:
		KitCamera.View.OVER:
			camera.move_cursor(bent * TUNING.cursor_speed * dt)
			return
		KitCamera.View.MAP:
			camera.look_by(bent * TUNING.ring_speed * _tall() * dt)
			return
	_rushed = _rushed + dt if far > 0.95 else 0.0
	if _rushed > TUNING.rush_after and not camera.sighted:
		bent.x *= TUNING.rush
	_foe_left -= dt
	if _foe_left <= 0.0:
		_foe_left = 0.05
		_on_foe = _looks_at_foe()
	if _on_foe:
		bent *= 1.0 - TUNING.slower_on_foe
	var step: float = deg_to_rad(camera.kit_tuning.stick_deg) * dt
	camera.turn(-bent.x * step, -bent.y * step * TUNING.up_share * (-1.0 if PadSettings.turned_round else 1.0))


func _looks_at_foe() -> bool:
	if hands.run.camera().view != KitCamera.View.BEHIND:
		return false
	var there: Dictionary = hands.run.aim(TUNING.foe_reach, TUNING.foe_pad)
	return there.slot >= 0 or there.stone != null


## The hands turned this far (radians: x left, y up), on whatever he aims with.
func _turn(camera: KitCamera, by: Vector2) -> void:
	match camera.view:
		KitCamera.View.OVER:
			camera.move_cursor(Vector2(-by.x, -by.y) * TUNING.gyro_ring)
		KitCamera.View.MAP:
			# Nobody holds still while he winds up: the ring goes on by itself
			# until he means it.
			_gone += by / PadSettings.gyro_speed
			if not _has_gone and _gone.length() < deg_to_rad(TUNING.gyro_ring_after):
				return
			_has_gone = true
			camera.look_by(Vector2(-by.x, -by.y) * TUNING.gyro_ring * _tall())
		_:
			camera.turn(by.x, by.y)


func gyro_counts() -> bool:
	match PadSettings.gyro:
		PadSettings.Gyro.OFF:
			return false
		PadSettings.Gyro.ALWAYS:
			return true
	return is_aiming()


## Something of his is being placed or aimed right now.
func is_aiming() -> bool:
	var run: KitRun = hands.run
	var view: KitCamera.View = run.camera().view
	return run.camera().sighted or view == KitCamera.View.OVER or view == KitCamera.View.MAP \
			or run.meteor().caught or hands.held(KitHands.RIGHT) or hands.held(&"r")


## Radians a second: x to the left, y up.
func _gyro() -> Vector2:
	var raw := Vector3.ZERO
	var up := Vector3.UP
	if gyro_told != null:
		raw = gyro_told
	elif on and Input.is_joy_motion_sensors_enabled(device):
		raw = Input.get_joy_gyroscope(device)
		up = Input.get_joy_gravity(device).normalized()
	return turned_by(raw, up)


## However he tips the controller toward him, turning it left is left: what
## counts is the turn round the line straight up.
static func turned_by(raw: Vector3, up: Vector3) -> Vector2:
	var left: float = raw.y
	if absf(up.y) > 0.3:
		left = raw.dot(up * signf(up.y))
	var by := Vector2(left, raw.x)
	var fast: float = by.length()
	if fast < TUNING.still:
		by *= fast / TUNING.still
	return by


func _forget_gyro() -> void:
	_gone = Vector2.ZERO
	_has_gone = false


## They cost the controller's battery, so they run only while they are wanted.
func _set_sensors() -> void:
	if not on or not Input.has_joy_motion_sensors(device):
		return
	var wanted: bool = PadSettings.gyro != PadSettings.Gyro.OFF
	if Input.is_joy_motion_sensors_enabled(device) != wanted:
		Input.set_joy_motion_sensors_enabled(device, wanted)


func _tall() -> float:
	return get_viewport().get_visible_rect().size.y


## As the view shakes, so does the controller.
func shake(much: float) -> void:
	if on and PadSettings.shakes and hands.by_player:
		var hard: float = clampf(much * TUNING.shake_share, 0.0, 1.0)
		Input.start_joy_vibration(device, hard, hard * hard, TUNING.shake_seconds * (0.5 + much))


# --- its light -------------------------------------------------------------------

func _shine(dt: float) -> void:
	_beat += dt
	if not has_light():
		return
	var now: Color = light_now() if PadSettings.light else Color.BLACK
	# As often as the eye sees it: each change is a message to the controller.
	if absf(now.r - _lit.r) + absf(now.g - _lit.g) + absf(now.b - _lit.b) < 0.03:
		return
	_lit = now
	Input.set_joy_light(device, now)


## His kit's color: low where nothing can touch him or he plays by the mouse, up
## and down when he is badly hurt, and theirs in between while somebody is about
## to get into the Well.
func light_now() -> Color:
	var run: KitRun = hands.run
	if run.hand == null or run.story.is_quiet():
		return _lamp(KitLook.PALETTE.color(&"honor"), TUNING.light_low)
	var color: Color = KitLook.kit_color(run.hand.id)
	color.h = fposmod(color.h + TUNING.light_hues.get(run.hand.id, 0.0), 1.0)
	if not on or get_tree().paused or run.over or run.taln().state in [KitTaln.State.UNDER, KitTaln.State.DOWN]:
		return _lamp(color, TUNING.light_low)
	if run.watch.warns and fposmod(_beat * TUNING.light_warns, 1.0) < 0.5:
		return _lamp(KitLook.foe_crack(), TUNING.light)
	var health: Health = run.taln().health
	var bright: float = TUNING.light
	if health.current / health.tuning.max_health < TUNING.light_hurt:
		bright = lerpf(TUNING.light_low, TUNING.light, 0.5 + 0.5 * cos(_beat * TUNING.light_beats * TAU))
	return _lamp(color, bright)


static func _lamp(color: Color, bright: float) -> Color:
	return Color.from_hsv(color.h, minf(1.0, color.s * TUNING.light_strong), bright)
