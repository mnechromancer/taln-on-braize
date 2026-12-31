class_name KitHands
extends Node
## Taln's buttons on the four-kit run (P2-41, spec v1.54). The left button is
## the basic attack of the kit in his hand and the right one its special; Q, E,
## R and F are its abilities. What every kit shares: Space gets him out (a leap,
## a drop in the air, up from under), Shift held takes him under the map, Tab
## shows all of it from above and back, the wheel changes kits, and 1 to 4 tell
## a kit whether it goes on by itself. A controller's sticks, D-pad and gyro are
## KitPad's.
##
## Buttons come in as events, so they count at once while the world is slowed.
## Bots and checks call press, release and walk instead of pressing keys.

signal kit_changed(kit: Kit)
signal auto_changed(kit: Kit)
## He pressed for something that isn't ready, and not for a good while.
signal refused(button: StringName)

const LEFT := Kit.LEFT
const RIGHT := Kit.RIGHT
## Input action of every button that is held or let go.
const ACTIONS: Dictionary[StringName, StringName] = {
	&"left": &"kit_left", &"right": &"kit_right", &"q": &"kit_q", &"e": &"kit_e", &"r": &"kit_r", &"f": &"kit_f",
	&"space": &"kit_space", &"under": &"kit_under", &"over": &"kit_over",
	&"next": &"kit_next", &"prev": &"kit_prev",
	&"auto_1": &"kit_auto_1", &"auto_2": &"kit_auto_2", &"auto_3": &"kit_auto_3", &"auto_4": &"kit_auto_4",
}
const AUTO: Array[StringName] = [&"auto_1", &"auto_2", &"auto_3", &"auto_4"]
## The world's pace while he looks at the map.
const OVER_PACE := 0.35

## Nobody reads the keyboard (bots and checks).
var by_player: bool = true
var run: KitRun
var pad: KitPad
## Shared things he has done, for the hints: &"space", &"under", &"over",
## &"switch", &"auto".
var done: Dictionary[StringName, bool] = {}

var _down: Dictionary[StringName, bool] = {}
var _walk: Vector2 = Vector2.ZERO
var _below_left: float = 0.0
## Triggers that are down: one sends an event for every bit it moves.
var _pulled: Dictionary[StringName, bool] = {}
## What he pressed a moment before it was ready, and how long that still counts.
var _early: StringName = &""
var _early_left: float = 0.0


func set_up(of: KitRun) -> void:
	run = of
	pad = KitPad.new()
	pad.name = "KitPad"
	pad.hands = self
	add_child(pad)


func held(button: StringName) -> bool:
	return _down.get(button, false)


## x: right, y: ahead; as he sees it.
func walk(to: Vector2) -> void:
	_walk = to.limit_length(1.0)


## Flat, where he looks; from above, toward the cursor.
func look_flat() -> Vector3:
	var camera: KitCamera = run.camera()
	if camera.view == KitCamera.View.OVER or camera.aim_override != null:
		var to: Vector3 = camera.aim_point(400.0) - run.taln().global_position
		to.y = 0.0
		if to.length() > 0.5:
			return to.normalized()
	return KitTaln.way(camera.yaw)


# --- buttons ---------------------------------------------------------------------

func press(button: StringName) -> void:
	if _stays(button) and can_act():
		# Once more: that was it.
		release(button)
		return
	if held(button) or not can_act():
		return
	_down[button] = true
	if button == &"f" and run.story.march and run.story.march.takes_mark():
		run.story.march.blow()
		return
	match button:
		&"space":
			_space()
		&"under":
			run.meteor().wants_under = true
			go_under()
		&"over":
			_look_over()
		&"next":
			_down.erase(button)
			change_kit(1)
		&"prev":
			_down.erase(button)
			change_kit(-1)
		&"auto_1", &"auto_2", &"auto_3", &"auto_4":
			toggle_auto(AUTO.find(button))
		&"left":
			run.hand.press(LEFT)
		&"right":
			if run.taln().state != KitTaln.State.UNDER or run.hand == run.earth():
				run.hand.press(RIGHT)
			else:
				run.say(KitText.NOT_NOW)
		_:
			var ability: StringName = run.hand.ability_on(button)
			if ability != &"" and run.hand.knows(ability):
				if run.hand.again(ability):
					return
				if not _comes_later(button, run.hand.cooldowns.get(ability, 0.0)):
					run.hand.press(ability)
			elif button == &"f" and ability == &"":
				run.progress.ask()


## Not ready yet: a moment too early counts once it is, anything else is refused.
func _comes_later(button: StringName, left: float) -> bool:
	if left <= 0.0:
		return false
	var early: float = run.taln().body.press_early
	if left <= early:
		_early = button
		_early_left = early
	else:
		refused.emit(button)
	return true


## What he pressed too early, as soon as it is ready.
func _catch_up(delta: float) -> void:
	if _early == &"":
		return
	_early_left -= delta
	var button: StringName = _early
	if button == &"space":
		if run.taln().state == KitTaln.State.GROUND and run.taln().leap_left <= 0.0:
			_early = &""
			_space()
	else:
		var ability: StringName = run.hand.ability_on(button)
		if run.hand.is_ready(ability):
			_early = &""
			run.hand.press(ability)
			if not held(button):
				run.hand.release(ability)
	if _early_left <= 0.0:
		_early = &""


