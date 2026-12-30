extends "res://tools/checks/p2_41_base.gd"
## Automated checks for the four kits on the four-kit run (P2-41, spec v1.54):
## every ability of Meteor, Plaguebringer, Earthshaper and Summoner, pressed by
## its button, what each does by itself, and what two do together. The map, the buttons all kits
## share, the pacing and the ends are in p2_41_checks.gd.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_41_kits_checks.gd
## Exit code is the number of failed checks.


func _run() -> void:
	await _fresh()
	await _check_meteor()
	await _check_plague()
	await _check_earth()
	await _check_summon()
	await _check_combos()


# --- Meteor ----------------------------------------------------------------------

func _check_meteor() -> void:
	var meteor: MeteorKit = run.meteor()
	run.take_kit(meteor)

	# A tap: a leap to where he looks.
	var to: Vector3 = OPEN + Vector3(0, 0, -7)
	_look_at(to)
	await _tap(&"right")
	var flew: bool = taln.state == KitTaln.State.AIR
	await _until_down()
	var off: float = taln.global_position.distance_to(to)
	_check("Meteor: a tap on Right leaps where he looks", flew and off < 2.5, "%.1f m off" % off)

	# Held: the whole map, and farther the longer.
	_quiet()
	var near_reach: float = meteor.reach(0.0)
	camera.yaw = 0.0
	hands.press(&"right")
	await _ticks(20)
	var on_map: bool = camera.view == KitCamera.View.MAP and meteor.aiming
	await _ticks(60)
	var far: float = meteor.aim.length()
	hands.release(&"right")
	await _ticks(3)
	var back: bool = camera.view == KitCamera.View.BEHIND
	var fast: float = taln.whole_speed()
	await _until_down()
	_check("Meteor: Right held shows the whole map, and the throw goes farther", on_map and back and far > near_reach * 2.0,
			"tap reaches %.0f m, held %.0f m, %.0f m/s" % [near_reach, far, fast])

	# What a landing does goes with the speed.
	_quiet()
	var slots: Array[int] = []
	for i in 6:
		slots.append(_put(run.walker, OPEN + Vector3(i % 3 - 1, 0, -20 - i / 3)))
	await _ticks(2)
	taln.reset_body(OPEN + Vector3(0, 0, 0))
	meteor.throw_to(OPEN + Vector3(0, 0, -20.5))
	await _until_down()
	var fell: int = slots.filter(func(slot: int) -> bool: return not swarm.is_enemy_alive(slot)).size()
	_check("Meteor: a landing takes whoever is under it, by the square of his speed",
			fell == 6 and is_equal_approx(meteor.damage_at(20.0), meteor.damage_at(10.0) * 4.0), "%d of 6 fell" % fell)

	# Off a pillar he comes faster than he went in.
	_quiet(Vector3(-12, 0, -40))
	taln.launch(Vector3(0, 3, 24))
	meteor.thrown = true
	var bounces: int = meteor.bounces
	var before: float = 0.0
	for i in 60:
		if meteor.bounces > bounces:
			break
		before = taln.speed()
		await physics_frame
	var after: float = taln.speed()
	_check("Meteor: he comes off a pillar faster than he hit it", meteor.bounces > bounces and after > before and taln.velocity.z < 0.0,
			"%.1f in, %.1f out" % [before, after])
	await _until_down()

	# The button down as he hits: he hangs there, the world slow, and leaves where he looks.
	_quiet(Vector3(-12, 0, -40))
	taln.launch(Vector3(0, 3, 24))
	meteor.thrown = true
	hands.press(&"right")
	for i in 60:
		if meteor.caught:
			break
		await physics_frame
	var slow: float = Engine.time_scale
	var hung: bool = meteor.caught
	camera.yaw = PI * 0.5
	await process_frame
	hands.release(&"right")
	await _ticks(2)
	_check("Meteor: Right held into a stone hangs there, and he leaves the way he looks",
			hung and slow < 0.1 and taln.velocity.x < -10.0 and Engine.time_scale > 0.9, "pace %.2f, then %.1v" % [slow, taln.velocity])
	await _until_down()

	# In time: pressed as he lands, he keeps his speed.
	_quiet()
	taln.reset_body(Vector3(0, 0, -20))
	meteor.throw_to(Vector3(0, 0, -40))
	while taln.state == KitTaln.State.AIR and taln.global_position.y > 1.2 or taln.velocity.y > 0.0:
		await physics_frame
	hands.press(&"right")
	await _until_down()
	var speed: float = meteor._landed_speed
	_check("Meteor: Right as he lands keeps his speed for the next throw", meteor.wound >= 0.0 and meteor.had > speed * 0.9 and meteor.chain > 0,
			"landed at %.1f, has %.1f, %d in a row" % [speed, meteor.had, meteor.chain])
	hands.release(&"right")
	await _until_down()

	# The strike, in front only.
	_quiet()
	var ahead: int = _put(run.walker, OPEN + Vector3(0, 0, -1.8))
	var behind: int = _put(run.walker, OPEN + Vector3(0, 0, 1.8))
	await _ticks(2)
	hands.press(&"left")
	await _ticks(4)
	hands.release(&"left")
	_check("Meteor: Left strikes in front of him", swarm.get_enemy_hp(ahead) < 9.0 and is_equal_approx(swarm.get_enemy_hp(behind), 9.0),
			"in front %.1f, behind %.1f" % [swarm.get_enemy_hp(ahead), swarm.get_enemy_hp(behind)])

	# The Cairn, and landing on it.
	_quiet()
	var spot: Vector3 = OPEN + Vector3(0, 0, -14)
	_look_at(spot)
	await _tap(&"q")
	await _ticks(3)
	var stands: bool = run.structures().count(&"kit_cairn") == 1
	meteor.throw_to(spot)
	await _ticks(20)
	while taln.state == KitTaln.State.AIR and taln.velocity.y < 0.0 or taln.velocity.y > 0.0:
		await physics_frame
		if taln.velocity.y < 0.0 and taln.global_position.y < 3.0:
			break
	await _ticks(20)
	_check("Meteor: Q sets a Cairn, and landing on it throws him on", stands and run.structures().count(&"kit_cairn") == 0 and taln.state == KitTaln.State.AIR,
			"%s, %.1f m up" % [KitTaln.State.keys()[taln.state], taln.global_position.y])
	await _until_down()

	# Space in the air drops him; with Shift he goes in and comes out with it.
	_quiet()
	run.combos.clear()
	var there: int = _put(run.brute, OPEN + Vector3(0, 0, -21))
	taln.launch(Vector3(0, 12, -18))
	meteor.thrown = true
	await _ticks(24)
	var over: Vector3 = taln.global_position
	swarm.move_enemy(there, Vector3(over.x, 0, over.z - 1.0) - swarm.get_enemy_position(there))
	hands.press(&"under")
	hands.press(&"space")
	hands.release(&"space")
	for i in 60:
		if taln.state == KitTaln.State.UNDER:
			break
		await physics_frame
	var under: bool = taln.state == KitTaln.State.UNDER
	await _ticks(10)
	var hp: float = swarm.get_enemy_hp(there)
	hands.release(&"under")
	await _ticks(4)
	_check("Meteor: Shift and Space in the air breach", under and run.combos.has(&"breach") and swarm.get_enemy_hp(there) < hp,
			"under %s, the brute from %.0f to %.0f" % [under, hp, swarm.get_enemy_hp(there)])
	await _until_down()

	# By itself: a stone on a crowd, only while it may.
	_quiet()
	run.take_kit(run.plague())
	for i in 8:
		_put(run.walker, OPEN + Vector3(i % 4 - 1.5, 0, -12 - i / 4))
	await _seconds(4.0)
	var kept: int = swarm.get_alive_count()
	meteor.auto_on = true
	meteor._auto_left = 0.0
	await _seconds(4.0)
	_check("Meteor by itself: a stone falls on a crowd, and not while it is off", kept == 8 and swarm.get_alive_count() < 8,
			"%d, then %d of 8" % [kept, swarm.get_alive_count()])


