extends "res://tools/checks/p2_41_base.gd"
## P2-180 checks: what each thing he put points into has done (spec v2.91). That a blow is
## put down to the one thing that made it and to nothing else, sickness and mending as well,
## where the numbers go after a run, that they are kept, and the screens that show them.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_180_checks.gd

const HIGHEST := 720.0

var menu: KitMenu


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await _check_meteor()
	await _check_plague()
	await _check_earth()
	await _check_summon()
	_check_words()
	await _check_chapter()
	await _check_final()
	await _check_cycle()
	await _check_trying()
	print("\nMANUAL  How the three numbers look on an end screen, and what each has done in the trees.")


## Free play with all four, and this way.
func _with(kit: StringName, way: StringName = &"") -> void:
	scene = RUN
	await _fresh(kit, true)
	for one in run.kits:
		one.knack = &""
		one.ways.clear()
	if way != &"":
		run.kit(kit).ways.append(way)
	_quiet()
	await _ticks(2)
	run.worth.reset()


func _ring(at: Vector3, off: float, many: int = 8) -> void:
	for i in many:
		_put(run.walker, at + Vector3.BACK.rotated(Vector3.UP, i * TAU / many) * off)


func _only(id: StringName) -> bool:
	return run.worth.many.keys() == [id] and run.worth.many[id] > 0


func _land(speed: float, at: Vector3 = OPEN) -> void:
	taln.global_position = at + Vector3.UP * 4.0
	taln.launch(Vector3.DOWN * speed)
	run.meteor().thrown = true
	for i in 60:
		await physics_frame
		if taln.state == KitTaln.State.GROUND:
			return


func _check_meteor() -> void:
	await _with(&"meteor")
	_ring(OPEN, 2.0)
	await _ticks(2)
	await _land(40.0)
	await _ticks(3)
	_check("A plain landing is nobody's doing but his", run.worth.many.is_empty() and swarm.get_alive_count() < 8, "%s, %d left" % [run.worth.many, swarm.get_alive_count()])
	# Wider: only who stands where he wouldn't have reached.
	var meteor: MeteorKit = run.meteor()
	var plain: float = meteor.radius_at(30.0)
	KitTree.more(meteor, KitTree.WIDE, true)
	_quiet()
	await _ticks(2)
	_ring(OPEN, plain * 0.5, 6)
	_ring(OPEN, plain * 1.12, 5)
	await _ticks(2)
	swarm.set_process_mode(Node.PROCESS_MODE_INHERIT)
	await _land(30.0)
	await _ticks(3)
	_check("Wider: only those farther off than he would have reached", run.worth.many.get(&"meteor.wide", 0) in range(3, 6) and run.worth.many.size() == 1, "%s, %d left" % [run.worth.many, swarm.get_alive_count()])
	# Harder: only who would have stood.
	meteor.plain()
	meteor.step = 2
	run.worth.harder(meteor, 2)
	var with: float = meteor.power()
	var without: float = meteor.power() - run.tuning.step_power * 2
	for hp: float in [without * 0.9, (with + without) * 0.5, with * 1.1]:
		var slot: int = _put(run.walker, OPEN + Vector3(6.0, 0.0, 0.0))
		swarm.strike(slot, swarm.get_enemy_hp(slot) - hp, Damage.Type.KINETIC, Vector3.ZERO)
		run.worth.reset()
		meteor.swarm.strike(slot, 1.0 * with, Damage.Type.KINETIC, Vector3.ZERO)
		_check("Harder: %s" % ("who would have fallen anyway doesn't count" if hp < without else "who stands doesn't count" if hp > with else "who falls only for that counts"),
				run.worth.many.get(&"meteor.harder", 0) == int(hp > without and hp < with), "%.2f left, %s" % [hp, run.worth.many])
	await _with(&"meteor", KitKnack.TWICE)
	meteor = run.meteor()
	var at := OPEN + Vector3(0.0, 0.0, -14.0)
	meteor.set_cairn(at)
	for id: StringName in [&"meteor.cairn", &"meteor.twice"]:
		run.worth.reset()
		_ring(at, 3.4, 5)
		await _ticks(3)
		taln.velocity = Vector3.DOWN * 40.0
		meteor._shatter()
		_check("A Cairn, and the second time it bursts is put down to Twice" if id == &"meteor.twice" else "A Cairn that bursts", _only(id), "%s, %d left" % [run.worth.many, swarm.get_alive_count()])
	await _with(&"meteor", KitKnack.STAR)
	for i in 24:
		swarm.spawn(run.walker, OPEN + Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.0) * 7.0, 1.0, 1.0)
	await _ticks(3)
	await _land(KitKnack.tuning.star_from + 6.0)
	await _seconds(2.5)
	_check("Falling stars, though they come down later", _only(&"meteor.star"), "%s" % run.worth.many)
	await _with(&"meteor", KitKnack.AHEAD)
	_put(run.walker, OPEN + Vector3(0.0, 0.0, -5.0))
	await _ticks(1)
	swarm.set_process_mode(Node.PROCESS_MODE_INHERIT)
	run.meteor()._go_ahead(OPEN, Vector3.FORWARD, 60.0)
	_check("Straight on", run.worth.many.keys().all(func(id: StringName) -> bool: return id == &"meteor.ahead") and run.worth.doing == &"", "%s" % run.worth.many)


