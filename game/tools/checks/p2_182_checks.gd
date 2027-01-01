extends "res://tools/checks/p2_41_base.gd"
## P2-182 checks: what two of his kits do together once he has picked it in a Desolation run
## (spec v2.93, KitPair). Each of the six by what it does and when it doesn't, that what it
## did is counted for it, when it is among the three, that it is kept, and what shows it.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_182_checks.gd


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await _check_landings()
	await _check_moss_and_motes()
	await _check_garrison()
	await _check_muster()
	_check_offers()
	_check_words()
	await _check_screens()
	print("\nMANUAL  How a cloud looks under a landing, and the six cards beside the others.")


## Free play with all four, and that.
func _with(id: StringName) -> void:
	scene = RUN
	await _fresh(&"meteor", true)
	for one in run.kits:
		one.knack = &""
		one.ways.clear()
	run.pairs.has.assign([id])
	_quiet()
	await _ticks(2)
	run.worth.reset()


func _land(speed: float, at: Vector3 = OPEN) -> void:
	taln.global_position = at + Vector3.UP * 4.0
	taln.launch(Vector3.DOWN * speed)
	run.meteor().thrown = true
	for i in 60:
		await physics_frame
		if taln.state == KitTaln.State.GROUND:
			return


func _did(id: StringName) -> int:
	return run.worth.many.get(id, 0)


func _clouds() -> Array:
	return run.get_children().filter(func(node: Node) -> bool: return node is KitCloud and (node as KitCloud).left > 0.0)


func _hounds() -> int:
	return run.units().filter(func(unit: KitUnit) -> bool: return unit.sort == &"hound").size()


func _check_landings() -> void:
	var tuning: KitPairTuning = KitPair.tuning
	await _with(KitPair.SOWN)
	await _land(tuning.sown_from - 12.0)
	await _ticks(2)
	_check("Sown ground: not where he only drops", _clouds().is_empty(), "%d" % _clouds().size())
	await _land(tuning.sown_from + 8.0)
	await _ticks(2)
	_check("He leaves a cloud where he lands fast", _clouds().size() == 1 and (_clouds()[0] as KitCloud).position.distance_to(OPEN) < 1.5, "%d" % _clouds().size())
	await _land(tuning.sown_from + 8.0)
	_check("Not another at once", _clouds().size() == 1, "%d" % _clouds().size())
	for i in 4:
		_put(run.walker, OPEN + Vector3(i - 1.5, 0.0, 1.5))
	await _seconds(0.5)
	_check("Whoever walks into it falls sick, and that is counted for it", _did(KitPair.SOWN) >= 3 and _did(&"plague.clouds") == 0, "%s" % run.worth.many)
	_check("He is told once what it was", run.combos.has(KitPair.SOWN), "%s" % run.combos)

	await _with(KitPair.ANVIL)
	# Walls of his that way, two of them in between and two on the other side.
	var wall_at: Vector3 = OPEN + Vector3(0.0, 0.0, -11.0)
	run.earth().build(run.earth().across(wall_at, 0.0, 7))
	await _ticks(20)
	var between: Array[int] = [_put(run.walker, OPEN + Vector3(0.5, 0.0, -8.0)), _put(run.walker, OPEN + Vector3(-1.0, 0.0, -7.5))]
	var other: Array[int] = [_put(run.walker, OPEN + Vector3(0.5, 0.0, 8.0)), _put(run.walker, OPEN + Vector3(-9.0, 0.0, 0.0))]
	await _ticks(3)
	run.worth.reset()
	run.landed_hard.emit(OPEN, tuning.anvil_from - 4.0, 0)
	await _ticks(2)
	_check("Anvil: not from a soft landing", between.all(swarm.is_enemy_alive), "")
	run.landed_hard.emit(OPEN, tuning.anvil_from + 10.0, 0)
	await _ticks(2)
	_check("Whoever is between him and his wall is crushed, nobody else", not between.any(swarm.is_enemy_alive) and other.all(swarm.is_enemy_alive), "%s and %s" % [between.map(swarm.is_enemy_alive), other.map(swarm.is_enemy_alive)])
	_check("Counted for it", _did(KitPair.ANVIL) == 2, "%s" % run.worth.many)
	_check("The wall stands", run.earth().walls.size() == 1 and run.earth().walls[0].blocks.size() >= 6, "%d" % run.earth().walls.size())

	await _with(KitPair.LEVY)
	run.landed_hard.emit(OPEN, 30.0, tuning.levy_hits - 1)
	_check("Levy: nobody for fewer than that", _hounds() == 0, "%d" % _hounds())
	for i in 9:
		run.landed_hard.emit(OPEN, 30.0, tuning.levy_hits)
	await _ticks(2)
	_check("Hounds for each such landing, never more than so many", _hounds() == tuning.levy_most, "%d" % _hounds())
	_check("They cost him nothing and take up no room", run.summon().taken() == 0.0 and run.summon().army().is_empty(), "%.1f" % run.summon().taken())
	for i in 6:
		_put(run.walker, OPEN + Vector3(i - 2.5, 0.0, -5.0))
	await _seconds(6.0)
	_check("What they bring down is counted for it", _did(KitPair.LEVY) > 0 and _did(&"summon.hound") == 0, "%s" % run.worth.many)


