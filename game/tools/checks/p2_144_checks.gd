extends "res://tools/checks/p2_41_base.gd"
## P2-144 (spec v2.58): a run in free play that goes on until the Well closes. The choice on
## the start screen and what it says; what happens as a Thunderclast comes down; the quiet
## after it; the Fortresses that come up again, one after the other, with him or his things
## where they do; the next Thunderclast, of another kind and with more; what comes back of
## the Well; the end screen and his longest on each map; none of it at his stations; rings
## and turning Fortresses with it.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_144_checks.gd

var onward: KitOnward
var ground: StationGround
var tuning: KitOnwardTuning = KitOnward.tuning
var said: Array[String] = []


func _run() -> void:
	root.size = Vector2i(1280, 720)
	# Nobody asks him to pick one of two ways in the middle of a check (p2_95 does).
	KitKnack.tuning.on = false
	await _check_choice()
	await _check_off()
	await _check_falls()
	await _check_comes_up()
	await _check_him()
	await _check_next()
	await _check_grows()
	await _check_end()
	await _check_longest()
	await _check_rings()
	await _check_wheel()
	await _check_station()
	print("\nMANUAL  Whether he sees them come up, and whether the third time is still fun.")


func _begin(map: StringName = &"two", goes_on: bool = true, first: StringName = &"meteor", everything: bool = true) -> void:
	scene = KitMapLayout.scene_of(map)
	Meta.state().goes_on = goes_on
	await _fresh(first, everything)
	onward = run.onward
	ground = run.get_node(^"StationGround")
	said.clear()
	run.said.connect(func(text: String) -> void: said.append(text))
	_quiet(KitMapLayout.on_ground(run.layout.start))
	await _ticks(60)


func _fell_all() -> void:
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(3)
	run._next_wave = 1.0e9
	run.breaker.hurt(1.0e9, run.breaker.global_position)


## Until all of them stand again.
func _until_all() -> float:
	var ticks: int = 0
	while onward.rests() and ticks < 3600:
		await physics_frame
		ticks += 1
	return ticks / 60.0


func _is_blocked(stone: KitFoeStone) -> bool:
	return ground.is_blocked_at(stone.global_position.x, stone.global_position.z)


func _check_choice() -> void:
	paused = false
	Meta.state().goes_on = false
	Meta.state().longest[&"two"] = {"fell": 3, "seconds": 754.0}
	run = (load(KitMapLayout.scene_of(&"two")) as PackedScene).instantiate()
	root.add_child(run)
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 10:
		await process_frame
	var rows: Array[String] = menu.option_texts()
	var which: int = menu._answers.find(menu._how_long)
	_check("Start: one Thunderclast, as he had it", which >= 0 and rows[which].ends_with(KitText.LONG_ROW[0]) and menu._long.text == KitText.START_LINES[run.progress.kits_in_a_run()], rows[which])
	menu._held = 0.0
	menu.press(which)
	await process_frame
	rows = menu.option_texts()
	_check("Start: until the Well closes, on the same screen, and what that means over the kits", menu.asks == &"start" and paused and rows[which].ends_with(KitText.LONG_ROW[1])
			and menu._long.text.begins_with(KitText.LONG_LINE) and Meta.state().goes_on, menu._long.text)
	_check("Start: his longest here beside it", menu._long.text.ends_with("3 Thunderclasts, 12:34"), menu._long.text.get_slice("\n", 1))
	for i in 3:
		await process_frame
	var high: float = (menu._column.get_parent() as Control).size.y
	_check("Start: all of it fits", high <= 720.0, "%d high" % high)
	var other: MetaState = (load("res://scripts/meta/meta_state.gd") as GDScript).new()
	other.path = Meta.state().path
	other.load_state()
	_check("Start: it is kept", other.goes_on and int(other.longest[&"two"].fell) == 3 and is_equal_approx(other.longest[&"two"].seconds, 754.0), str(other.longest))
	_check("Maps: how far he came is under each", KitMenu.there_on(&"two").any(func(one: Array) -> bool: return one[2] == "3 Thunderclasts, 12:34") and KitMenu.there_on(&"three").is_empty(), str(KitMenu.there_on(&"two")))
	Meta.state().longest.clear()
	menu._held = 0.0
	menu.press(which)
	_check("Start: and back", not Meta.state().goes_on, "")
	paused = false
	run.queue_free()
	await process_frame