func _check_plague() -> void:
	await _with(&"plague")
	var plague: PlagueKit = run.plague()
	var at := OPEN + Vector3(0.0, 0.0, -12.0)
	for i in 5:
		swarm.infect_enemy(_put(run.walker, at + Vector3(i * 1.0, 0.0, 0.0)), 1)
	await _ticks(1)
	plague.burst_all(at, 20.0)
	await _seconds(0.6)
	_check("Burst: everyone in its chain", _only(&"plague.burst") and run.worth.many[&"plague.burst"] >= 4, "%s" % run.worth.many)
	_quiet()
	await _ticks(2)
	run.worth.reset()
	var ill: int = _put(run.walker, at)
	swarm.infect_enemy(ill, 1)
	await _ticks(1)
	plague._pierce(ill, true, at + Vector3.UP * 1.5, Vector3.FORWARD, {"full": true, "auto": false, "from": OPEN})
	await _ticks(3)
	_check("A thorn that bursts somebody isn't Burst's", run.worth.many.is_empty(), "%s" % run.worth.many)
	plague.ways = [KitKnack.OUTBREAK] as Array[StringName]
	_quiet()
	await _ticks(2)
	run.worth.reset()
	for i in 6:
		_put(run.walker, at + Vector3(i * 1.6, 0.0, 0.0))
	swarm.infect_enemy(swarm.find_nearest_index(at, 1.0), 1)
	await _ticks(1)
	plague.burst_all(at, 20.0)
	await _seconds(3.0)
	_check("Outbreak: those who only fell ill from it, Burst has the first", run.worth.many.get(&"plague.burst", 0) >= 1 and run.worth.many.get(&"plague.outbreak", 0) >= 2, "%s" % run.worth.many)
	await _with(&"plague")
	plague = run.plague()
	_put(run.walker, at)
	_put(run.walker, at + Vector3(1.5, 0.0, 0.0))
	plague._cloud(at, 4.0, 1.0)
	await _seconds(0.8)
	_check("Spores: each of them once, as sick", _only(&"plague.spores") and run.worth.many[&"plague.spores"] == 2, "%s" % run.worth.many)
	await _with(&"plague", KitKnack.GAZE)
	var one: int = _put(run.walker, at)
	_put(run.walker, at + Vector3(3.0, 0.0, 0.0))
	await _ticks(2)
	run.plague()._pierce(one, true, at + Vector3.UP * 1.5, Vector3.FORWARD, {"full": true, "auto": false, "from": OPEN})
	_check("In the eye: who saw it", run.worth.many.get(&"plague.gaze", 0) >= 1, "%s" % run.worth.many)


