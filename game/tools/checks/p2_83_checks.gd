extends "res://tools/checks/p2_41_base.gd"
## P2-83 (spec v1.97): whatever he holds down lets go of everything it changed, also
## when something comes between: a stone he runs into, another kit, a leap, the way
## under the map, falling, a pause. What run_kit_monkey.gd found goes in here.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_83_checks.gd

const BETWEEN: Array[StringName] = [&"nothing", &"kit", &"leap", &"under", &"fall"]


func _run() -> void:
	await _check_skid()
	await _check_skid_held()
	for kit: StringName in KitMarch.KITS:
		for between in BETWEEN:
			await _check_between(kit, between)
	await _check_pause()


## Everything as it is when he holds nothing. Empty if it is.
func _left_over() -> String:
	var over: Array[String] = []
	if camera.view != KitCamera.View.BEHIND:
		over.append("the view is %s" % KitCamera.View.find_key(camera.view))
	if camera.sighted:
		over.append("he looks down the sight")
	if run.meteor().aiming or run.meteor().wound >= 0.0 or run.meteor().caught:
		over.append("he winds up")
	if Engine.time_scale < 0.95:
		over.append("the world goes at %.2f" % Engine.time_scale)
	if not is_equal_approx(taln.pace, 1.0):
		over.append("he walks at %.2f" % taln.pace)
	if hands.holds_any():
		over.append("a button is down")
	return ", ".join(over)


## Still fast from a landing he winds up for the next throw, and there is a stone.
func _skid() -> bool:
	await _fresh(&"meteor", true)
	hands.press(Kit.RIGHT)
	await _ticks(20)
	var wound: bool = run.meteor().aiming and camera.view == KitCamera.View.MAP
	taln.velocity = Vector3(0.0, 0.0, -22.0)
	run.meteor()._meet(Vector3.BACK, run.find_children("*", "KitStone", true, false)[0])
	return wound and run.meteor().caught


func _check_skid() -> void:
	var so: bool = await _skid()
	_check("A stone while he winds up: he hangs there", so, "aiming %s, caught %s" % [run.meteor().aiming, run.meteor().caught])
	_check("A stone while he winds up: seen from behind, to pick the way out", camera.view == KitCamera.View.BEHIND and not run.meteor().aiming,
			"%s" % KitCamera.View.find_key(camera.view))
	await _ticks(6)
	hands.release(Kit.RIGHT)
	_check("A stone while he winds up: let go, he flies", taln.state == KitTaln.State.AIR and taln.speed() > 10.0, "%.1f m/s" % taln.speed())
	await _until_down()
	await _ticks(20)
	_check("A stone while he winds up: and nothing is left of it", _left_over().is_empty(), _left_over())


func _check_skid_held() -> void:
	await _skid()
	# As long as he can hang there, and the button stays down.
	await _seconds(1.5)
	_check("A stone while he winds up: held too long, he flies too", not run.meteor().caught, "")
	hands.release(Kit.RIGHT)
	await _until_down()
	await _ticks(20)
	_check("A stone while he winds up: nothing is left of that either", _left_over().is_empty(), _left_over())


func _check_between(kit: StringName, between: StringName) -> void:
	await _fresh(kit, true)
	_look_at(OPEN + Vector3(0.0, 0.0, -12.0))
	hands.press(Kit.RIGHT)
	await _ticks(24)
	match between:
		&"kit":
			hands.take(run.kit(&"meteor" if kit != &"meteor" else &"plague"))
		&"leap":
			hands.press(&"space")
			hands.release(&"space")
		&"under":
			hands.press(&"under")
			await _ticks(20)
			hands.release(&"under")
		&"fall":
			taln.health.damage(999.0, Damage.Type.KINETIC)
	await _ticks(12)
	hands.release(Kit.RIGHT)
	if between == &"fall":
		await _seconds(taln.body.down_seconds + 0.3)
	await _until_down()
	await _seconds(0.8)
	_check("%s's right button, %s between: nothing is left of it" % [kit, between], _left_over().is_empty(), _left_over())


## The same through what a player's hands go through.
func _check_pause() -> void:
	await _fresh(&"plague", true)
	hands.by_player = true
	await _send(&"kit_right", true)
	var looks: bool = camera.sighted
	paused = true
	await process_frame
	await _send(&"kit_right", false)
	paused = false
	await _seconds(0.5)
	_check("A pause: let go in it, he looks down the sight no more", looks and _left_over().is_empty(), "before %s, now %s" % [looks, _left_over()])


func _send(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	event.strength = 1.0 if down else 0.0
	Input.parse_input_event(event)
	for i in 3:
		await process_frame