func _check_off() -> void:
	await _begin(&"two", false)
	await _fell_all()
	await _ticks(2)
	_check("Off: a wave counts as what it is", range(1, 40).all(func(wave: int) -> bool: return onward.counts_as(wave) == wave), "")
	_check("Off: a Thunderclast down is the end of the run", run.over and not onward.on and onward.fell == 0, "")


func _check_falls() -> void:
	Meta.state().lights_out.clear()
	Meta.state().goes_on = true
	await _begin()
	var hud: KitHud = run.get_node(^"KitHud")
	await process_frame
	_check("Runs on: the first Thunderclast has its number", onward.on and (hud._bars[&"breaker"].name as Label).text == KitText.BREAKER_NO % 1, (hud._bars[&"breaker"].name as Label).text)
	for i in 20:
		_put(run.walker, Vector3(-20.0 + i * 2.0, 0.0, -30.0))
	run.well_health = 50.0
	await _ticks(2)
	var wave: int = 7
	run.wave = wave
	hud.card_now(KitText.walks_card(3)[0], KitText.walks_card(3)[1], Color.WHITE, &"clast")
	await _ticks(2)
	var warned: bool = hud._card.visible and hud._card_line.text == KitText.walks_card(3)[1]
	await _fell_all()
	await _ticks(2)
	_check("Falls: it isn't over, and nobody of theirs is left", not run.over and onward.fell == 1 and swarm.get_alive_count() == 0, "%d there" % swarm.get_alive_count())
	_check("Falls: he is told, in under sixty letters", KitText.onward_fell(1, false, tuning.well_back, 9) in said and KitText.onward_fell(1, false, 4, 4).contains("gets 4 stones back") and KitText.onward_fell(1, false, 1, 1).contains("gets 1 stone back")
			and [KitText.onward_fell(12, false, 4, 4), KitText.onward_fell(12, false, 0, 3), KitText.onward_fell(12, true, 4, 4), KitText.onward_fell(12, true, 0, 3), KitText.onward_fell(1, false, 0, 0),
			KitText.ONWARD_STANDS[0], KitText.ONWARD_STANDS[1]].all(func(text: String) -> bool: return text.length() < 60), said[-1])
	_check("Falls: one of the lights goes out, now", Meta.state().lights_out.get(&"two", 0) == 1 and run.landmark().out == 1 and onward.lights == 1, "%s" % run.landmark().out)
	_check("Falls: nobody comes for a while, then a whole set of waves", absf(run._next_wave - tuning.rests) < 0.2 and run.wave % run.tuning.set_waves == 0 and run.wave >= wave, "%.1f s, after wave %d" % [run._next_wave, run.wave])
	_check("Falls: a quiet spell", run.progress.in_spell(), "")
	_check("Falls: what he should do says so, and nothing is marked", run.aim_text() == KitText.AIM_RESTS and run.goal_stone() == null, run.aim_text())
	await _seconds(tuning.well_back_in + 0.5)
	_check("Falls: the card that says it can still be hurt is gone", warned and not (hud._card.visible and hud._card_line.text == KitText.walks_card(3)[1]), hud._card_line.text)
	_check("Falls: some of the Well comes back, not all at once", absf(run.well_health - 50.0 - tuning.well_back * 100.0 / 9.0) < 0.01, "%.1f" % run.well_health)


