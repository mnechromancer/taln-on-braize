extends "res://tools/checks/p2_41_base.gd"
## Automated checks for the four-kit run (P2-41, spec v1.54): the start screen,
## the buttons every kit shares, switching and what goes on by itself, the
## camera's ways to look, how new things come, the roads, the outposts, the
## breaker and both ends, the words and the report.
## Each kit's own abilities, and what two do together, are in p2_41_kits_checks.gd.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_41_checks.gd
## Exit code is the number of failed checks.

const BANNED: Array[String] = ["win", "won", "lose", "lost", "defeat", "victory", "game over", "dead", "died", "death", "fail"]


func _run() -> void:
	# New things as light comes in, and all four kits: what v1.54 has. The ways
	# since are in p2_43_checks.gd.
	var tuning: KitRunTuning = load("res://data/tuning/kits/kit_run_tuning.tres")
	tuning.comes = KitRunTuning.Comes.AS_THEY_COME
	tuning.many = KitRunTuning.Many.ALL_FOUR
	await _check_start()
	await _check_keys()
	await _check_shared()
	await _check_camera()
	await _check_switching()
	await _check_auto_manners()
	await _check_down()
	await _check_pace()
	await _check_roads()
	await _check_outposts()
	await _check_breaker()
	await _check_ends()
	_check_words()
	await _check_report()
	await _check_round()
	print("")
	print("MANUAL  How the views move, whether he can tell what is his at a glance, and how it feels to throw him.")


# --- before it begins ------------------------------------------------------------

