extends "res://tools/checks/p2_41_base.gd"
## P2-153 (spec v2.67): nothing on the four-kit run moves in jerks between two ticks. There
## are fewer ticks here, so that five pictures come to one, as on a screen that is quicker
## than they are: a Thunderclast that runs, one that closes, and the rings for a throw, a
## wall and his army have to have moved in each of the five. What stands over an elite and
## the dark spot under everybody go by the swarm's steps: those are looked at in a slow world.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_153_checks.gd

const TICKS := 12
const SWARM_TICKS := 30
const PACE := 0.35
## Pictures looked at for each.
const LOOKS := 60

var practice: KitPractice


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await _check_runs()
	await _check_closes()
	await _check_throw()
	await _check_places()
	await _check_elite()
	await _check_spots()
	Engine.physics_ticks_per_second = 60
	await _check_between_runs()
	await _check_warm()
	print("\nMANUAL  On a screen with 120 pictures a second: the Thunderclast that runs, and a wall's rings from above while the mouse moves.")


## From one run to the next: dark at once, the ground measured while it is, and then away.
func _check_between_runs() -> void:
	await _fresh()
	await _ticks(40)
	_check("Between runs: while he plays there is nothing over it", not KitCurtain.is_down(), "")
	var menu: KitMenu = run.get_node(^"KitMenu")
	run._end(Cycle.Outcome.CLOSED)
	while menu.asks != &"end":
		await process_frame
	for i in 60:
		await process_frame
	_check("Between runs: nor over the screen after it", not KitCurtain.is_down(), "")
	var old: KitRun = run
	Cycle.director().scene_override = scene
	menu.press(menu.option_texts().find_custom(func(text: String) -> bool: return text.ends_with(KitText.TO_START)))
	_check("Between runs: he goes to the start screen, and it is dark before the map loads", KitCurtain.is_down() and is_instance_valid(old), "")
	var waited: int = 0
	while waited < 300 and (current_scene == null or current_scene == old or (current_scene.get_node(^"KitMenu") as KitMenu).asks != &"start"):
		await process_frame
		waited += 1
	run = current_scene as KitRun
	_check("Between runs: the ground is measured by the time he picks, so it doesn't stop him at his first step", run != null and run.has_ground() and paused, "%d frames" % waited)
	_check("Between runs: it is still dark then", KitCurtain.is_down(), "")
	for i in ceili(KitCurtain.GOES * 60.0) + 2:
		await process_frame
	menu = run.get_node(^"KitMenu")
	_check("Between runs: and then it isn't", not KitCurtain.is_down() and menu.asks == &"start", "")
	old = run
	menu._go_to(&"round")
	var dark: bool = KitCurtain.is_down()
	waited = 0
	while waited < 300 and (current_scene == null or current_scene == old or (current_scene.get_node(^"KitMenu") as KitMenu).asks != &"start"):
		await process_frame
		waited += 1
	run = current_scene as KitRun
	_check("Between runs: it is dark as well while another map comes that he picked (P2-155)", dark and run.layout.id == &"round", "%s, %d frames" % [dark, waited])
	paused = false
	unload_current_scene()
	Cycle.director().scene_override = ""
	await process_frame


func _practise(what: StringName, ticks: int = TICKS, pace: float = 1.0) -> void:
	Engine.physics_ticks_per_second = 60
	await _fresh()
	practice = run.practice
	practice.begin(what)
	taln.health.set_invulnerable(&"check", true)
	await _ticks(20)
	Engine.physics_ticks_per_second = ticks
	if pace < 1.0:
		run.clock.slow(&"check", pace)
	await _ticks(4)


## Where something is in each of so many pictures, and that it goes on evenly:
## [how many it stood still in, how far it went for each metre it got on, its longest step to its usual one].
func _looks(where: Callable, each: Callable = Callable()) -> Array:
	var all: Array[Vector3] = []
	for i in LOOKS:
		if each.is_valid():
			each.call()
		await process_frame
		all.append(where.call())
	var still: int = 0
	var went: float = 0.0
	var longest: float = 0.0
	for i in range(1, LOOKS):
		var step: float = all[i].distance_to(all[i - 1])
		still += int(step < 0.0005)
		went += step
		longest = maxf(longest, step)
	return [still, went / maxf(all[-1].distance_to(all[0]), 0.001), longest * (LOOKS - 1) / maxf(went, 0.001), went]