func _check_comes_up() -> void:
	await _begin()
	var stones: Array[KitFoeStone] = run.outposts
	var before: float = stones[0].max_hp
	await _fell_all()
	await _ticks(20)
	_check("Fortress: where it stood they can walk", stones.all(func(one: KitFoeStone) -> bool: return not _is_blocked(one)), "")
	var up: Array[int] = []
	var when: Array[float] = []
	var hurt: bool = false
	var clock: float = 20.0 / 60.0
	var sunk: bool = false
	while onward.rests() and clock < 30.0:
		await physics_frame
		clock += 1.0 / 60.0
		for i in stones.size():
			if not stones[i].is_down and not i in up:
				up.append(i)
				when.append(clock)
				await _ticks(10)
				clock += 10.0 / 60.0
				hurt = hurt or stones[i].hurt(50.0, stones[i].global_position)
				_check("Fortress %d: it comes up from below, with only so much in anybody's way" % i, stones[i].is_under and stones[i]._body.position.y < -2.0 and stones[i].tall() < stones[i].height * 0.4,
						"%.1f m, %.1f high" % [stones[i]._body.position.y, stones[i].tall()])
				_check("Fortress %d: nobody can hurt it yet" % i, not hurt and stones[i] not in run.foe_stones(), "")
		if run.breaker.is_down and clock > tuning.sinks_after + tuning.sinks_in + 0.3 and not sunk:
			sunk = true
			var clast: KitClast = run.breaker.clast
			_check("Thunderclast: what is left of it goes into the ground", clast._rubble.pieces.all(func(one: Dictionary) -> bool: return not (one.node as MeshInstance3D).visible), "%.1f m" % clast._rubble.sunk)
	_check("Fortress: one after the other", up.size() == stones.size() and absf(when[1] - when[0] - tuning.stands_apart) < 0.3 and absf(when[0] - tuning.stands_after) < 0.3, str(when))
	_check("Fortress: whole again, with more than before", stones.all(func(one: KitFoeStone) -> bool: return one.standing() == 9 and one.share() > 0.95 and one._body.position.y == 0.0)
			and absf(stones[0].max_hp / before - 1.0 - tuning.stones_grow) < 0.001, "%.0f, then %.0f" % [before, stones[0].max_hp])
	await _ticks(20)
	_check("Fortress: they go round it again", stones.all(_is_blocked), "")
	_check("Fortress: it is what he should break", run.goal_stone() in stones and run.aim_text() == KitText.AIM_OUTPOSTS[2], run.aim_text())
	_check("Fortress: he is told that they stand", KitText.ONWARD_STANDS[1] in said, str(said))
	_check("Fortress: it can be hurt", stones[0].hurt(10.0, stones[0].global_position), "")


## He stands where one comes up, and so do things of his.
func _check_him() -> void:
	await _begin()
	var stone: KitFoeStone = run.outposts[0]
	await _fell_all()
	await _ticks(30)
	var there: Vector3 = stone.global_position
	taln.reset_body(there + Vector3(0.6, 0.0, 0.0))
	var unit: KitUnit = run.add_unit(&"shield", SummonKit.UNITS[&"shield"], there + Vector3(-1.2, 0.0, 0.0))
	unit.order(unit.global_position, 0.0)
	var highest: float = 0.0
	var inside: int = 0
	var clock: float = 0.0
	while clock < tuning.stands_after + tuning.rises_in + 2.5:
		await physics_frame
		clock += 1.0 / 60.0
		highest = maxf(highest, taln.global_position.y)
		if not stone.is_down and taln.global_position.y < stone.tall() - 0.3 and Vector2(taln.global_position.x - there.x, taln.global_position.z - there.z).length() < stone.radius - 0.1:
			inside += 1
	_check("Him: thrown up by one that comes up under him", highest > 6.0, "%.1f m" % highest)
	_check("Him: never in it", inside <= 2 and stone.gap_to(taln.global_position) >= 0.0, "%d ticks, %.1f m off" % [inside, stone.gap_to(taln.global_position)])
	_check("Him: whoever of his stood there is beside it", not is_instance_valid(unit) or stone.gap_to(unit.global_position) > 0.0, "")
	await _until_all()


func _check_next() -> void:
	Meta.state().left_there.clear()
	await _begin()
	var kinds: Array[StringName] = [onward.kind]
	var healths: Array[float] = [run.breaker.max_hp]
	var at: Vector3 = run.breaker.global_position
	var right: bool = true
	var habits: Array[WeakRef] = []
	for i in 3:
		if run.habit:
			habits.append(weakref(run.habit))
		await _fell_all()
		await _until_all()
		run._next_wave = 1.0e9
		kinds.append(run.breaker.kind)
		healths.append(run.breaker.max_hp)
		right = right and run.breaker.is_shut and not run.breaker.is_down and run.breaker.global_position.distance_to(at) < 0.1 and run.breaker.clast.visible \
				and (run.habit == null) == (run.breaker.kind == &"") and not run.breaker_walks and run.clast_kind() == run.breaker.kind
	_check("Next: nothing is left of what the ones before did", habits.size() == 2 and habits.all(func(one: WeakRef) -> bool: return one.get_ref() == null or one.get_ref() == run.habit), "%d" % habits.size())
	_check("Next: another kind each time, then the first again", kinds == [&"", &"ram", &"hand", &""], str(kinds))
	_check("Next: it kneels at its place, and nobody can hurt it yet", right, "")
	_check("Next: each has more than the one before", absf(healths[1] / healths[0] - 1.0 - onward.tuning.stones_grow) < 0.001 and absf(healths[3] / healths[2] - 1.0 - onward.tuning.stones_grow) < 0.001, str(healths))
	_check("Next: the ones before lie there", run.remains.of_kind(KitRemains.HEAP).size() == mini(3, KitRemains.tuning.heaps_most), "%d" % run.remains.of_kind(KitRemains.HEAP).size())
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(3)
	_check("Next: both Fortresses down again, and it can be hurt", not run.breaker.is_shut and run.breaker_kneels() and run.kneels_left() > run.tuning.kneels_most - 1.0, "%.0f s" % run.kneels_left())
	run.breaker.hurt(run.breaker.max_hp * 0.5, at)
	await _seconds(3.0)
	_check("Next: it gets up and walks", run.breaker_walks and run.breaker.global_position.distance_to(at) > 0.5, "%.1f m" % run.breaker.global_position.distance_to(at))
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	await _until_all()
	_check("Next: one that fell on its way comes up where the first knelt", run.breaker.global_position.distance_to(at) < 0.1 and not run.breaker_walks, "")