# --- Plaguebringer ---------------------------------------------------------------

func _aim_at_body(slot: int) -> void:
	_look_at(swarm.get_enemy_position(slot) + Vector3(0, 0.75, 0))


func _check_plague() -> void:
	var plague: PlagueKit = run.plague()
	_quiet()
	run.take_kit(plague)

	var brute: int = _put(run.brute, OPEN + Vector3(0, 0, -16))
	await _ticks(3)
	_aim_at_body(brute)
	hands.press(&"left")
	await _ticks(3)
	hands.release(&"left")
	await _ticks(12)
	_check("Plaguebringer: Left shoots a thorn, and the body falls ill", swarm.get_enemy_hp(brute) < 95.0 and swarm.is_enemy_infected(brute),
			"%.1f of 95, ill %s" % [swarm.get_enemy_hp(brute), swarm.is_enemy_infected(brute)])

	# In the eye it kills.
	_quiet()
	var walker: int = _put(run.walker, OPEN + Vector3(0, 0, -16))
	await _seconds(0.5)
	_look_at(swarm.get_enemy_eye(walker))
	hands.press(&"left")
	await _ticks(3)
	hands.release(&"left")
	await _ticks(12)
	_check("Plaguebringer: a thorn in the eye kills", not swarm.is_enemy_alive(walker) and plague.eyes > 0, "%d eyes" % plague.eyes)

	# The sight: close, slower, and a full thorn goes through all of them.
	_quiet()
	var row: Array[int] = []
	for i in 5:
		row.append(_put(run.brute, OPEN + Vector3(0, 0, -30 - i * 4)))
	await _ticks(3)
	_look_at(OPEN + Vector3(0, 1.0, -46))
	hands.press(&"right")
	await _seconds(0.3)
	var close: bool = camera.sighted and camera.view_camera().fov < 30.0 and taln.pace < 0.9
	var loose: float = plague.drawn
	await _seconds(0.8)
	hands.press(&"left")
	await _ticks(3)
	hands.release(&"left")
	await _ticks(20)
	var through: int = row.filter(func(slot: int) -> bool: return swarm.get_enemy_hp(slot) < 95.0).size()
	hands.release(&"right")
	await _seconds(0.4)
	_check("Plaguebringer: Right held is the sight, and a drawn thorn goes through a row", close and loose < 1.0 and through == 5 and not camera.sighted,
			"%d of 5" % through)

	# From one end of the road to the other.
	_quiet(Vector3(-20, 0, -12))
	var far: int = _put(run.walker, Vector3(-20, 0, -124))
	await _ticks(3)
	_look_at(swarm.get_enemy_eye(far))
	await _tap(&"left")
	await _seconds(1.5)
	_check("Plaguebringer: a thorn reaches from the Well to far up the road", not swarm.is_enemy_alive(far), "112 m")

	# Spores, and Burst.
	_quiet()
	var crowd: Array[int] = []
	for i in 8:
		crowd.append(_put(run.walker, OPEN + Vector3(i % 4 - 1.5, 0, -14 - i / 4)))
	await _ticks(3)
	_look_at(OPEN + Vector3(0, 0, -14.5))
	await _tap(&"q")
	await _seconds(2.0)
	var ill: int = crowd.filter(func(slot: int) -> bool: return swarm.is_enemy_infected(slot)).size()
	_check("Plaguebringer: Q throws spores, and whoever stands there falls ill", ill >= 6, "%d of 8" % ill)
	await _tap(&"e")
	await _seconds(2.0)
	var alive: int = crowd.filter(func(slot: int) -> bool: return swarm.is_enemy_alive(slot)).size()
	_check("Plaguebringer: E bursts everyone who is ill", alive <= 8 - ill, "%d left" % alive)

	# An eye on an outpost.
	_quiet(Vector3(-17, 0, -70))
	var outpost: KitFoeStone = run._outpost_on(0)
	outpost.open_an_eye(0, 5.0)
	var full: float = outpost.hp
	_look_at(outpost.eye_at(0))
	await _tap(&"left")
	await _ticks(20)
	var eye: float = full - outpost.hp
	await _seconds(0.5)
	outpost.shut_eye(0, 0.0)
	full = outpost.hp
	_look_at(outpost.global_position + Vector3(0, 2.0, 1.5))
	await _tap(&"left")
	await _ticks(20)
	var side: float = full - outpost.hp
	_check("Plaguebringer: an outpost's open eye counts for more", eye > side * 2.0 and side > 0.0, "eye %.0f, stone %.0f" % [eye, side])

	# The leap leaves a husk that they crowd, and it bursts.
	_quiet()
	plague._husk_left = 0.0
	var round_him: Array[int] = []
	for i in 6:
		round_him.append(_put(run.walker, OPEN + Vector3(cos(i) * 2.5, 0, sin(i) * 2.5)))
	await _ticks(2)
	hands.press(&"space")
	hands.release(&"space")
	await _ticks(6)
	var husk: bool = run.structures().count(&"kit_husk") == 1
	await _seconds(4.0)
	ill = round_him.filter(func(slot: int) -> bool: return swarm.is_enemy_alive(slot) and swarm.is_enemy_infected(slot)).size()
	_check("Plaguebringer: Space leaves a husk that makes them ill", husk and ill > 3, "%d of 6" % ill)

	# By itself.
	_quiet()
	run.take_kit(run.meteor())
	brute = _put(run.brute, OPEN + Vector3(0, 0, -14))
	plague.auto_on = true
	await _seconds(4.0)
	_check("Plaguebringer by itself: thorns at whoever is near", swarm.get_enemy_hp(brute) < 95.0, "%.1f of 95" % swarm.get_enemy_hp(brute))