func _says(what: Array) -> String:
	return "still in %d of %d, %.2f m for a metre, longest step %.2f of the usual one, %.1f m" % [what[0], LOOKS, what[1], what[2], what[3]]


func _check_runs() -> void:
	for kind: StringName in [KitPractice.CLAST, KitPractice.RAM, KitPractice.HAND]:
		await _practise(kind)
		var stone: KitFoeStone = run.breaker
		var on := func() -> void: stone.step(stone.global_position + Vector3(0.0, 0.0, 0.2), 0.0, -1.0)
		physics_frame.connect(on)
		await _ticks(3)
		var it: Array = await _looks(func() -> Vector3: return stone.clast.get_global_transform_interpolated().origin)
		physics_frame.disconnect(on)
		_check("A Thunderclast on its way (%s): it goes on in every picture, and never back" % kind, it[0] == 0 and it[1] < 1.02 and it[2] < 1.2, _says(it))


func _check_closes() -> void:
	await _practise(KitPractice.HAND)
	var body: KitGrasp = run.breaker.clast
	body.shows = KitGrasp.Shows.FIST
	body.closes = 0.0
	await _ticks(2)
	var on := func() -> void: body.closes = minf(1.0, body.closes + 0.06)
	physics_frame.connect(on)
	await _ticks(2)
	var it: Array = await _looks(func() -> Vector3: return body.global_transform.affine_inverse() * (body.parts[&"Tip3"] as Node3D).global_position)
	physics_frame.disconnect(on)
	_check("The one from below: its fingers close in every picture", it[0] == 0 and it[2] < 3.0, _says(it))
	_check("What goes up from tick to tick: between two of them, and back at once where it begins again", is_equal_approx(KitClast.between(Vector2(0.9, 0.1)), 0.1) and is_equal_approx(KitClast.between(Vector2(-1.0, 0.2)), 0.2)
			and KitClast.between(Vector2(0.4, 0.6)) > 0.399 and KitClast.between(Vector2(0.4, 0.6)) < 0.601, "")


func _check_throw() -> void:
	await _practise(KitPractice.CROWD)
	run.take_kit(run.meteor())
	hands.press(&"right")
	await _until_aiming()
	var it: Array = await _looks(func() -> Vector3: return run.fx._mark.global_position)
	_check("A throw: its ring goes out in every picture", run.meteor().aiming and it[0] == 0 and it[1] < 1.02 and it[2] < 2.0, _says(it))
	hands.release(&"right")


func _until_aiming() -> void:
	for i in 200:
		if run.meteor().aiming:
			break
		await process_frame
	await _ticks(2)


func _check_places() -> void:
	for id: StringName in [&"earth", &"summon"]:
		await _practise(KitPractice.CROWD)
		run.earth().stone = 60.0
		run.take_kit(run.earth() if id == &"earth" else run.summon())
		run.camera().aim_override = null
		run.camera().pitch = deg_to_rad(-20.0)
		if id == &"summon":
			run.summon().motes = 60.0
			_tap(&"q")
			await _ticks(12)
		hands.press(&"right")
		await _ticks(3)
		# The last of them: the first one of a wall stays where he began it.
		var last := func() -> Vector3:
			var shown: Array = run.fx._places.filter(func(one: MeshInstance3D) -> bool: return one.visible)
			return (shown[-1] as MeshInstance3D).global_position if not shown.is_empty() else Vector3.ZERO
		var it: Array = await _looks(last, func() -> void: run.camera().turn(0.008, 0.0))
		_check("%s: the rings go with where he looks in every picture" % id, last.call() != Vector3.ZERO and it[0] == 0 and it[3] > 2.0, _says(it))
		hands.release(&"right")
	await _practise(KitPractice.CROWD)
	run.take_kit(run.earth())
	run.earth().stone = 60.0
	hands.press(&"right")
	await _ticks(3)
	var shown: bool = run.fx._places[0].visible
	hands.release(&"right")
	await _ticks(2)
	_check("A wall's rings are gone once it stands", shown and not run.fx._places[0].visible, "")