## What he gets for it, and how many come.
func _check_grows() -> void:
	Meta.state().kit_runs_held = 0
	await _begin(&"two", true, &"meteor", false)
	var first: int = run.progress.kits_most
	run.progress.tick(0.1)
	var picks: Array[int] = [0]
	run.progress.pick_due.connect(func(from: Array[Kit]) -> void:
		picks[0] += 1
		run.progress.take(from[0]))
	var menu: KitMenu = run.get_node(^"KitMenu")
	menu.process_mode = Node.PROCESS_MODE_DISABLED
	var had: int = run.progress.book.size()
	await _fell_all()
	paused = false
	await _seconds(KitProgress.NEXT_AFTER - 0.5)
	_check("Grows: nothing new while it falls", picks[0] == 0 and run.progress.book.size() == had, "")
	await _seconds(1.0)
	paused = false
	_check("Grows: another kit than this run had room for", run.progress.kits_most == first + 1 and picks[0] >= 1, "%d kits, picked %d times" % [run.progress.kits_most, picks[0]])
	_check("Grows: a kit can go farther", onward.steps_more() == tuning.steps_more, "%d" % onward.steps_more())
	var backs: Array[int] = []
	for fell: int in [1, 2, tuning.well_back + 1, 30]:
		onward.fell = fell
		backs.append(roundi(onward.well_back() * 9.0 / run.tuning.well_health))
	onward.fell = 1
	_check("Grows: a stone of the Well fewer comes back each time, in the end none", backs == [tuning.well_back, tuning.well_back - tuning.well_back_less, 0, 0] and tuning.well_back_less == 1, str(backs))
	onward.count_from(25)
	var again: int = onward.counts_as(25)
	_check("Grows: waves begin lower again, and go on from there by one", absi(again - tuning.wave_again) <= 3 and (25 - again) % 6 == 0 and onward.counts_as(28) == again + 3, "%d counts as %d" % [25, again])
	onward.fell = 4
	onward.count_from(25 + 60)
	_check("Grows: and not as low the fourth time", absi(onward.counts_as(85) - tuning.wave_again - 3 * tuning.wave_more) <= 3 and (85 - onward.counts_as(85)) % 6 == 0, "%d" % onward.counts_as(85))
	onward.fell = 1
	_check("Grows: more of them come", absf(onward.crowd() - 1.0 - tuning.crowd_grows) < 0.001, "%.2f" % onward.crowd())
	menu._shut()
	paused = false