func _check_moss_and_motes() -> void:
	await _with(KitPair.MOSS)
	run.earth().build(run.earth().across(OPEN + Vector3(0.0, 0.0, -8.0), 0.0, 5))
	await _ticks(20)
	var near: int = _put(run.walker, OPEN + Vector3(0.0, 0.0, -9.8))
	var far: int = _put(run.walker, OPEN + Vector3(0.0, 0.0, -14.0))
	await _seconds(KitPair.tuning.moss_every + 0.2)
	_check("Moss: whoever is at his wall falls sick, nobody farther off", swarm.is_enemy_infected(near) and not swarm.is_enemy_infected(far) and _did(KitPair.MOSS) == 1, "%s %s %s" % [swarm.is_enemy_infected(near), swarm.is_enemy_infected(far), run.worth.many])

	await _with(KitPair.GLEAN)
	var summon: SummonKit = run.summon()
	summon.motes = 4.0
	for i in 6:
		run.plague().went_off.emit(1)
	_check("Gleaning: motes from everyone who bursts", absf(summon.motes - 4.0 - KitPair.tuning.gleans * 6.0) < 0.01, "%.2f" % summon.motes)
	_check("Counted in whole ones", _did(KitPair.GLEAN) == int(KitPair.tuning.gleans * 6.0), "%s" % run.worth.many)
	summon.motes = summon.tuning.motes_most
	run.plague().went_off.emit(1)
	_check("Never more than he can carry", is_equal_approx(summon.motes, summon.tuning.motes_most), "%.2f" % summon.motes)


func _check_garrison() -> void:
	await _with(KitPair.GARRISON)
	var earth: EarthKit = run.earth()
	earth.stone = earth.tuning.stone_most
	var seam: KitSeam = run.get_node(^"Seams").get_child(0)
	var tower: KitTower = earth.raise_tower(seam)
	await _ticks(3)
	var stands: Array[KitUnit] = run.units().filter(func(unit: KitUnit) -> bool: return unit.worth_as == KitPair.GARRISON)
	var many: int = KitPair.tuning.garrison.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0)
	_check("Garrison: four soldiers by the new tower", tower != null and stands.size() == many, "%d" % stands.size())
	_check("They stand by it, for a while", stands.all(func(unit: KitUnit) -> bool: return unit.global_position.distance_to(tower.global_position) < 9.0 and unit.lifetime_left < KitPair.tuning.garrison_seconds + 1.0), "")
	run.pairs.has.clear()
	earth.raise_tower(run.get_node(^"Seams").get_child(1))
	await _ticks(3)
	_check("Nobody without it", run.units().filter(func(unit: KitUnit) -> bool: return unit.worth_as == KitPair.GARRISON).size() == many, "")


## Those who come to his call were nobody's before.
func _check_muster() -> void:
	await _with(KitPair.SOWN)
	run.pairs.has.clear()
	run.summon().ways.append(KitKnack.MUSTER)
	taln.global_position = OPEN
	await _ticks(2)
	run.summon().muster()
	for i in 10:
		_put(run.walker, OPEN + Vector3(i - 4.5, 0.0, -12.0))
	await _seconds(5.0)
	_check("Muster: what those twelve bring down is counted for it", _did(&"summon.muster") > 0, "%s" % run.worth.many)