func release(button: StringName) -> void:
	if not held(button):
		return
	_down.erase(button)
	match button:
		&"under":
			run.meteor().wants_under = false
			come_up()
		&"left":
			run.hand.release(LEFT)
		&"right":
			run.hand.release(RIGHT)
		&"q", &"e", &"r", &"f":
			var ability: StringName = run.hand.ability_on(button)
			if ability != &"" and run.hand.knows(ability):
				run.hand.release(ability)


## Whether it goes on with nobody's finger on it (PlaySettings.stays, P2-138). The sight ends
## by itself too, where a leap or a stone ends it. A way under the map he can't take yet isn't
## kept for later: he would go down when he no longer thinks of it.
func _stays(button: StringName) -> bool:
	if not PlaySettings.stays or not held(button):
		return false
	if button == &"under":
		return run.taln().state == KitTaln.State.UNDER or (run.taln().under_left <= 0.0 and run.taln().state != KitTaln.State.DOWN)
	return button == &"right" and run.hand == run.plague() and run.plague().sighted


func can_act() -> bool:
	return run and run.hand and not run.over and not run.is_looking() and not get_tree().paused


func change_kit(by: int) -> void:
	var owned: Array[Kit] = run.owned_kits()
	if owned.size() < 2:
		return
	take(owned[posmod(owned.find(run.hand) + by, owned.size())])


## Whether he holds one of the kit's buttons.
func holds_any() -> bool:
	return [LEFT, RIGHT, &"q", &"e", &"r", &"f"].any(func(button: StringName) -> bool: return _down.has(button))


## by_him: he pressed for it. At one of his stations they change without him.
func take(kit: Kit, by_him: bool = true) -> void:
	if kit == run.hand or not kit.owned:
		return
	if by_him and run.story.has_rule(KitStation.Rule.NAMES):
		run.say(KitText.NOT_BY_HIM)
		return
	done[&"switch"] = true
	# What he held belonged to the other kit. The left button strikes with every
	# one of them, so held it goes on.
	for button: StringName in [RIGHT, &"q", &"e", &"r", &"f"]:
		_down.erase(button)
	if _early != &"space":
		_early = &""
	run.take_kit(kit)
	kit_changed.emit(kit)


func toggle_auto(index: int) -> void:
	if index < 0 or index >= run.kits.size() or not run.kits[index].owned:
		return
	done[&"auto"] = true
	var kit: Kit = run.kits[index]
	kit.auto_on = not kit.auto_on
	run.say((KitText.AUTO_ON if kit.auto_on else KitText.AUTO_OFF) % KitText.big(run.called(kit.id)))
	auto_changed.emit(kit)


# --- what every kit shares -------------------------------------------------------

func _space() -> void:
	var taln: KitTaln = run.taln()
	var meteor: MeteorKit = run.meteor()
	match taln.state:
		KitTaln.State.GROUND:
			if _comes_later(&"space", taln.leap_left):
				return
			var at: Vector3 = taln.global_position
			meteor.thrown = false
			if run.hand.instead_of_leap():
				done[&"space"] = true
				return
			if taln.leap():
				done[&"space"] = true
				run.hand.let_go()
				run.plague().on_leap(at)
				meteor.on_left(at)
				run.sounds.play(&"leap", at)
		KitTaln.State.AIR:
			if meteor.owned and taln.drop():
				# A drop is a landing of his, whoever threw him up.
				meteor.thrown = true
				done[&"space"] = true
				run.sounds.play(&"drop", taln.global_position)
			else:
				# Nearly down: he leaps from there.
				_early = &"space"
				_early_left = taln.body.press_early
		KitTaln.State.UNDER:
			if _stays(&"under"):
				release(&"under")
			else:
				come_up()


## on_purpose: he pressed for it, so he needn't be told how.
func go_under(on_purpose: bool = true) -> void:
	if run.taln().go_under():
		if on_purpose:
			done[&"under"] = true
		run.hand.let_go()
		run.camera().set_view(KitCamera.View.UNDER)
		run.fx.puff(run.taln().global_position + Vector3.UP * 0.2, 14, KitLook.PALETTE.color(&"bone"), 5.0)
		run.sounds.play(&"under", run.taln().global_position)


func come_up() -> void:
	var taln: KitTaln = run.taln()
	if taln.state != KitTaln.State.UNDER:
		return
	run.hand.let_go()
	var radius: float = taln.body.rise_radius
	taln.rise()
	run.camera().set_view(KitCamera.View.BEHIND)
	run.fx.ring(taln.global_position, radius, KitLook.PALETTE.color(&"bone"), 0.3)
	run.fx.puff(taln.global_position + Vector3.UP * 0.3, 22, KitLook.PALETTE.color(&"bone"), 8.0)
	run.sounds.play(&"rise", taln.global_position)
	run.shake(0.25)