# --- Earthshaper -----------------------------------------------------------------

func _check_earth() -> void:
	var earth: EarthKit = run.earth()
	_quiet()
	run.take_kit(earth)
	earth.stone = 40.0

	var ahead: int = _put(run.walker, OPEN + Vector3(0, 0, -5))
	var aside: int = _put(run.walker, OPEN + Vector3(4, 0, -5))
	await _ticks(2)
	hands.press(&"left")
	await _ticks(4)
	hands.release(&"left")
	_check("Earthshaper: Left sends spikes out in a row", swarm.get_enemy_hp(ahead) < 9.0 and swarm.get_enemy_hp(aside) >= 9.0, "%.1f and %.1f" % [
			swarm.get_enemy_hp(ahead), swarm.get_enemy_hp(aside)])

	# A tap: a wall across, for stone.
	_quiet()
	earth.stone = 40.0
	_look_at(OPEN + Vector3(0, 0, -8))
	await _tap(&"right")
	await _ticks(4)
	var tapped: int = earth.walls[0].blocks.size() if not earth.walls.is_empty() else 0
	_check("Earthshaper: a tap on Right raises a wall for stone", tapped == 5 and absf(earth.stone - 35.0) < 0.5, "%d blocks, %.1f stone" % [tapped, earth.stone])

	# On that wall again: whole, and then worn by two blocks' worth (P2-93).
	var hud: KitHud = run.get_node(^"KitHud")
	await _tap(&"right")
	await _ticks(2)
	_check("Earthshaper: a tap on a wall of his that is whole says so and costs nothing", hud._line.text == KitText.WALL_WHOLE and earth.walls.size() == 1
			and absf(earth.stone - 35.0) < 0.5 and earth.hint_text().is_empty(), "'%s', %.1f stone" % [hud._line.text, earth.stone])
	for i in 4:
		(earth.walls[0].blocks[i] as KitBlock).hp *= 0.5
	earth.walls[0].is_auto = true
	var told: String = earth.hint_text()
	await _tap(&"right")
	await _ticks(2)
	_check("Earthshaper: a worn one is mended for what it is short of, and is his", told == KitText.MEND % 2 and earth.walls.size() == 1
			and earth.walls[0].worn().is_empty() and not earth.walls[0].is_auto and absf(earth.stone - 33.0) < 0.5,
			"'%s', %d worn, %.1f stone" % [told, earth.walls[0].worn().size(), earth.stone])
	(earth.walls[0].blocks[2] as KitBlock).hp = 10.0
	(earth.walls[0].blocks[1] as KitBlock).hp = 40.0
	earth.stone = 0.9
	await _tap(&"right")
	await _ticks(2)
	_check("Earthshaper: with little stone the worst of it comes first", earth.walls[0].worn().size() == 1 and earth.walls[0].blocks[2].hp >= earth.walls[0].blocks[2].max_hp,
			"%d worn, %.1f stone" % [earth.walls[0].worn().size(), earth.stone])
	(earth.walls[0].blocks[1] as KitBlock).hp = earth.walls[0].blocks[1].max_hp
	earth.stone = 35.0

	# He pushes it, and it crushes whoever is caught.
	var before_wall: Array[int] = []
	for i in 4:
		before_wall.append(_put(run.walker, OPEN + Vector3(i - 1.5, 0, -14)))
	await _ticks(2)
	taln.reset_body(OPEN + Vector3(0, 0, -5))
	_look_at(OPEN + Vector3(0, 0, -20))
	var from: Vector3 = earth.walls[0].middle()
	await _tap(&"e")
	await _seconds(0.8)
	var went: float = earth.walls[0].middle().distance_to(from) if not earth.walls.is_empty() else 0.0
	var moved: bool = before_wall.all(func(slot: int) -> bool:
		return not swarm.is_enemy_alive(slot) or swarm.get_enemy_position(slot).z < OPEN.z - 17.0)
	_check("Earthshaper: E pushes it, and it takes them along", went > 8.0 and moved, "%.1f m" % went)

	# Held and drawn: a longer one.
	_quiet()
	earth.stone = 40.0
	_look_at(OPEN + Vector3(-7, 0, -9))
	hands.press(&"right")
	await _ticks(3)
	_look_at(OPEN + Vector3(7, 0, -9))
	await _ticks(3)
	hands.release(&"right")
	await _ticks(3)
	var drawn: int = earth.walls[0].blocks.size() if not earth.walls.is_empty() else 0
	_check("Earthshaper: Right held draws a longer wall", drawn > 7, "%d blocks" % drawn)

	# They don't come through it.
	var slow: int = _put(run.walker, OPEN + Vector3(0, 0, -14), false)
	await _seconds(2.0)
	_check("Earthshaper: a wall holds them up", swarm.get_enemy_position(slow).z < OPEN.z - 9.0 or earth.walls[0].blocks.size() < drawn,
			"at %.1v" % swarm.get_enemy_position(slow))

	# Every kind of tower, by its seam.
	for kind: StringName in [&"thrower", &"hammer", &"bell"]:
		var seam: KitSeam
		for one: KitSeam in run.get_node(^"Seams").get_children():
			if one.kind == kind and one.is_open() and absf(one.global_position.x) > 10.0:
				seam = one
				break
		_quiet(seam.global_position + Vector3(0, 0, 7))
		earth.stone = 60.0
		_look_at(seam.global_position)
		await _tap(&"q")
		await _ticks(3)
		var up: bool = not seam.is_open() and (seam.tower as KitTower).sort == kind
		var foes: Array[int] = []
		var from_it: Vector3 = Vector3(0, 0, -14.0 if kind == &"thrower" else (-3.4 if kind == &"hammer" else -8.0))
		for i in 5:
			foes.append(_put(run.walker, seam.global_position + from_it + Vector3(i * 0.8 - 1.6, 0, 0), kind != &"bell"))
		await _seconds(1.5 if kind == &"bell" else 6.0)
		# A bell slows them; the others hurt.
		var touched: int = foes.filter(func(slot: int) -> bool:
			return not swarm.is_enemy_alive(slot) or swarm.get_enemy_hp(slot) < 9.0 \
					or kind == &"bell" and swarm.get_enemy_velocity(slot).length() < run.walker.speed_min * 0.7).size()
		_check("Earthshaper: Q raises the %s on its seam, and it works" % kind, up and touched > 1, "%d of 5 struck" % touched)

	# One gets up and walks.
	var tower: KitTower = run.structures().of_kind(&"kit_tower")[0]
	var was: Vector3 = tower.global_position
	taln.reset_body(run.open_near(was + Vector3(0, 0, 6)))
	_look_at(was)
	hands.press(&"r")
	await _ticks(3)
	_look_at(was + Vector3(0, 0, 14))
	await _ticks(2)
	hands.release(&"r")
	await _seconds(3.0)
	_check("Earthshaper: R held gets a tower up, and it walks there", tower.global_position.z > was.z + 7.0, "%.1f m" % tower.global_position.distance_to(was))
	taln.reset_body(run.open_near(tower.global_position + Vector3(0, 0, 9)))
	_look_at(taln.global_position + Vector3(0, 0, 20))
	await _ticks(2)
	tower.crumble(true)
	await _ticks(2)
	var screen: KitHud = run.get_node(^"KitHud")
	_check("Earthshaper: he is told on which side they broke it, and the small map crosses it out",
			screen._line.text == KitText.TOWER_FELL % KitText.FROM_HIM[&"behind"] and screen._map._broken.size() == 1, screen._line.text)

	# What they break of his gets up.
	_quiet()
	earth.stone = 40.0
	_look_at(OPEN + Vector3(0, 0, -8))
	await _tap(&"right")
	await _ticks(3)
	(earth.walls[0].blocks[0] as KitBlock).take_damage(9999.0)
	await _ticks(3)
	_check("Earthshaper: a stone they break gets up and fights", run.structures().count(&"kit_warden") == 1, "%d" % run.structures().count(&"kit_warden"))

	# By itself: at his back or before the Well, never where he looks.
	_quiet(Vector3(-15, 0, -60))
	run.take_kit(run.meteor())
	earth.stone = 60.0
	earth.auto_on = true
	earth._auto_left = 0.0
	for i in 8:
		_put(run.walker, Vector3(-19 + i, 0, -72))
	await _seconds(2.0)
	var looked: int = earth.walls.size()
	camera.yaw = PI
	await _seconds(2.0)
	_check("Earthshaper by itself: a wall at his back, never where he looks", looked == 0 and earth.walls.size() == 1, "%d, then %d" % [looked, earth.walls.size()])