func _check_elite() -> void:
	await _practise(&"kit_porter", SWARM_TICKS, PACE)
	var hud: KitHud = run.get_node(^"KitHud")
	var marks: KitEliteMarks = hud._elite_marks
	var foe: KitFoes.Foe = run.foes.nearest_of(&"kit_porter")[0]
	# Not while it still gets faster.
	var was: float = 0.0
	for i in 60:
		for k in 6:
			await process_frame
		var now: float = run.swarm().get_enemy_velocity(foe.slot).length()
		if now > 1.0 and absf(now - was) < 0.05 * now:
			break
		was = now
	var it: Array = await _looks(func() -> Vector3: return run.foes.seen(foe))
	_check("An elite: where its picture hangs goes on in every picture, though they take thirty steps a second", it[0] == 0 and it[1] < 1.05 and it[2] < 2.5, _says(it))
	_check("An elite: that is never far from where it is", run.foes.seen(foe).distance_to(foe.at) < 0.4, "%.2f" % run.foes.seen(foe).distance_to(foe.at))
	var cam: Camera3D = run.camera().view_camera()
	run.camera().aim_override = null
	marks._process(0.0)
	var over: Vector2 = cam.unproject_position(run.foes.seen(foe) + Vector3.UP * (foe.type.body_height + KitEliteMarks.OVER))
	_check("An elite: its picture is over that place", marks._there.is_empty() or absf((marks._there[0][0] as Vector2).x - over.x) < 60.0, "%s, %s" % [marks._there, over])
	var down := KitFoes.Foe.new()
	down.slot = run.swarm().get_capacity() - 1 if run.swarm().has_method(&"get_capacity") else 2000
	down.at = Vector3(3.0, 0.0, 4.0)
	_check("An elite: one that is down stays where it was", run.foes.seen(down) == down.at, "")


func _check_spots() -> void:
	await _practise(KitPractice.CROWD, SWARM_TICKS, PACE)
	var place: KitPlace = run.get_node(^"KitPlace")
	run.hands.walk(Vector2(0.0, -1.0))
	await _ticks(20)
	var it: Array = await _looks(func() -> Vector3: return place.shaded[0] if not place.shaded.is_empty() else Vector3.ZERO)
	run.hands.walk(Vector2.ZERO)
	_check("The dark spot under him goes with him in every picture", it[0] == 0 and it[1] < 1.02 and it[2] < 1.3, _says(it))
	var in_a_tick: Array[Vector3] = [KitLook.seen(taln)]
	await physics_frame
	in_a_tick.append(KitLook.seen(taln))
	_check("At a tick he is where he is", in_a_tick[1] == taln.global_position, "%s" % [in_a_tick])


## What is only made later in a run has been there once before it begins (P2-185, KitWarm).
func _check_warm() -> void:
	KitWarm._had_shapes = false
	await _fresh()
	var warm: KitWarm = run.get_node(^"KitWarm")
	var marks: Array[Node] = warm.find_children("*", "MeshInstance3D", false, false)
	_check("Before a run: each mark that comes later is there, and nobody sees it", marks.size() == KitWarm.MARKS.size() and marks.all(func(mark: MeshInstance3D) -> bool: return not mark.visible), "%d" % marks.size())
	run.fx.show_lane(OPEN, OPEN + Vector3(0.0, 0.0, -9.0), 1.0, 0.5)
	run.fx.show_grip(OPEN, 3.0, 0.5)
	run.fx.show_wheel(taln, Vector2(2.0, 4.0), 0.5, true)
	var seen: Array = run.fx.find_children("*", "MeshInstance3D", false, false).filter(func(one: MeshInstance3D) -> bool: return one.visible and one.mesh is PlaneMesh) \
			.map(func(one: MeshInstance3D) -> Shader: return (one.material_override as ShaderMaterial).shader)
	_check("Before a run: they are the very ones he sees then", KitWarm.MARKS.all(func(shader: Shader) -> bool: return shader in seen), "%s" % [seen.map(func(shader: Shader) -> String: return shader.resource_path.get_file())])
	for i in KitWarm.SHOWN + 2:
		await process_frame
	_check("Before a run: the shapes of the HUD have gone again", warm._shapes == null and warm.get_child_count() == KitWarm.MARKS.size() and not warm.is_processing(), "%d" % warm.get_child_count())
	await _fresh()
	_check("Before a run: and they don't come a second time", (run.get_node(^"KitWarm") as KitWarm)._shapes == null, "")