func _look_over() -> void:
	var camera: KitCamera = run.camera()
	if camera.view == KitCamera.View.OVER:
		camera.set_view(KitCamera.View.BEHIND)
		run.hand.let_go()
	elif camera.view == KitCamera.View.BEHIND and run.taln().is_up():
		done[&"over"] = true
		run.hand.let_go()
		camera.set_view(KitCamera.View.OVER)


## Under the map the left button strikes up at whoever walks over him.
func _strike_up() -> void:
	if _below_left > 0.0:
		return
	var taln: KitTaln = run.taln()
	var body: KitBodyTuning = taln.body
	var at: Vector3 = taln.global_position
	var slots: PackedInt32Array = run.swarm().indices_in_radius(at, body.below_radius)
	var stone: KitFoeStone = run.foe_stone_near(at, body.below_radius)
	if stone == null and run.breaker.is_under and run.breaker.gap_to(at) <= body.below_radius:
		# It is down here with him.
		stone = run.breaker
	_below_left = body.below_interval
	run.swarm().set_striker(Kit.STRIKERS.get(run.hand.id, 0))
	for slot: int in slots:
		var out: Vector3 = (run.swarm().get_enemy_position(slot) - at).normalized()
		if run.hand == run.plague():
			run.swarm().infect_enemy(slot, -1)
		elif run.hand == run.summon():
			run.summon().mark(slot)
		run.swarm().strike(slot, body.below_damage * run.hand.power(), Damage.Type.KINETIC, out * 3.0)
		run.swarm().lift_enemy(slot, body.below_lift * (1.4 if run.hand == run.meteor() else 1.0))
	if stone:
		stone.hurt(body.below_damage * run.hand.power(), at, true)
	run.fx.spike(at, run.hand.color())
	run.fx.ring(at, body.below_radius, run.hand.color(), 0.25)
	run.sounds.play(&"below", at, 0.6 if slots.is_empty() and stone == null else 1.0)


# --- every frame -----------------------------------------------------------------

## Once a physics frame, before the kits.
func tick(delta: float) -> void:
	_below_left = maxf(0.0, _below_left - delta)
	var taln: KitTaln = run.taln()
	var camera: KitCamera = run.camera()
	taln.looks = camera.yaw
	taln.faces_look = camera.sighted or held(LEFT)
	if not can_act():
		taln.wish = Vector3.ZERO
		_early = &""
		return
	if camera.view == KitCamera.View.OVER:
		taln.wish = Vector3.ZERO
	else:
		var ahead: Vector3 = KitTaln.way(camera.yaw)
		taln.wish = Vector3(-ahead.z, 0.0, ahead.x) * _walk.x + ahead * _walk.y
	_catch_up(delta)
	if held(&"under") and taln.state == KitTaln.State.GROUND:
		go_under()
	if held(LEFT) and taln.state == KitTaln.State.UNDER:
		_strike_up()
	if taln.state != KitTaln.State.UNDER and camera.view == KitCamera.View.UNDER:
		camera.set_view(KitCamera.View.BEHIND)


func _process(_delta: float) -> void:
	if not can_act():
		return
	var camera: KitCamera = run.camera()
	if camera.view == KitCamera.View.OVER:
		run.clock.slow(&"over", OVER_PACE)
	else:
		run.clock.clear(&"over")
	if not by_player:
		return
	_walk = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	camera.pan_wish = Vector2(_walk.x, -_walk.y) if camera.view == KitCamera.View.OVER else Vector2.ZERO
	# Let go while a menu was up.
	for button: StringName in _down.keys():
		if not Input.is_action_pressed(ACTIONS[button]) and not _stays(button):
			release(button)


func _unhandled_input(event: InputEvent) -> void:
	if not by_player or not can_act():
		return
	if event is InputEventMouseButton:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			return
		var click: InputEventMouseButton = event
		var turned: float = float(click.button_index == MOUSE_BUTTON_WHEEL_UP) - float(click.button_index == MOUSE_BUTTON_WHEEL_DOWN)
		if turned != 0.0:
			if click.pressed:
				_wheel(turned, click.ctrl_pressed)
			get_viewport().set_input_as_handled()
			return
	# Ctrl and a number are the debug keys.
	if event is InputEventKey and (event as InputEventKey).ctrl_pressed and (event as InputEventKey).physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
		return
	for button: StringName in ACTIONS:
		if event.is_action_pressed(ACTIONS[button]):
			if event is InputEventJoypadMotion:
				if _pulled.get(button, false):
					continue
				_pulled[button] = true
			press(button)
		elif event.is_action_released(ACTIONS[button]):
			_pulled.erase(button)
			if not _stays(button):
				release(button)


## It zooms down the sight, and with Ctrl over the map; else it changes kits.
func _wheel(up: float, ctrl: bool) -> void:
	var camera: KitCamera = run.camera()
	if camera.sighted or (ctrl and camera.view == KitCamera.View.OVER):
		camera.zoom_by(up)
	else:
		change_kit(-int(up))