func _check_earth() -> void:
	await _with(&"earth", KitKnack.BACK)
	var earth: EarthKit = run.earth()
	earth.stone = 40.0
	var wall: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -4.0), 0.0, 3))
	await _ticks(6)
	run.worth.reset()
	wall.push(Vector3.FORWARD, earth.tuning.push_speed, 12.0)
	for i in 5:
		swarm.spawn(run.walker, OPEN + Vector3(i - 2.0, 0.0, -8.0), 0.1, 1.0)
	while wall.is_going():
		await physics_frame
	_check("A wall he pushes", _only(&"earth.push"), "%s" % run.worth.many)
	run.worth.reset()
	var back: Vector3 = wall.middle() + Vector3(0.0, 0.0, 5.0)
	for i in 5:
		swarm.spawn(run.walker, back + Vector3(i - 2.0, 0.0, 0.0), 0.1, 1.0)
	await _seconds(2.0)
	_check("And on its way back", _only(KitTree.key(&"earth", KitKnack.BACK)), "%s" % run.worth.many)
	await _with(&"earth", KitKnack.RUBBLE)
	earth = run.earth()
	earth.stone = 40.0
	wall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -6.0), 0.0, 1))
	await _ticks(6)
	run.worth.reset()
	_put(run.walker, OPEN + Vector3(0.0, 0.0, -7.8))
	await _ticks(2)
	wall.blocks[0].take_damage(9999.0)
	await _ticks(3)
	_check("Loose stone", _only(&"earth.rubble"), "%s" % run.worth.many)


func _check_summon() -> void:
	await _with(&"summon", KitKnack.LAST)
	var army: SummonKit = run.summon()
	army.motes = 40.0
	army.raise(&"shield")
	await _ticks(3)
	var unit: KitUnit = army.army()[0]
	_put(run.walker, unit.global_position + Vector3(1.6, 0.0, 0.0))
	unit.take_damage(9999.0)
	await _ticks(3)
	_check("Last blow", _only(&"summon.last"), "%s" % run.worth.many)
	for sort: StringName in [&"hound", &"sling"]:
		await _with(&"summon")
		army = run.summon()
		army._stand(sort, OPEN + Vector3(2.0, 0.0, -2.0))
		for i in 6:
			swarm.spawn(run.walker, OPEN + Vector3(i - 3.0, 0.0, -11.0), 0.1, 1.0)
		for i in 600:
			await physics_frame
			if not run.worth.many.is_empty():
				break
		_check("A %s's own, wherever his stone comes down" % sort if sort == &"sling" else "A %s's own" % sort, _only(KitTree.key(&"summon", sort)), "%s" % run.worth.many)
	await _with(&"summon", KitKnack.SICK)
	army = run.summon()
	var slot: int = _put(run.brute, OPEN + Vector3(0.0, 0.0, -12.0))
	await _ticks(2)
	_look_at(swarm.get_enemy_position(slot) + Vector3.UP * 0.8)
	await _ticks(2)
	army._bolt_left = 0.0
	army.bolt()
	_check("Sick stones: who fell ill", _only(&"summon.sick"), "%s" % run.worth.many)
	run.worth.reset()
	run.summon().ranks.mended.emit(null)
	_check("A lantern: whom it mended", _only(&"summon.lantern") and KitWorth.said(&"summon.lantern", 3) == "3 mended", "%s" % run.worth.many)


# --- where it goes ---------------------------------------------------------------------

func _check_words() -> void:
	var of: Dictionary[StringName, int] = {&"meteor.star": 41, &"plague.spores": 1200, &"earth.push": 41, &"summon.hound": 3}
	var all: Array[Array] = KitWorth.facts(of, run)
	_check("The three that did most, each with its picture and in words", all.size() == 3 and all[0][1].ends_with("1,200 sick") and all[1][1].ends_with("41 down") and KitIcons.has(all[1][0]), "%s" % [all.map(func(one: Array) -> String: return one[1])])
	var back: Dictionary[StringName, int] = KitWorth.from_save({"meteor.star": 4.0, "meteor.gone": 7.0, "earth.push": 0.0})
	_check("What isn't in a tree any more is dropped", back.size() == 1 and back[&"meteor.star"] == 4, "%s" % back)


func _points(held: int) -> void:
	meta.wipe()
	for i in held:
		meta.stations_held.append(KitTree.stations().stations[i].id)


## Another run, begun from the menu of this map.
func _new(map: StringName, begin: Callable) -> void:
	KitTree.tuning.on = true
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	scene = KitMapLayout.scene_of(map)
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	menu = run.get_node(^"KitMenu")
	Cycle.director().next_seed = 41
	await process_frame
	menu._shut()
	begin.call()
	await _ticks(6)
	_quiet()


func _high() -> float:
	for i in 12:
		await process_frame
	return (menu._column.get_parent() as Control).size.y


## Whether this stands somewhere on the screen that is open.
func _stands(text: String) -> bool:
	return menu.find_children("*", "Label", true, false).any(func(one: Node) -> bool: return (one as Label).text.contains(text))