func _check_start() -> void:
	run = (load(RUN) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 10:
		await process_frame
	_check("Start: it asks for a kit, and the game stands still", menu.asks == &"start" and paused and run.hand == null and menu.option_texts().size() == 12,
			", ".join(menu.option_texts()))
	await create_timer(0.5).timeout
	menu.press(KitMenu.FIRST_KIT + 1)
	await _ticks(3)
	var plague: PlagueKit = run.plague()
	_check("Start: he begins with the one he picked, and only its two buttons", not paused and run.hand == plague
			and run.owned_kits().size() == 1 and plague.known.is_empty() and plague.knows(&"left") and plague.knows(&"right"), "%d kit(s)" % run.owned_kits().size())
	_check("Start: nothing of the old kit is on", run.taln().loadout.process_mode == Node.PROCESS_MODE_DISABLED
			and run.get_node_or_null(^"ReturnSequence") == null and run.get_node_or_null(^"Hud") == null, "")
	await _fresh(&"earth", true)
	_check("Start: all four, with everything", run.owned_kits().size() == 4
			and run.kits.all(func(kit: Kit) -> bool: return kit.next_ability() == &""), "%d kits" % run.owned_kits().size())


# --- opened as he opens it, and once more ----------------------------------------

## The start screen of a run that is the game's own scene, and its first answer.
func _begins_at(row: int, kit: StringName) -> bool:
	for i in 10:
		await process_frame
	run = current_scene as KitRun
	if run == null:
		return false
	var menu: KitMenu = run.get_node(^"KitMenu")
	var asked: bool = menu.asks == &"start" and paused
	menu._held = 0.0
	menu.press(KitMenu.FIRST_KIT + row)
	await _ticks(20)
	return asked and run.hand == run.kit(kit) and Cycle.director().station == run and not paused and run.wave == 0 and run.well_health == run.tuning.well_health


## The next run, and nobody asked him anything.
func _goes_again(kit: StringName) -> bool:
	var old: KitRun = run
	for i in 300:
		await physics_frame
		if current_scene is KitRun and current_scene != old and (current_scene as KitRun).hand:
			break
	run = current_scene as KitRun
	if run == null or run == old:
		return false
	await _ticks(20)
	return (run.get_node(^"KitMenu") as KitMenu).asks == &"" and run.hand == run.kit(kit) and Cycle.director().station == run and not paused and run.wave == 0


func _check_round() -> void:
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	paused = false
	change_scene_to_file(RUN)
	var opened: bool = await _begins_at(2, &"earth")
	var pause: PauseMenu = run.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	var stood: bool = paused
	pause.press(&"start_over")
	pause.press(&"start_over")
	var same: bool = await _goes_again(&"earth")
	pause = run.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	pause.press(&"to_start")
	var asks_twice: bool = pause.is_open
	pause.press(&"to_start")
	var over: bool = await _begins_at(0, &"meteor")
	run._hurt_well(9999.0)
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 60 * 8:
		if menu.asks == &"end":
			break
		await physics_frame
	var ended: bool = menu.asks == &"end"
	menu._held = 0.0
	menu.press(0)
	var again: bool = await _goes_again(&"meteor")
	run._hurt_well(9999.0)
	menu = run.get_node(^"KitMenu")
	for i in 60 * 8:
		if menu.asks == &"end":
			break
		await physics_frame
	menu._held = 0.0
	menu.press(menu.option_texts().find_custom(func(one: String) -> bool: return one.ends_with(KitText.TO_START)))
	var picks: bool = await _begins_at(4, &"meteor")
	_check("Round: opened as the game's scene, to the start screen from the pause, and from the end screen", opened and stood and asks_twice and over and ended and picks,
			"opened %s, paused %s, asks twice %s, over %s, ended %s, picks %s" % [opened, stood, asks_twice, over, ended, picks])
	_check("Round: started over, or going again, he plays at once with the kit he began with (P2-154)", same and again, "from the pause %s, from the end %s" % [same, again])
	pause = run.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	pause.press(&"start_over")
	pause.press(&"start_over")
	_check("Round: and with everything, if he had that", await _goes_again(&"meteor") and run.owned_kits().size() == 4, "%d kits" % run.owned_kits().size())
	if current_scene:
		unload_current_scene()
	Cycle.director().scene_override = ""
	await process_frame


# --- the keyboard ----------------------------------------------------------------

func _event(action: StringName, down: bool) -> void:
	# The event itself, as a key or a button would send it.
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			var sent: InputEvent = event.duplicate()
			sent.set("pressed", down)
			Input.parse_input_event(sent)
			return


func _check_keys() -> void:
	var missing: Array[String] = []
	for action: StringName in KitHands.ACTIONS.values():
		if not InputMap.has_action(action) or InputMap.action_get_events(action).is_empty():
			missing.append(action)
	_check("Keys: every button has its key", missing.is_empty(), ", ".join(missing))
	await _fresh(&"earth", true)
	hands.by_player = true
	_event(&"kit_q", true)
	await _ticks(2)
	var down: bool = hands.held(&"q")
	_event(&"kit_q", false)
	await _ticks(2)
	_check("Keys: a key goes down and comes up", down and not hands.held(&"q"), "")
	_event(&"kit_over", true)
	_event(&"kit_over", false)
	await _ticks(3)
	var over: bool = camera.view == KitCamera.View.OVER
	_event(&"kit_over", true)
	_event(&"kit_over", false)
	await _ticks(3)
	_check("Keys: Tab is the whole map from above, and Tab again is back", over and camera.view == KitCamera.View.BEHIND, "")
	_event(&"kit_under", true)
	await _ticks(3)
	var under: bool = taln.state == KitTaln.State.UNDER
	_event(&"kit_under", false)
	await _ticks(3)
	_check("Keys: Shift held is under the map, let go is up", under and taln.state != KitTaln.State.UNDER, "")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var was: Kit = run.hand
	_event(&"kit_next", true)
	_event(&"kit_next", false)
	await _ticks(2)
	var headless: bool = DisplayServer.get_name() == "headless"
	_check("Keys: the wheel changes kits", headless or run.hand != was, "headless has no mouse" if headless else String(run.hand.id))
	_event(&"kit_auto_2", true)
	_event(&"kit_auto_2", false)
	await _ticks(2)
	_check("Keys: 2 tells the second kit to go on by itself", run.kits[1].auto_on, "")
	hands.by_player = false


# --- what every kit shares -------------------------------------------------------

func _check_shared() -> void:
	await _fresh(&"plague", true)
	camera.yaw = 0.0
	hands.walk(Vector2(0, 1))
	await _seconds(1.0)
	var went: Vector3 = taln.global_position - OPEN
	hands.walk(Vector2.ZERO)
	_check("Shared: he runs where he looks", went.z < -5.0 and absf(went.x) < 0.5, "%.1v in a second" % went)

	# Momentum: what he has over a run wears off, it doesn't stop.
	_quiet()
	taln.velocity = Vector3(0, 0, -20)
	await _seconds(0.5)
	_check("Shared: he slides on what he has", taln.speed() > 12.0 and taln.speed() < 18.0, "%.1f m/s after half a second" % taln.speed())

	# Space: a leap away from where he looks, and nobody touches him meanwhile.
	_quiet()
	camera.yaw = 0.0
	hands.press(&"space")
	hands.release(&"space")
	await _ticks(3)
	var hp: float = taln.health.current
	taln.health.damage(30.0, Damage.Type.KINETIC)
	var safe: bool = is_equal_approx(taln.health.current, hp)
	await _until_down()
	var back: float = taln.global_position.z - OPEN.z
	hands.press(&"space")
	hands.release(&"space")
	await _ticks(2)
	_check("Shared: Space leaps out of there, unhurt, and not again at once", safe and back > 8.0 and taln.state == KitTaln.State.GROUND, "%.1f m back" % back)

	# Under the map: faster, unhurt, nobody goes for him, and he strikes up.
	_quiet()
	var brute: int = _put(run.brute, OPEN + Vector3(0, 0, -6))
	hands.press(&"under")
	hands.walk(Vector2(0, 1))
	await _ticks(30)
	hp = taln.health.current
	taln.health.damage(30.0, Damage.Type.KINETIC)
	safe = is_equal_approx(taln.health.current, hp) and run.scent.pull_radius <= 0.0
	hands.walk(Vector2.ZERO)
	taln.global_position = OPEN + Vector3(0, 0, -6)
	hands.press(&"left")
	await _ticks(6)
	hands.release(&"left")
	var below: float = swarm.get_enemy_hp(brute)
	_check("Shared: under the map nobody touches him, and Left strikes up", safe and below < 95.0 and taln.state == KitTaln.State.UNDER, "the brute has %.0f" % below)
	hands.release(&"under")
	await _ticks(3)
	_check("Shared: he comes up into them", swarm.get_enemy_hp(brute) < below and taln.state == KitTaln.State.AIR, "%.0f" % swarm.get_enemy_hp(brute))
	await _until_down()

	# Coming up where stone stands, he comes up beside it.
	_quiet(Vector3(0, 0, -38))
	hands.press(&"under")
	hands.walk(Vector2(0, 1))
	await _seconds(1.6)
	hands.walk(Vector2.ZERO)
	var inside: bool = run.map_rect.has_point(Vector2(taln.global_position.x, taln.global_position.z)) and taln.global_position.z < -46.0
	hands.release(&"under")
	await _until_down()
	_check("Shared: under high ground, he comes up where there is room", inside and not taln.test_move(taln.global_transform, Vector3.UP * 0.01, null, 0.001, true),
			"at %.1v" % taln.global_position)


# --- the camera ------------------------------------------------------------------

func _check_camera() -> void:
	await _fresh(&"meteor", true)
	await _seconds(KitLandmark.TUNING.title_seconds + 0.1)
	var cam: Camera3D = camera.view_camera()
	var off: Vector3 = cam.global_position - taln.global_position
	_check("Camera: over his shoulder, in perspective", cam.projection == Camera3D.PROJECTION_PERSPECTIVE and off.z > 2.5 and off.z < 6.0 and off.y > 1.0 and off.y < 4.0,
			"%.1v from him" % off)

	# What he raised himself doesn't push it into his back, or catch his aim there.
	var there: Vector3 = camera.aim_point(200.0)
	run.earth().stone = 99.0
	var at_his_back: KitWall = run.earth().raise_wall(run.earth().across(taln.global_position + Vector3(0, 0, 2.2), 0.0, 7))
	await _seconds(1.0)
	var still: Vector3 = cam.global_position - taln.global_position
	_check("Camera: a wall of his behind him doesn't push it in", still.distance_to(off) < 0.3 and at_his_back.blocks.size() >= 5, "%.1v, %.1v before" % [still, off])
	_check("Camera: and he aims past it", camera.aim_point(200.0).distance_to(there) < 1.0, "%.1f m off" % camera.aim_point(200.0).distance_to(there))
	run.earth().raise_wall(run.earth().across(taln.global_position + Vector3(0, 0, -6.0), 0.0, 7))
	camera.pitch = deg_to_rad(-4.0)
	await _seconds(0.5)
	var before_him: float = camera.aim_point(200.0).distance_to(taln.global_position)
	_check("Camera: one in front of him still catches it", before_him > 3.0 and before_him < 8.0, "%.1f m" % before_him)
	camera.pitch = deg_to_rad(camera.kit_tuning.start_pitch_deg)
	for wall in run.earth().walls.duplicate():
		for block in wall.blocks.duplicate():
			block.take_damage(9999.0)
	await _seconds(0.3)

	# Only he turns it.
	var yaw: float = camera.yaw
	run.meteor().throw_to(OPEN + Vector3(8, 0, -14))
	await _until_down()
	run.fx.ring(OPEN, 2.0, Color.WHITE)
	_check("Camera: a throw doesn't turn it", is_equal_approx(camera.yaw, yaw), "%.3f" % camera.yaw)
	camera.look_by(Vector2(100, 0))
	_check("Camera: the mouse does", camera.yaw < yaw - 0.1, "%.2f" % camera.yaw)

	# The sight closes in on what was in the middle.
	_quiet()
	run.take_kit(run.plague())
	camera.pitch = deg_to_rad(-4.0)
	await _seconds(0.4)
	var at: Vector3 = camera.aim_point(200.0)
	hands.press(&"right")
	await _seconds(0.4)
	var kept: Vector3 = camera.aim_point(200.0)
	_check("Camera: down the sight he looks at the same thing", kept.distance_to(at) < 1.0, "%.2f m off at %.0f m" % [kept.distance_to(at), at.distance_to(taln.global_position)])
	var slow: float = camera.yaw
	camera.look_by(Vector2(100, 0))
	slow = absf(camera.yaw - slow)
	hands.release(&"right")
	await _seconds(0.5)
	_check("Camera: and turns more slowly there", slow < deg_to_rad(camera.kit_tuning.mouse_deg) * 100.0 * 0.5, "%.3f" % slow)

	# The whole map: all four corners in the picture.
	_quiet()
	run.take_kit(run.meteor())
	hands.press(&"right")
	await _seconds(1.0)
	var out_of_it: int = 0
	var size: Vector2 = Vector2(cam.get_viewport().get_visible_rect().size)
	for x: float in [run.map_rect.position.x, run.map_rect.end.x]:
		for z: float in [run.map_rect.position.y, run.map_rect.end.y]:
			var spot: Vector2 = cam.unproject_position(Vector3(x, 0, z))
			if cam.is_position_behind(Vector3(x, 0, z)) or not Rect2(Vector2.ZERO, size).grow(2.0).has_point(spot):
				out_of_it += 1
	_check("Camera: the wound-up throw shows the whole map", out_of_it == 0, "%d corners out of the picture" % out_of_it)
	hands.release(&"right")
	await _until_down()

	# Over the map the world is slow and he stands.
	_quiet()
	hands.press(&"over")
	hands.release(&"over")
	await _ticks(20)
	hands.walk(Vector2(0, 1))
	await _ticks(10)
	var slowed: float = Engine.time_scale
	var stood: bool = taln.wish.is_zero_approx() and cam.global_position.y > 30.0
	hands.walk(Vector2.ZERO)
	hands.press(&"over")
	hands.release(&"over")
	await _seconds(0.6)
	_check("Camera: over the map the world goes slower, and he stands", stood and slowed < 0.5 and Engine.time_scale > 0.9, "pace %.2f" % slowed)

	# Under it, from below.
	hands.press(&"under")
	await _seconds(0.6)
	var below: float = cam.global_position.y
	hands.release(&"under")
	await _seconds(0.6)
	_check("Camera: under the map it looks up from below", below < -1.0 and cam.global_position.y > 0.2, "%.1f m" % below)


# --- changing kits ---------------------------------------------------------------

func _check_switching() -> void:
	await _fresh(&"meteor", true)
	var ids: Array[StringName] = []
	for i in 5:
		ids.append(run.hand.id)
		hands.press(&"next")
	_check("Kits: the wheel goes through all four and round", ", ".join(ids) == "meteor, plague, earth, summon, meteor", ", ".join(ids))
	hands.press(&"prev")
	hands.press(&"prev")
	hands.press(&"prev")
	_check("Kits: and back", run.hand.id == &"earth", String(run.hand.id))
	# What he held doesn't come along.
	run.take_kit(run.plague())
	hands.press(&"right")
	await _ticks(5)
	hands.press(&"next")
	_check("Kits: letting a kit go lets go of its buttons", not hands.held(&"right") and not camera.sighted and is_equal_approx(taln.pace, 1.0), "")
	var earth: EarthKit = run.earth()
	earth.auto_on = false
	hands.press(&"auto_3")
	hands.release(&"auto_3")
	var on: bool = earth.auto_on and not earth.helps()
	hands.press(&"next")
	on = on and earth.helps()
	hands.press(&"auto_3")
	hands.release(&"auto_3")
	_check("Kits: 3 turns Earthshaper's own hand on and off, and never while he has it", on and not earth.helps(), "")
	await _fresh(&"plague", false)
	hands.press(&"next")
	hands.press(&"auto_1")
	_check("Kits: with one kit there is nothing to change to", run.hand.id == &"plague" and not run.kits[0].owned, "")


## Going on by itself, no kit moves him, turns his view or slows the world.
func _check_auto_manners() -> void:
	await _fresh(&"plague", true)
	for kit in run.kits:
		kit.auto_on = true
	var used: Dictionary[StringName, int] = {}
	for kit in run.kits:
		kit.used.connect(func(ability: StringName, by_itself: bool) -> void:
			if by_itself:
				used[StringName("%s.%s" % [kit.id, ability])] = used.get(StringName("%s.%s" % [kit.id, ability]), 0) + 1)
	var here: Vector3 = taln.global_position
	var yaw: float = camera.yaw
	var pushed: float = 0.0
	var paced: float = 1.0
	for i in 14:
		_put(run.walker, OPEN + Vector3(i % 7 - 3, 0, -13 - i / 7))
	for i in 60 * 10:
		await physics_frame
		pushed = maxf(pushed, taln.global_position.distance_to(here))
		paced = minf(paced, Engine.time_scale)
	_check("Auto: they fight, and he stands and looks as he did", used.size() >= 3 and pushed < 0.1 and is_equal_approx(camera.yaw, yaw) and paced > 0.99
			and swarm.get_alive_count() < 14, "%s, moved %.2f m" % [used, pushed])


# --- he goes down ----------------------------------------------------------------

func _check_down() -> void:
	await _fresh(&"meteor", true)
	hands.press(&"right")
	await _ticks(30)
	taln.health.damage(999.0, Damage.Type.KINETIC)
	await _ticks(3)
	var lay: bool = taln.state == KitTaln.State.DOWN and camera.view == KitCamera.View.BEHIND and run.meteor().wound < 0.0
	await _seconds(2.6)
	_check("Down: he is back at the Well, whole, and nothing is lost", lay and taln.state == KitTaln.State.GROUND and taln.global_position.distance_to(taln.home) < 1.0
			and taln.health.current > 99.0 and run.owned_kits().size() == 4 and Cycle.director().outcome == Cycle.Outcome.NONE, "%d time" % taln.downs)
	hands._down.clear()
	await _seconds(1.6)
	taln.health.damage(40.0, Damage.Type.KINETIC)
	var hurt: float = taln.health.current
	await _seconds(2.0)
	var soon: float = taln.health.current
	await _seconds(3.0)
	_check("Down: left alone he mends", is_equal_approx(hurt, soon) and taln.health.current > hurt + 10.0, "%.0f, then %.0f" % [hurt, taln.health.current])


# --- one thing at a time ---------------------------------------------------------

func _check_pace() -> void:
	meta.kit_hints.clear()
	await _fresh(&"meteor", false)
	var progress: KitProgress = run.progress
	var menu: KitMenu = run.get_node(^"KitMenu")
	var times: Array[float] = []
	var began: float = 0.0
	var log: Array[String] = []
	var clocked := {"t": 0.0}
	progress.learned.connect(func(_kit: Kit, ability: StringName) -> void:
		times.append(clocked.t)
		log.append(ability))
	progress.stepped.connect(func(_kit: Kit) -> void: times.append(clocked.t); log.append("step"))
	progress.knew.connect(func(_kit: Kit) -> void: times.append(clocked.t); log.append("way"))
	progress.hinted.connect(func(_text: String) -> void: times.append(clocked.t); log.append("hint"))
	progress.light = 9999.0
	for i in 60 * 130:
		await physics_frame
		clocked.t += 1.0 / 60.0
		if menu.asks == &"knack":
			menu._held = 0.0
			menu.press(0)
	var closest: float = INF
	for i in range(1, times.size()):
		closest = minf(closest, times[i] - times[i - 1])
	_check("Pace: never two new things close together, however much light he has", times.size() >= 4 and closest >= run.tuning.quiet - 0.1,
			"%s, %.0f s apart at the least" % [", ".join(log), closest])
	_check("Pace: he uses a new one before the next comes", log[0] == "cairn" and not log[1] in ["step", "way"], ", ".join(log))

	# An outpost down: he picks another kit, and it comes into his hand.
	await _fresh(&"meteor", false)
	progress = run.progress
	menu = run.get_node(^"KitMenu")
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	var first_wait: float = await _until_asked(menu, 100.0)
	var asked: bool = menu.asks == &"next" and paused and menu.option_texts().size() == 3
	menu._held = 0.0
	menu.press(1)
	await _ticks(2)
	_check("Pace: an outpost down, and he picks another kit", asked and run.owned_kits().size() == 2 and run.hand.id == &"earth" and not paused
			and run.meteor().helps() == run.meteor().auto_on, "%s in hand" % run.hand.id)
	run.outposts[1].hurt(99999.0, run.outposts[1].global_position)
	var second_wait: float = await _until_asked(menu, 100.0)
	menu._held = 0.0
	menu.press(0)
	await _ticks(2)
	var three: int = run.owned_kits().size()
	var third_wait: float = await _until_asked(menu, 100.0)
	menu._held = 0.0
	menu.press(0)
	await _ticks(2)
	_check("Pace: the third with the other outpost, the last before the breaker gets up", three == 3 and run.owned_kits().size() == 4, "%d, then %d" % [three, run.owned_kits().size()])
	var least: float = run.tuning.kit_gap - 0.1
	_check("Pace: never two kits within a minute", minf(first_wait, minf(second_wait, third_wait)) >= least and first_wait < 100.0 and second_wait < 100.0 and third_wait < 100.0,
			"%.0f, %.0f and %.0f s apart" % [first_wait, second_wait, third_wait])

	# He gets no outpost down: another kit comes all the same.
	await _fresh(&"earth", false)
	menu = run.get_node(^"KitMenu")
	var wait: float = await _until_asked(menu, run.tuning.kit_latest + 40.0)
	_check("Pace: no outpost down, and another kit comes after a while", menu.asks == &"next" and wait >= run.tuning.kit_latest - 0.1, "after %.0f s" % wait)
	menu._held = 0.0
	menu.press(0)
	await _ticks(2)


## How long until the game asks for another kit, at most this long.
func _until_asked(menu: KitMenu, most: float) -> float:
	var ticks: int = 0
	while menu.asks != &"next" and ticks < most * 60.0:
		await physics_frame
		ticks += 1
	return ticks / 60.0


# --- the roads -------------------------------------------------------------------

func _check_roads() -> void:
	await _fresh(&"meteor", false)
	run._next_wave = 0.1
	await _ticks(10)
	var left: int = 0
	var right: int = 0
	for slot: int in swarm.indices_in_radius(Vector3(0, 0, -70), 60.0):
		if swarm.get_enemy_position(slot).x < 0.0:
			left += 1
		else:
			right += 1
	_check("Roads: a wave comes down both", left == 8 and right == 8, "%d and %d" % [left, right])
	_check("Roads: the Well sends guards out on both", run.units().size() == 4, "%d" % run.units().size())
	for unit in run.units().duplicate():
		unit.crumble(false)
	run._next_wave = 1.0e9
	taln.reset_body(Vector3(0, 0, -160))
	var full: float = run.well_health
	var first: float = INF
	for i in 60 * 45:
		await physics_frame
		if run.well_health < full and first == INF:
			first = i / 60.0
	_check("Roads: they go down to the Well, and each costs it", first < 45.0 and absf(run.well_health - (full - 16 * run.tuning.well_cost)) < 0.1 and swarm.get_alive_count() == 0,
			"the first after %.0f s, %.1f left, %d still about" % [first, run.well_health, swarm.get_alive_count()])

	# Waves grow, and new ones join.
	_quiet(Vector3(0, 0, -160))
	var seen: Dictionary[StringName, int] = {}
	var walkers: Array[int] = []
	for wave in range(run.wave + 1, 11):
		swarm.clear_all()
		run._next_wave = 0.0
		await _ticks(2)
		run._next_wave = 1.0e9
		var many: int = 0
		for slot: int in swarm.indices_in_radius(Vector3(0, 0, -80), 200.0):
			var id: StringName = swarm.get_enemy_type(slot).id
			seen[id] = mini(seen.get(id, 99), run.wave)
			many += int(id == &"kit_walker")
		walkers.append(many)
	_check("Roads: more each time, then runners, slingers and brutes, one kind after the other",
			walkers[-1] > walkers[0] and seen.get(&"kit_runner", 0) < seen.get(&"kit_slinger", 0) and seen.get(&"kit_slinger", 0) < seen.get(&"kit_brute", 0),
			"%s walkers, first seen %s" % [walkers, seen])

	# Whoever stands near draws them off; a guard fights them.
	_quiet()
	var slot: int = _put(run.walker, OPEN + Vector3(0, 0, -5), false)
	await _seconds(2.5)
	_check("Roads: they turn on him when he is near", taln.health.current < 100.0, "%.0f health" % taln.health.current)
	_quiet(Vector3(0, 0, -160))
	slot = _put(run.walker, Vector3(-16, 0, -40), false)
	var guard: KitUnit = run.add_unit(&"guard", KitRun.GUARD, Vector3(-16, 0, -34))
	guard.is_free = true
	guard.road = 0
	guard.leg = 1
	await _seconds(6.0)
	_check("Roads: a guard stops one of them", not swarm.is_enemy_alive(slot) and is_instance_valid(guard), "")


func _check_outposts() -> void:
	await _fresh(&"meteor", true)
	var outpost: KitFoeStone = run._outpost_on(0)
	_quiet(outpost.global_position + Vector3(4, 0, 12))
	run._next_throw = 0.0
	await _seconds(3.0)
	_check("Outposts: they throw at him when he comes near", taln.health.current < 100.0, "%.0f health" % taln.health.current)
	_check("Outposts: the breaker can't be hurt while one stands", not run.breaker.hurt(50.0, run.breaker.global_position) and run.breaker.share() >= 1.0, "")
	_check("Outposts: the swarm goes round one", run._ground.is_blocked_at(outpost.global_position.x, outpost.global_position.z), "")
	outpost.hurt(99999.0, outpost.global_position)
	await _ticks(20)
	_check("Outposts: down, they walk over its place, and waves come from farther off",
			outpost.is_down and not run._ground.is_blocked_at(outpost.global_position.x, outpost.global_position.z) and run._wave_from(0).z < -130.0,
			"%.0v" % run._wave_from(0))


func _check_breaker() -> void:
	await _fresh(&"meteor", true)
	for outpost in run.outposts:
		outpost.hurt(99999.0, outpost.global_position)
	await _ticks(5)
	var breaker: KitFoeStone = run.breaker
	_check("Breaker: both down, and it opens", not breaker.is_shut, "")
	_quiet(breaker.global_position + Vector3(0, 0, 12))
	run._next_slam = 0.0
	await _ticks(10)
	var warned: bool = run._slams.size() == 1 and taln.health.current >= 100.0
	await _seconds(2.0)
	_check("Breaker: it slams, and he sees where first", warned and taln.health.current < 70.0, "%.0f health" % taln.health.current)
	_quiet(Vector3(12, 0, -100))
	breaker.hurt(breaker.max_hp * 0.45, breaker.global_position)
	await _ticks(5)
	_check("Breaker: under 60% it gets up and comes down the other road", run.breaker_walks and run._walk_road == 0, "")
	run.earth().stone = 40.0
	var wall: KitWall = run.earth().raise_wall(run.earth().across(breaker.global_position.lerp(Vector3(-9, 0, -134), 0.6), 0.0, 5))
	var from: Vector3 = breaker.global_position
	await _seconds(7.0)
	var gone: float = breaker.global_position.distance_to(from)
	_check("Breaker: it walks through walls", gone > 6.0 and wall.blocks.size() < 5, "%.1f m, %d of 5 blocks left" % [gone, wall.blocks.size()])
	breaker.step(Vector3(-6, 0, -6), 0.0)
	run._walk_leg = -1
	await _seconds(3.0)
	_check("Breaker: at the Well it stands and strikes it", run.strikes_well and not run.over, "")
	# Its Fortresses are down, so he is asked for another kit in between.
	for tick in roundi((run.tuning.stone_first_blow + run.tuning.stone_every * run.tuning.stone_blows) * 60.0):
		if paused and not run.over:
			(run.get_node(^"KitMenu") as KitMenu)._shut()
		await physics_frame
	_check("Breaker: and then it is over", run.over and Cycle.director().outcome == Cycle.Outcome.CLOSED, "")


func _check_ends() -> void:
	await _fresh(&"meteor", true)
	for outpost in run.outposts:
		outpost.hurt(99999.0, outpost.global_position)
	run.breaker.hurt(99999.0, run.breaker.global_position)
	await _ticks(5)
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 60 * 8:
		if menu.asks == &"end":
			break
		await physics_frame
	var lines: Array[String] = menu.end_lines(Cycle.director().outcome)
	_check("Ends: the breaker falls, and the run is Held", menu.asks == &"end" and Cycle.director().outcome == Cycle.Outcome.HELD and paused, " / ".join(lines))
	paused = false
	await _fresh(&"meteor", false)
	run._hurt_well(9999.0)
	for i in 60 * 8:
		if run.get_node(^"KitMenu").asks == &"end":
			break
		await physics_frame
	_check("Ends: the Well at nothing, and it is Closed", Cycle.director().outcome == Cycle.Outcome.CLOSED and paused, "")
	paused = false
	Engine.time_scale = 1.0


# --- words and reports -----------------------------------------------------------

func _check_words() -> void:
	var words: Array[String] = []
	_gather((KitText as GDScript).get_script_constant_map(), words)
	var found: Array[String] = []
	for text in words:
		for word in BANNED:
			var regex := RegEx.create_from_string("(?i)\\b%s\\b(?!')" % word)
			if regex.search(text):
				found.append("%s: %s" % [word, text])
	_check("Words: nothing about winning or losing", found.is_empty() and words.size() > 80, "%d lines, %s" % [words.size(), found])


func _gather(from: Variant, into: Array[String]) -> void:
	if from is String:
		into.append(from)
	elif from is Dictionary:
		for value: Variant in (from as Dictionary).values():
			_gather(value, into)
	elif from is Array:
		for value: Variant in from:
			_gather(value, into)


func _check_report() -> void:
	await _fresh(&"summon", true)
	var facts: Dictionary[String, Variant] = run.report_facts()
	_check("Report: it says how the run stands", facts.map == "kit_run" and facts.kit == "summon" and facts.has("wave") and facts.has("well") and facts.has("breaker"), str(facts))
	run.pause_menu.open()
	var stopped: bool = paused and run.pause_menu.is_open
	run.pause_menu.close()
	_check("Report: Esc stops the game here too", stopped and not paused, "")