# --- Summoner --------------------------------------------------------------------

func _check_summon() -> void:
	var summon: SummonKit = run.summon()
	_quiet()
	run.take_kit(summon)
	summon.motes = 40.0
	for i in 4:
		await _tap(&"q")
		await _ticks(2)
	var kinds: Dictionary[StringName, bool] = {}
	for unit in summon.army():
		kinds[unit.sort] = true
	_check("Summoner: Q raises whoever there is least of, for motes", summon.army().size() >= 4 and kinds.size() >= 3 and summon.motes < 25.0,
			"%d of %s, %.0f motes left" % [summon.army().size(), kinds.keys(), summon.motes])

	# A tap: they go there.
	var to: Vector3 = OPEN + Vector3(0, 0, -18)
	_look_at(to)
	await _tap(&"right")
	await _seconds(5.0)
	var late: int = summon.army().filter(func(u: KitUnit) -> bool: return u.global_position.distance_to(to) > 9.0).size()
	_check("Summoner: a tap on Right sends them where he looks", late == 0 and not summon.army().is_empty(), "%d late" % late)

	# Whoever stands at the Well stays there when he sends the others off (P2-158).
	var before: Vector3 = run.well_at() + Vector3(0.0, 0.0, -9.0)
	var stood: Array[KitUnit] = summon.army()
	summon.send(before, before, true)
	var all_there: bool = stood.all(summon.is_at_well)
	var newest: KitUnit = summon._stand(&"hound", OPEN)
	await _ticks(2)
	var went: int = summon.send(to, to, true)
	_check("Summoner: those at the Well stay when he sends the others off", all_there and went == 1 and stood.all(summon.is_at_well) and newest.post.distance_to(to) < 3.0,
			"%s, %d went, %.0f m" % [all_there, went, newest.post.distance_to(to)])
	went = summon.send(before, before, true)
	_check("Summoner: all of them go to the Well", went == stood.size() + 1, "%d" % went)
	went = summon.send(to, to, true)
	_check("Summoner: with nobody anywhere else those go", went == stood.size() + 1 and not stood.any(summon.is_at_well), "%d" % went)
	run.lose_unit(newest)
	await _ticks(2)

	# Held: they stand in a line.
	_look_at(OPEN + Vector3(-7, 0, -12))
	hands.press(&"right")
	await _ticks(3)
	_look_at(OPEN + Vector3(7, 0, -12))
	await _ticks(3)
	hands.release(&"right")
	await _seconds(4.0)
	var wide: float = 0.0
	for unit in summon.army():
		for other in summon.army():
			if unit.def.row == other.def.row:
				wide = maxf(wide, absf(unit.global_position.x - other.global_position.x))
	_check("Summoner: Right held puts them in a line", wide > 3.0, "%.1f m wide" % wide)

	await _tap(&"r")
	await _seconds(4.0)
	late = summon.army().filter(func(u: KitUnit) -> bool: return u.global_position.distance_to(taln.global_position) > 11.0).size()
	_check("Summoner: R calls them back", late == 0, "%d late" % late)

	# The bolt says whom.
	var brute: int = _put(run.brute, OPEN + Vector3(0, 0, -15))
	await _ticks(3)
	_aim_at_body(brute)
	await _tap(&"left")
	await _ticks(2)
	var marked: bool = summon.marked == brute
	var hp: float = swarm.get_enemy_hp(brute)
	await _seconds(4.0)
	_check("Summoner: Left hits, and they go for whoever he hit", marked and (not swarm.is_enemy_alive(brute) or swarm.get_enemy_hp(brute) < hp - 10.0),
			"marked %s, %.0f to %.0f" % [marked, hp, swarm.get_enemy_hp(brute)])

	# Four or more bind.
	_quiet()
	summon.motes = 40.0
	summon.raise(&"hound")
	for i in 4:
		summon.raise(summon.scarcest())
	await _ticks(3)
	var many: int = summon.army().size()
	var places: float = summon.taken()
	await _tap(&"e")
	await _ticks(3)
	var giants: int = summon.count(&"giant")
	_check("Summoner: a giant takes up what those in it did, a hound a third (P2-93)", absf(summon.taken() - places) < 0.01 and many > ceili(places - 0.01)
			and summon.count_text().contains(" %d of %d" % [ceili(places - 0.01), summon.room()]), "%d of them on %.1f places, '%s'" % [many, places, summon.count_text()])
	_check("Summoner: E binds them into a giant", many >= 4 and giants == 1 and summon.army().size() == 1, "%d into %d" % [many, giants])
	var giant: KitUnit = summon.army()[0]
	giant.take_damage(giant.hp * 0.4)
	giant.lifetime_left = 0.05
	await _ticks(8)
	_check("Summoner: when its time is up they stand apart again", summon.count(&"giant") == 0 and summon.army().size() == many, "%d" % summon.army().size())

	# Seven places and two hounds of a pack: the third one can be woken, a whole pack has no room.
	_quiet()
	for i in summon.room() - 1:
		summon._stand(&"shield", OPEN + Vector3(i * 1.5, 0, -6))
	for i in 2:
		summon._stand(&"hound", OPEN + Vector3(i * 1.5, 0, -3))
	summon._fallen.append({"sort": &"hound", "at": OPEN, "left": 5.0})
	summon._fallen.append({"sort": &"shield", "at": OPEN + Vector3(20, 0, 0), "left": 5.0})
	summon.motes = 40.0
	await _ticks(2)
	_check("Summoner: a fallen hound has room beside the two left of its pack, a shield doesn't (P2-93)", not summon.fallen_near(OPEN, 2.0).is_empty()
			and summon.fallen_near(OPEN + Vector3(20, 0, 0), 2.0).is_empty() and not summon.raise(&"hound")
			and summon.count_text().contains(" %d of %d" % [summon.room(), summon.room()]), summon.count_text())
	summon._fallen.clear()

	# In two lots, each of them enough: those near him.
	_quiet()
	for i in 4:
		summon._stand(&"hound", OPEN + Vector3(i * 1.5, 0, -3))
		summon._stand(&"hound", OPEN + Vector3(i * 1.5, 0, -34))
	await _ticks(3)
	await _tap(&"e")
	await _ticks(3)
	var bound: Array[KitUnit] = summon.army().filter(func(u: KitUnit) -> bool: return u.sort == &"giant")
	_check("Summoner: in two lots far apart, E binds the one near him", bound.size() == 1 and summon.army().size() == 5 and bound[0].global_position.distance_to(OPEN) < 15.0, "%d left" % summon.army().size())

	# Bulls charge along the line.
	_quiet()
	var bull: KitUnit = summon._stand(&"bull", OPEN)
	await _ticks(2)
	for i in 4:
		_put(run.walker, OPEN + Vector3(0, 0, -10 - i * 2.5))
	await _ticks(2)
	summon.send(OPEN + Vector3(0, 0, -4), OPEN + Vector3(0, 0, -22))
	await _seconds(4.0)
	_check("Summoner: a line sends a bull charging along it", bull.global_position.z < OPEN.z - 15.0 and swarm.get_alive_count() < 3,
			"%.1f m, %d of 4 left" % [OPEN.z - bull.global_position.z, swarm.get_alive_count()])

	# By itself: it raises them, shields and slings at the Well.
	_quiet()
	run.take_kit(run.meteor())
	summon.motes = 40.0
	summon.auto_on = true
	await _seconds(6.0)
	var at_well: int = summon.army().filter(func(u: KitUnit) -> bool: return u.guards_well).size()
	_check("Summoner by itself: it raises an army, shields and slings at the Well", at_well >= 2 and summon.army().size() > at_well,
			"%d at the Well of %d" % [at_well, summon.army().size()])
	_check("Summoner by itself: it leaves him places to fill", summon.taken() <= summon.tuning.auto_room and summon.tuning.auto_room < summon.room()
			and summon.motes >= 5.0, "%.0f of %d taken, %.0f motes left" % [summon.taken(), summon.room(), summon.motes])