func _did(what: Dictionary) -> void:
	for id: StringName in what:
		run.worth.add(id, what[id])


func _check_chapter() -> void:
	_points(3)
	KitTree.tuning.on = true
	KitTree.buy(&"meteor", &"cairn")
	var station: KitStation = KitTree.stations().station(&"gates")
	await _new(station.map, func() -> void: menu._go_to_station(station))
	_did({&"meteor.cairn": 31})
	run.finish(Cycle.Outcome.CLOSED)
	for i in 300:
		await physics_frame
		if menu.asks == &"end":
			break
	_check("The end of a chapter says what his points did, also where the Well closed", menu.asks == &"end" and _stands("Cairn: 31 down") and _stands(KitText.WORTH_POINTS), menu.asks)
	var high: float = await _high()
	_check("And all of it fits", high <= HIGHEST, "%.0f" % high)
	_check("It goes to what it did before", meta.worth.get(&"meteor.cairn", 0) == 31, "%s" % meta.worth)
	meta.add_worth({&"meteor.cairn": 400} as Dictionary[StringName, int])
	_check("His trees say so", menu.campaign.tree.state_of(&"meteor", &"cairn", true).contains("431 down"), menu.campaign.tree.state_of(&"meteor", &"cairn", true).replace("\n", " / "))
	KitTree.take_all_back()
	_check("It stays when he takes the point back, and the square doesn't say it then", meta.worth[&"meteor.cairn"] == 431 and not menu.campaign.tree.state_of(&"meteor", &"cairn", true).contains("431"), "")
	meta.save()
	var again: Node = load("res://scripts/meta/meta_state.gd").new()
	again.redirect(meta.path)
	_check("It is in the file", again.worth.get(&"meteor.cairn", 0) == 431, "%s" % again.worth)
	again.free()


func _check_final() -> void:
	_points(9)
	KitTree.tuning.on = true
	for node: StringName in [&"cairn", KitTree.WIDE]:
		KitTree.buy(&"meteor", node)
	var of: KitFinal.State = KitFinal.fresh(false)
	of.worth[&"meteor.cairn"] = 300
	await _new(KitFinal.place(of).map, func() -> void: menu.final.begin(of))
	_did({&"meteor.cairn": 12})
	run._hurt_well(run.well_health + 1.0)
	for i in 240:
		await physics_frame
		if menu.asks == &"break":
			break
	_check("The question says what he would give up has done", menu.asks == &"break" and _stands("312 down") and not (menu._rows[0] as Button).text.begins_with("0"), "%s, %s" % [menu.asks, (menu._rows[0] as Button).text])
	menu._held = 0.0
	menu.press(menu._rows.size() - 1)
	for i in 300:
		await physics_frame
		if menu.asks == &"end":
			break
	_check("And the end what his points did in all the places", menu.asks == &"end" and _stands("Cairn: 312 down") and meta.worth.get(&"meteor.cairn", 0) == 12, "%s %s" % [menu.asks, meta.worth])
	var back: KitFinal.State = KitFinal.State.from_save(of.to_save())
	_check("It goes along from place to place", back.worth.get(&"meteor.cairn", 0) == 312, "%s" % back.worth)


func _check_cycle() -> void:
	meta.wipe()
	var of: KitCycle.State = KitCycle.fresh(5)
	KitRogue.begin(of, 0)
	KitRogue.take_first(of, KitRogue.first_kits(of)[0])
	var id: StringName = of.gains[0]
	of.worth[id] = 77
	var back: KitCycle.State = KitCycle.State.from_save(of.to_save())
	_check("A Desolation run keeps it from place to place too", back.worth == of.worth, "%s" % back.worth)
	of.part = KitCycle.Part.DONE
	await _new(&"two", func() -> void: pass)
	menu.cycle._done(of)
	var high: float = await _high()
	_check("Its end says what his picks did, and nothing of it goes to the campaign", _stands(KitText.WORTH_PICKS) and _stands(": 77 ") and meta.worth.is_empty() and high <= HIGHEST, "%.0f" % high)


# --- trying them out -------------------------------------------------------------------

func _row_of(text: String) -> int:
	for i in menu._rows.size():
		if (menu._rows[i] as Button).text.contains(text):
			return i
	return -1