func _check_offers() -> void:
	var of: KitCycle.State = KitCycle.fresh()
	KitRogue.begin(of)
	KitRogue.take_first(of, &"meteor")
	var any: int = 0
	for dice in 40:
		of.dice = dice
		any += KitRogue.offers(of).filter(KitPair.is_one).size()
	_check("With one kit none of them comes", any == 0, "%d" % any)
	KitRogue.take(of, &"plague.new")
	var with: int = 0
	var wrong: int = 0
	for dice in 40:
		of.dice = dice
		var all: Array[StringName] = KitRogue.offers(of).filter(KitPair.is_one)
		with += int(all.size() == 1)
		wrong += all.filter(func(id: StringName) -> bool: return id != KitPair.SOWN).size()
	_check("With two kits theirs is among the three until he has it, and no other", with == 40 and wrong == 0, "%d of 40, %d wrong" % [with, wrong])
	KitRogue.take(of, KitPair.SOWN)
	any = 0
	for dice in 40:
		of.dice = dice
		any += KitRogue.offers(of).filter(KitPair.is_one).size()
	_check("Not twice", any == 0 and of.gains.count(KitPair.SOWN) == 1, "%d" % any)
	KitRogue.take(of, &"earth.new")
	_check("With three kits two more could come", KitPair.for_kits(of.kits).size() == 3, "%s" % [KitPair.for_kits(of.kits)])
	var back: KitCycle.State = KitCycle.State.from_save(of.to_save())
	_check("It is kept", back.gains == of.gains, "%s" % [back.gains])
	KitPair.tuning.on = false
	_check("Off: none at all", KitPair.for_kits(of.kits).is_empty(), "")
	KitPair.tuning.on = true


func _check_words() -> void:
	for id in KitPair.OF:
		var words: Array = KitText.PAIRS.get(id, [])
		_check("%s has its words and its picture" % id, words.size() == 2 and words[1].length() <= 110 and KitIcons.has(id) and KitRogue.is_rare(id) and KitWorth.is_known(id), "%s" % [words])
	var two: Dictionary[Array, bool] = {}
	for id in KitPair.OF:
		two[KitPair.OF[id]] = true
	_check("One for each two of the four", two.size() == 6 and KitPair.OF.size() == 6, "%d" % two.size())


func _check_screens() -> void:
	scene = RUN
	await _fresh(&"meteor", false)
	var menu: KitMenu = run.get_node(^"KitMenu")
	var of: KitCycle.State = KitCycle.fresh()
	KitRogue.begin(of)
	KitRogue.take_first(of, &"meteor")
	KitRogue.take(of, &"plague.new")
	for dice in 30:
		of.dice = dice
		of.gets = KitRogue.offers(of)
		if of.gets.has(KitPair.SOWN):
			break
	menu.cycle._ask_gets(of)
	await process_frame
	_check("Its card names both kits", menu.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == KitPair.kits_text(KitPair.SOWN)), "%s" % [of.gets])
	of.gains.append(KitPair.SOWN)
	var build := KitBuild.new(of.kits, of.gains)
	_check("It stands at the end of what he has", build.get_child_count() == 3 and build.get_child(2).get_child_count() == 1, "%d" % build.get_child_count())
	build.free()
	of.worth = {KitPair.SOWN: 31} as Dictionary[StringName, int]
	_check("And in what his picks did", KitWorth.facts(of.worth, run)[0][1] == "%s: %s" % [KitText.PAIRS[KitPair.SOWN][0], KitText.WORTH["ill"] % "31"], "%s" % [KitWorth.facts(of.worth, run)])
	# In a run of it, and nowhere else.
	_check("In free play there is none of it", run.pairs.has.is_empty(), "%s" % [run.pairs.has])
	of.part = KitCycle.Part.FIGHT
	of.route = [&"lake"]
	run.cycle = KitCycle.new(run, of)
	run.cycle.give_ways()
	_check("In the run he picked it in he has it", run.pairs.has == [KitPair.SOWN], "%s" % [run.pairs.has])