# --- two kits at once ------------------------------------------------------------

func _check_combos() -> void:
	await _fresh(&"meteor", true)
	var meteor: MeteorKit = run.meteor()
	var earth: EarthKit = run.earth()
	var plague: PlagueKit = run.plague()
	var summon: SummonKit = run.summon()
	run.combos.clear()

	# Off his own wall: the wall goes the other way.
	earth.stone = 60.0
	earth.raise_wall(earth.across(OPEN + Vector3(0, 0, -10), 0.0, 5))
	await _ticks(3)
	taln.launch(Vector3(0, 3, -24))
	meteor.thrown = true
	await _seconds(0.6)
	var bank: bool = run.combos.has(&"bank") and taln.velocity.z > 0.0
	await _until_down()
	_check("Together: Bank shot", bank and earth.walls[0].middle().z < OPEN.z - 12.0, "")

	_quiet()
	var ill: Array[int] = []
	for i in 6:
		ill.append(_put(run.walker, OPEN + Vector3(i % 3 - 1, 0, -16 - i / 3)))
	await _ticks(2)
	for slot: int in ill:
		swarm.infect_enemy(slot, -1)
	meteor.throw_to(OPEN + Vector3(0, 0, -16.5))
	await _until_down()
	await _seconds(1.0)
	_check("Together: Splash", run.combos.has(&"splash") and swarm.get_alive_count() == 0, "%d left" % swarm.get_alive_count())

	_quiet()
	run.take_kit(plague)
	var target: int = _put(run.brute, OPEN + Vector3(0, 0, -30))
	taln.launch(Vector3(0, 14, -4))
	meteor.thrown = true
	await _ticks(6)
	hands.press(&"right")
	await _ticks(4)
	var slowed: float = Engine.time_scale
	_look_at(swarm.get_enemy_position(target) + Vector3.UP)
	hands.press(&"left")
	await _ticks(3)
	hands.release(&"left")
	hands.release(&"right")
	await _until_down()
	_check("Together: Falling shot", run.combos.has(&"falling") and slowed < 0.5 and Engine.time_scale > 0.9, "pace %.2f" % slowed)

	_quiet()
	run.take_kit(meteor)
	var bull: KitUnit = summon._stand(&"bull", OPEN + Vector3(0, 0, -14))
	bull.order(bull.global_position, 0.0)
	await _ticks(3)
	camera.yaw = 0.0
	meteor.throw_to(bull.global_position)
	await _ticks(10)
	for i in 120:
		if run.combos.has(&"spring"):
			break
		await physics_frame
	await _ticks(3)
	_check("Together: Springboard", run.combos.has(&"spring") and taln.state == KitTaln.State.AIR and taln.velocity.z < -10.0, "%.0v" % taln.velocity)
	await _until_down()

	_quiet()
	for i in 3:
		summon._stand(&"hound", OPEN + Vector3(i - 1, 0, 1))
	_put(run.walker, OPEN + Vector3(0, 0, -22))
	await _ticks(5)
	meteor.throw_to(OPEN + Vector3(0, 0, -20))
	await _until_down()
	await _seconds(2.5)
	_check("Together: Pack", run.combos.has(&"pack"), "")

	# A tower with spores on it, and slings by a wall.
	var seam: KitSeam = run.seam_near(Vector3(-13, 0, -20), 2.0)
	_quiet(seam.global_position + Vector3(0, 0, 8))
	earth.stone = 60.0
	var tower: KitTower = earth.raise_tower(seam)
	await _seconds(0.6)
	plague.throw_spores(seam.global_position)
	await _seconds(2.0)
	for i in 5:
		_put(run.walker, seam.global_position + Vector3(i - 2, 0, -14))
	await _seconds(5.0)
	_check("Together: Foul stones", run.combos.has(&"foul"), "%.0f s left" % tower.foul_left)

	taln.reset_body(seam.global_position + Vector3.UP * (tower.def.height + 0.1))
	run.take_kit(plague)
	hands.press(&"right")
	await _seconds(1.2)
	hands.release(&"right")
	_check("Together: Perch", run.combos.has(&"perch"), "%.1f m up" % taln.global_position.y)

	_quiet()
	var sick: int = _put(run.brute, OPEN + Vector3(0, 0, -6))
	swarm.infect_enemy(sick, -1)
	_put(run.brute, OPEN + Vector3(0, 0, -14))
	for i in 3:
		summon._stand(&"hound", OPEN + Vector3(i - 1, 0, -3))
	await _seconds(6.0)
	_check("Together: Carriers", run.combos.has(&"carry"), "")

	_quiet()
	summon._stand(&"lantern", OPEN + Vector3(3, 0, -13)).order(OPEN + Vector3(3, 0, -13), 0.0)
	var body: int = _put(run.walker, OPEN + Vector3(0, 0, -15))
	await _seconds(0.6)
	_look_at(swarm.get_enemy_position(body) + Vector3(0, 0.7, 0))
	await _tap(&"left")
	await _seconds(0.4)
	_check("Together: In the light", run.combos.has(&"lit") and not swarm.is_enemy_alive(body), "")

	_quiet()
	earth.stone = 60.0
	earth.raise_wall(earth.across(OPEN + Vector3(0, 0, -4), 0.0, 5))
	var sling: KitUnit = summon._stand(&"sling", OPEN + Vector3(0, 0, -2))
	sling.order(sling.global_position, 0.0)
	_put(run.brute, OPEN + Vector3(0, 0, -34))
	await _seconds(4.0)
	_check("Together: Rampart", run.combos.has(&"rampart"), "")

	_quiet()
	await _ticks(3)
	earth.stone = 60.0
	earth.raise_wall(earth.across(OPEN + Vector3(0, 0, -4), 0.0, 5))
	var block: KitBlock = earth.walls[0].blocks[2]
	block.take_damage(40.0)
	var worn: float = block.hp
	summon._stand(&"lantern", OPEN + Vector3(0, 0, -2))
	await _seconds(3.0)
	_check("Together: Mason", run.combos.has(&"mason") and block.hp > worn, "%.0f to %.0f" % [worn, block.hp])
	# Breach is in the kits' suite, by its buttons.
	run.combos[&"breach"] = 1
	_check("Together: every one the screen names can be done", run.combos.size() == KitText.COMBOS.size(), "%d of %d" % [run.combos.size(), KitText.COMBOS.size()])