func _press(index: int) -> void:
	menu._held = 0.0
	menu.press(index)
	await process_frame


func _square(kit: StringName, node: StringName) -> int:
	for i in menu._rows.size():
		var one := menu._rows[i] as KitTreeScreen.Square
		if one and one.kit == kit and one.node == node:
			return i
	return -1


func _check_trying() -> void:
	_points(3)
	KitTree.tuning.on = true
	KitTree.buy(&"meteor", &"cairn")
	await _new(&"two", func() -> void: menu.campaign.tree.open(menu.campaign.ask))
	var high: float = await _high()
	_check("Between two runs there is a row to try them out", _row_of(KitText.TRY) >= 0 and high <= HIGHEST, "%.0f" % high)
	await _press(_row_of(KitText.TRY))
	await _ticks(10)
	_check("It is practice, with the kits he has come to and what he has in them", run.practice.on and run.progress.is_trial() and run.owned_kits().size() == run.story.kits_held().size() and run.meteor().known.get(&"cairn", false) and not run.meteor().has_way(KitKnack.STAR), "%d kits" % run.owned_kits().size())
	_check("And somebody to try it on", swarm.get_alive_count() > 5, "%d" % swarm.get_alive_count())
	run.progress.ask()
	await process_frame
	_check("F opens the trees there, and everything is free", menu.asks == &"tree" and paused and _stands(KitText.TRY_FREE), menu.asks)
	high = await _high()
	_check("All of it fits", high <= HIGHEST, "%.0f" % high)
	await _press(_square(&"meteor", KitKnack.STAR))
	_check("The one at the foot at once, with nothing over it", run.meteor().has_way(KitKnack.STAR) and not meta.tree.has(&"meteor.star"), "%s" % meta.tree)
	_check("It says what he would need for it", _stands(KitText.TRY_ROWS), "")
	await _press(_square(&"meteor", KitKnack.STAR))
	_check("Pressed again it is gone", not run.meteor().has_way(KitKnack.STAR), "")
	await _press(_square(&"earth", &"push"))
	_check("A kit he hasn't come to stays shut", not run.earth().owned or run.story.kits_held().has(&"earth"), "")
	await _press(_square(&"meteor", KitTree.WIDE))
	await _press(_row_of(KitText.TREE_ON))
	_check("Back to the fight with it", not paused and run.practice.on and run.meteor().tuning.radius_base > run.meteor()._made.radius_base, menu.asks)
	run.practice._start(KitPractice.CROWD, &"meteor")
	_check("The next ones find him with it too", run.meteor().tuning.radius_base > run.meteor()._made.radius_base, "")
	run.progress.ask()
	await process_frame
	var keep: int = _row_of(KitText.TRY_KEEP)
	_check("What he can pay for he can keep", keep >= 0 and not menu._rows[keep].disabled and KitTree.trial_fits() and KitTree.trial_lacks() == 0, "%s" % KitTree.trial)
	var want: Dictionary = KitTree.trial.duplicate()
	KitTree.keep_trial()
	_check("Then his points are in it", meta.tree == want and meta.tree.has(&"meteor.wide"), "%s" % meta.tree)
	KitTree.trial[&"meteor.star"] = 1
	_check("What needs more in the rows over it he can't keep", not KitTree.trial_fits() and not KitTree.keep_trial() and not meta.tree.has(&"meteor.star"), "")
	KitTree.trial[&"meteor.harder"] = 3
	KitTree.trial[&"meteor.star"] = 1
	KitTree.trial[&"plague.spores"] = 1
	run.practice.stop()
	_check("Once practice is over it is over as well", not KitTree.on_trial and KitTree.trial.is_empty() and KitTree.rank(&"meteor", KitKnack.STAR) == 0, "")
	KitTreeScreen.comes_back = true
	var first: KitMenu = menu
	await _new_start()
	_check("From there he is back at his kits", menu != first and menu.asks == &"tree" and not KitTreeScreen.comes_back and not run.practice.on, menu.asks)


## The start screen as the game comes to it by itself.
func _new_start() -> void:
	paused = false
	run.queue_free()
	await process_frame
	run = (load(KitMapLayout.scene_of(&"two")) as PackedScene).instantiate()
	root.add_child(run)
	menu = run.get_node(^"KitMenu")
	for i in 60:
		await process_frame