func _check_end() -> void:
	Meta.state().lights_out[&"two"] = 4
	Meta.state().longest.clear()
	Meta.state().kit_runs_held = 0
	await _begin(&"two", true, &"meteor", false)
	run.landmark().show_out(4)
	await _fell_all()
	paused = false
	await _ticks(10)
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	paused = false
	_check("End: if he quit now, how far he came and one more kit are already his", int(Meta.state().longest.get(&"two", {}).get("fell", 0)) == 1 and Meta.state().kit_runs_held == 1, str(Meta.state().longest))
	run._hurt_well(1000.0)
	await _ticks(5)
	_check("End: only the Well ends it", run.over and Cycle.director().outcome != Cycle.Outcome.HELD, "")
	_check("End: no light comes back", Meta.state().lights_out[&"two"] == 5 and run.light_turned == 0, "%d out" % Meta.state().lights_out[&"two"])
	var facts: Array[Array] = run.get_node(^"KitMenu").end_facts()
	var big: Array = facts.filter(func(one: Array) -> bool: return one.size() > 2)
	_check("End: how many Thunderclasts is the first of the three big numbers", big.size() == 3 and big[0][2] == "1" and big[0][3] == KitText.BIG_FELL[0], str(big))
	_check("End: and what went out behind the map", facts.any(func(one: Array) -> bool: return one[1] == KitText.lights_line(1, 5)), "")
	_check("End: it is kept for this map, and counted once", int(Meta.state().longest.get(&"two", {}).get("fell", 0)) == 1 and Meta.state().kit_runs_held == 1, str(Meta.state().longest))
	await _seconds(1.0)
	run.ended.emit(Cycle.director().outcome)
	await process_frame
	_check("End: with one down, it counts as a run he has Held for his kits", Meta.state().kit_runs_held == 1
			and (run.get_node(^"KitMenu") as KitMenu).next_lines(Cycle.director().outcome) == [KitText.NEXT_RUN[3]], "")
	paused = false


func _check_longest() -> void:
	var state: MetaState = Meta.state()
	state.longest.clear()
	_check("Longest: the first time there is nothing to beat", not state.came_far(&"three", 1, 300.0), "")
	_check("Longest: more Thunderclasts, or as many and longer", state.came_far(&"three", 2, 200.0) and state.came_far(&"three", 2, 250.0) and not state.came_far(&"three", 2, 240.0)
			and not state.came_far(&"three", 1, 900.0), str(state.longest))
	_check("Longest: none down is told by its time", KitText.longest({"fell": 0, "seconds": 61.0}) == "Your longest here: 1:01" and KitText.longest({"fell": 1, "seconds": 61.0}).contains("one Thunderclast"), "")
	state.longest[&"two"] = {"fell": 1, "seconds": 5.0}
	await _begin()
	for i in 2:
		await _fell_all()
		if i == 0:
			await _until_all()
	await _ticks(2)
	_check("Longest: he is told as he goes past it", KitText.onward_fell(2, true, 0, 0) in said, str(said))
	run._hurt_well(1000.0)
	await _ticks(5)
	_check("Longest: among what he did best", onward.beaten and (run.get_node(^"KitMenu") as KitMenu).end_best().any(func(one: Array) -> bool: return one[1] == KitText.LONGEST_MOST % 1), "")


func _check_rings() -> void:
	await _begin(&"turns")
	var turns: KitTurns = run.turns
	var stone: KitRingStone = turns.rings[1].stones.filter(func(one: KitRingStone) -> bool: return one != null)[0]
	turns._break(turns.rings[1], stone.number, Vector3.BACK)
	var gone: int = turns.rings[1].stones.count(null)
	await _fell_all()
	await _ticks(3)
	var his: bool = turns.rings.all(func(ring: KitTurns.Ring) -> bool: return ring.his)
	await _until_all()
	await _ticks(30)
	_check("Rings: theirs again with their Fortresses, and whole", his and turns.rings.all(func(ring: KitTurns.Ring) -> bool: return not ring.his)
			and turns.rings[1].stones.count(null) == turns.rings[1].def.open.size() and gone == turns.rings[1].def.open.size() + 1, "%d of them missing before" % gone)
	run._hurt_well(1000.0)


func _check_wheel() -> void:
	for map: StringName in KitText.MAPS:
		if not KitMapLayout.of(map).roads.any(func(road: KitRoad) -> bool: return road.fort == KitFoeStone.WHEEL):
			continue
		await _begin(map)
		var wheel: KitWheel = run.wheels[0]
		await _fell_all()
		var early: bool = false
		while onward.rests():
			await physics_frame
			early = early or (wheel.stone.is_under and wheel.step != KitWheel.TURNS)
		_check("Wheel: its nine go round it again, and mark nothing while it comes up (%s)" % map, not early and wheel.stone.standing() == 9 and wheel.step == KitWheel.TURNS, "")
		run._hurt_well(1000.0)
		return
	_check("Wheel: a map has one", false, "")


func _check_station() -> void:
	Meta.state().goes_on = true
	paused = false
	run.queue_free()
	await process_frame
	run = (load(KitMapLayout.scene_of(&"two")) as PackedScene).instantiate()
	root.add_child(run)
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(run.story.tuning.stations[0])
	await _ticks(5)
	_check("Stations: a Thunderclast down is still the end", run.story.is_on() and not run.onward.on, "")
	Meta.state().goes_on = false
