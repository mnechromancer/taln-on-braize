extends "res://tools/checks/p2_41_base.gd"
## P2-178 checks: the Desolation run (spec v2.89). The kit he begins with, one of three
## things, where he goes next and what that changes there, two ways where more Fused came,
## too few people, levels, a lesson that is kept, a fight and a hold with what he has got, its
## screens, what is kept, and that the campaign's tree has no part in it.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_178_checks.gd

const HIGHEST := 720.0

var menu: KitMenu
var tall: Dictionary[StringName, float] = {}


func _run() -> void:
	KitTree.tuning.on = true
	KitRogue.on = true
	root.size = Vector2i(1280, 720)
	_check_begin()
	_check_offers()
	_check_places()
	_check_twists()
	_check_after()
	_check_end()
	_check_kept()
	_check_found()
	await _check_fight()
	await _check_hold()
	await _check_screens()
	print("\nMANUAL  How its screens look, and whether a run with other things in it feels like another one.")


func _fresh_state(dice: int = 5, level: int = 0) -> KitCycle.State:
	var of: KitCycle.State = KitCycle.fresh(dice)
	KitRogue.begin(of, level)
	return of


func _check_begin() -> void:
	meta.wipe()
	var of: KitCycle.State = _fresh_state()
	var kits: Array[StringName] = KitRogue.first_kits(of)
	_check("One of three kits at first", of.part == KitCycle.Part.KIT and kits.size() == 3 and kits == KitRogue.first_kits(of), "%s" % [kits])
	KitRogue.take_first(of, kits[1])
	_check("It comes with one thing it does, and then he picks twice", of.kits == [kits[1]] and of.gains.size() == 1 and of.part == KitCycle.Part.GETS and of.owed == KitCycle.TUNING.run_gets_first, "%s" % [of.gains])
	KitRogue.take(of, of.gets[0])
	KitRogue.take(of, of.gets[0])
	_check("Then where", of.part == KitCycle.Part.NEXT and of.next.size() == KitCycle.TUNING.run_next, "%s" % [of.next])
	var others: Dictionary = {}
	for dice in 12:
		others[KitRogue.first_kits(_fresh_state(dice))] = true
	_check("Another run has others", others.size() > 2, "%d of 12" % others.size())


func _check_offers() -> void:
	var twice: int = 0
	var bad: int = 0
	var big: int = 0
	var kits: Dictionary = {}
	for dice in 60:
		var of: KitCycle.State = _fresh_state(dice)
		KitRogue.take_first(of, KitRogue.first_kits(of)[0])
		for i in 20:
			of.at = mini(4, i / 4)
			KitRogue.gets(of, 2, KitCycle.Part.HOLD)
			var all: Dictionary = {}
			for id in of.gets:
				all[id] = true
				var kit: StringName = StringName(String(id).get_slice(".", 0))
				var node: StringName = StringName(String(id).get_slice(".", 1))
				if KitRogue.kind_of(id) == KitRogue.PAIR:
					bad += int(of.gains.has(id)) + int(not KitPair.OF[id].all(of.kits.has))
				elif KitRogue.kind_of(id) == KitRogue.KIT:
					bad += int(of.kits.has(kit))
				else:
					bad += int(not of.kits.has(kit)) + int(KitRogue.rank(kit, node, of) >= KitTree.most(node))
				if KitRogue.kind_of(id) == KitRogue.BIG:
					big += 1
					bad += int(of.gains.filter(func(one: StringName) -> bool: return String(one).begins_with(String(kit) + ".")).size() < KitCycle.TUNING.run_big_from)
			twice += int(all.size() != of.gets.size())
			if of.gets.is_empty():
				break
			KitRogue.take(of, of.gets[dice % of.gets.size()])
		kits[of.kits.size()] = true
	_check("Three different things, none he has already, none for a kit he hasn't", twice == 0 and bad == 0, "%d twice, %d bad" % [twice, bad])
	_check("The big ones come, after a while", big > 10, "%d" % big)
	_check("Never more kits than he may have", kits.keys().max() <= KitCycle.TUNING.run_kits_most, "%s" % [kits.keys()])
	var of: KitCycle.State = _fresh_state(3)
	KitRogue.take_first(of, &"meteor")
	of.at = 1
	var none: int = 0
	for dice in 30:
		of.dice = dice
		none += int(not KitRogue.offers(of).any(func(id: StringName) -> bool: return KitRogue.kind_of(id) == KitRogue.KIT))
	_check("With one kit after the first place, another is always among them", none == 0, "%d without" % none)
	none = 0
	for dice in 30:
		of.dice = dice
		none += int(not KitRogue.offers(of, true).all(KitRogue.is_rare))
	_check("Three rare ones where that was said", none == 0, "%d" % none)


func _check_places() -> void:
	var of: KitCycle.State = _fresh_state(4)
	of.next = KitRogue.places(of)
	_check("Three places, the first as it always is, the others harder", of.next.size() == 3 and String(of.next[0]).ends_with(".usual") and not String(of.next[1]).ends_with(".usual"), "%s" % [of.next])
	var seen: Array[StringName] = []
	for i in KitCycle.RETURNS:
		of.at = i
		of.next = KitRogue.places(of)
		var all: Dictionary = {}
		for where in of.next:
			all[where] = true
			if of.route.has(StringName(String(where).get_slice(".", 0))):
				seen.append(where)
		if all.size() != of.next.size():
			seen.append(&"twice")
		KitRogue.go_to(of, of.next[2])
	_check("Never one he has been to, to the fifth", seen.is_empty() and of.route.size() == 5, "%s, %s" % [of.route, seen])


func _check_twists() -> void:
	var of: KitCycle.State = _fresh_state(4)
	of.part = KitCycle.Part.NEXT
	var usual: int = of.days_there()
	KitRogue.go_to(of, &"lake.stone")
	_check("Harder stone, one day more", of.days == usual + 1 and KitRogue.stones(of) > KitRogue.stones(_fresh_state(4)), "%d" % of.days)
	KitRogue.go_to(of, &"pass.early")
	_check("They come early: one day less", of.days == usual - 1, "%d" % of.days)
	var people: int = of.people
	KitRogue.go_to(of, &"night.tough")
	_check("Tougher, and more people", of.people == people + KitCycle.TUNING.run_people and KitRogue.tougher(of) > 1.2, "%d" % of.people)
	KitRogue.go_to(of, &"ferry.many")
	_check("More of them", KitRogue.crowd(of) > 1.3, "%.2f" % KitRogue.crowd(of))
	of.level = 3
	_check("A level makes all of it harder", KitRogue.crowd(of) > 1.3 * 1.3 and KitRogue.tougher(of) > 1.2, "%.2f %.2f" % [KitRogue.crowd(of), KitRogue.tougher(of)])


## What a bug hunt found (2027-01-01).
func _check_found() -> void:
	var of: KitCycle.State = _fresh_state(6)
	KitRogue.take_first(of, &"meteor")
	for lesson in KitCycle.LESSONS:
		of.lessons[lesson] = KitCycle.WELL
	KitRogue.go_to(of, &"lake.usual")
	_check("They know everything: nobody waits for a lesson", of.part == KitCycle.Part.FIGHT, "%d" % of.part)
	var after_it: Array = []
	for dice in 40:
		of = _fresh_state(dice)
		of.at = KitCycle.RETURNS - 1
		for where in KitRogue.places(of):
			var twist: StringName = StringName(String(where).get_slice(".", 1))
			if twist in [KitRogue.MANY, KitRogue.EARLY, KitRogue.FUSED]:
				after_it.append(where)
	_check("At the last place nothing is promised for after it", after_it.is_empty(), "%s" % [after_it.slice(0, 3)])
	of = _fresh_state(6)
	KitRogue.take_first(of, &"meteor")
	of.gains.append(KitTree.key(&"meteor", KitKnack.SLIDE))
	of.downed = [&"fused_skater"]
	var again: Array = []
	for dice in 40:
		of.dice = dice
		again.append_array(KitCycle.ways_for(of).filter(func(way: StringName) -> bool: return way == KitKnack.SLIDE))
	_check("No Fused shows him what he has picked already", again.is_empty(), "%d" % again.size())
	of = _fresh_state(6)
	KitRogue.take_first(of, &"summon")
	for i in KitCycle.TUNING.run_big_from:
		of.gains.append(KitTree.key(&"summon", KitTree.HARDER))
	_check("No Muster without the call it is on", not KitRogue._could(of).has(KitTree.key(&"summon", KitKnack.MUSTER)), "")
	of.gains.append(KitTree.key(&"summon", &"call"))
	_check("With it there is", KitRogue._could(of).has(KitTree.key(&"summon", KitKnack.MUSTER)), "")
	meta.know_kit_hint(&"well")
	meta.begin_story_again()
	_check("The story from the beginning leaves his runs alone", meta.cycle_level == 1, "%d" % meta.cycle_level)
	_check("And he is told how things work again", meta.know_kit_hint(&"well"), "%s" % [meta.kit_hints])


func _check_after() -> void:
	var of: KitCycle.State = _fresh_state(6)
	KitRogue.take_first(of, &"meteor")
	of.kits.append(&"earth")
	KitRogue.go_to(of, &"lake.fused")
	KitCycle.fought(of, 1.0, [&"fused_skater"] as Array[StringName])
	KitCycle.after(of)
	_check("More Fused there: two ways from one of them", of.part == KitCycle.Part.WAY and of.ways_due == 2, "%d" % of.ways_due)
	KitCycle.learn(of, of.offer[0])
	_check("The second one", of.part == KitCycle.Part.WAY and of.ways.size() == 1 and not of.offer.has(of.ways[0]), "%s" % [of.offer])
	KitCycle.learn(of, of.offer[0])
	_check("Then one of three", of.part == KitCycle.Part.GETS and of.owed == KitCycle.TUNING.run_gets, "%d" % of.owed)
	while of.part == KitCycle.Part.GETS:
		KitRogue.take(of, of.gets[0])
	_check("And Braize", of.part == KitCycle.Part.HOLD, "%d" % of.part)
	KitCycle.was_held(of, 100.0)
	KitCycle.next_return(of)
	_check("After a hold one more, and where next", of.part == KitCycle.Part.GETS and of.owed == KitCycle.TUNING.run_gets_hold and of.at == 1, "")
	KitRogue.take(of, of.gets[0])
	KitRogue.go_to(of, &"pass.many")
	KitCycle.fought(of, 1.0, [] as Array[StringName])
	KitCycle.after(of)
	_check("More of them there: two picks more, and no way without a Fused down", of.part == KitCycle.Part.GETS and of.owed == KitCycle.TUNING.run_gets + KitCycle.TUNING.run_gets_more, "%d" % of.owed)
	KitRogue.go_to(of, &"night.early")
	KitCycle.fought(of, 1.0, [] as Array[StringName])
	KitCycle.after(of)
	_check("After an early one the first three are rare", of.gets.all(KitRogue.is_rare) and of.owed == KitCycle.TUNING.run_gets + 1, "%s" % [of.gets])
	var others: int = of.others
	of = KitCycle.State.from_save(of.to_save())
	KitRogue.see_others(of)
	_check("So are three others, also after he has stopped for now", of.gets.all(KitRogue.is_rare) and of.others == others - 1, "%s, %d of %d" % [of.gets, of.others, others])
	KitRogue.take(of, of.gets[0])
	_check("The next ones aren't all rare by rule", not of.rare, "")


func _check_end() -> void:
	meta.wipe()
	var of: KitCycle.State = _fresh_state(6)
	KitRogue.take_first(of, &"meteor")
	KitRogue.go_to(of, &"lake.usual")
	KitCycle.fought(of, 0.0, [] as Array[StringName])
	_check("A place with nobody left is hard, and not the end", of.part == KitCycle.Part.AFTER and of.people >= KitCycle.TUNING.run_people_least, "%d" % of.people)
	of.at = 1
	KitCycle.fought(of, 0.0, [] as Array[StringName])
	_check("Two of them are", of.part == KitCycle.Part.OVER, "%d" % of.people)
	KitRogue.finish(of)
	_check("No level opens, and no best", meta.cycle_level == 0 and meta.cycle_best == 0 and meta.cycle_times == 0, "")
	_check("Whoever closes the game on the last screen finds it there again", KitCycle.kept() != null and KitCycle.kept().part == KitCycle.Part.OVER, "")
	of = _fresh_state(6)
	of.at = KitCycle.RETURNS - 1
	of.people = 900
	KitCycle.fought(of, 1.0, [] as Array[StringName])
	KitRogue.finish(of)
	_check("Through all five: the next level is open", of.part == KitCycle.Part.DONE and meta.cycle_level == 1 and meta.cycle_best == of.people, "level %d, %d" % [meta.cycle_level, meta.cycle_best])
	meta.keep_lesson(&"masons")
	of = _fresh_state(9, 1)
	_check("One lesson is there as the next begins", of.knows(&"masons") == 1 and of.level == 1, "%s" % [of.lessons])


func _check_kept() -> void:
	var of: KitCycle.State = _fresh_state(6, 2)
	KitRogue.take_first(of, &"plague")
	KitRogue.take(of, of.gets[0])
	KitCycle.keep(of)
	meta.load_state()
	var back: KitCycle.State = KitCycle.kept()
	_check("He can stop in the middle of a pick", back != null and back.to_save() == of.to_save(), "%s" % [back.to_save() if back else {}])
	_check("The level and the lesson are in his file", meta.cycle_level == 1 and meta.cycle_keeps == &"masons", "%d %s" % [meta.cycle_level, meta.cycle_keeps])


func _go(of: KitCycle.State) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	scene = KitMapLayout.scene_of(KitCycle.map_of(of))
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
	menu.cycle.begin(of)
	if run.cycle.days:
		run.cycle.days.end()
	menu._shut()
	await _ticks(40)
	_quiet()


func _check_fight() -> void:
	meta.wipe()
	for one in KitTree.stations().stations:
		meta.stations_held.append(one.id)
	KitTree.buy(&"earth", &"push")
	var of: KitCycle.State = _fresh_state(6)
	KitRogue.take_first(of, &"meteor")
	of.gains = [&"meteor.cairn", &"meteor.harder", &"meteor.harder", &"meteor.wide"]
	of.ways = [&"slide"]
	KitRogue.go_to(of, &"lake.usual")
	of.part = KitCycle.Part.FIGHT
	await _go(of)
	var plain: float = (load("res://data/tuning/kits/kit_meteor_tuning.tres") as KitMeteorTuning).radius_base
	_check("He has the one kit he has, as he has made it", run.owned_kits() == [run.meteor()] and run.meteor().known.get(&"cairn", false) and run.meteor().step == 2
			and run.meteor().has_way(&"slide") and run.meteor().tuning.radius_base > plain, "%s step %d %s" % [run.owned_kits().size(), run.meteor().step, run.meteor().ways])
	_check("What he bought in the campaign isn't there", not run.earth().owned and run.story.chapter == null, "")
	_check("And nothing new comes by itself", run.progress._next().is_empty(), "")
	_check("Its place stands where he picked it", run.story.station.id == &"lake" and of.place() == &"lake", "")
	for stone in run.outposts:
		stone.hurt(99999.0, stone.global_position)
	await _ticks(30)
	_check("With its Fortresses down he still has that one, whatever he has Held on Braize", run.outposts.all(func(stone: KitFoeStone) -> bool: return stone.is_down) and run.owned_kits() == [run.meteor()],
			"%s" % [run.owned_kits().map(func(kit: Kit) -> StringName: return kit.id)])


func _check_hold() -> void:
	var of: KitCycle.State = _fresh_state(6)
	KitRogue.take_first(of, &"summon")
	of.gains.append(&"summon.call")
	of.route = [&"lake"]
	of.part = KitCycle.Part.HOLD
	await _go(of)
	_check("On Braize the same", run.cycle.hold != null and run.owned_kits() == [run.summon()] and run.summon().known.get(&"call", false) and not run.summon().known.get(&"sling", false), "%s" % [run.summon().known])


func _see() -> void:
	await process_frame
	await process_frame
	tall[menu.asks] = maxf(tall.get(menu.asks, 0.0), (menu._column.get_parent() as Control).size.y)


func _check_screens() -> void:
	meta.wipe()
	scene = RUN
	run.queue_free()
	await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	menu = run.get_node(^"KitMenu")
	await _ticks(30)
	var pick := func(index: int) -> void:
		menu._held = 0.0
		menu.press(index)
		await _see()
	await pick.call(1)
	_check("From the start screen", menu.asks == &"cycle" and menu._rows.size() == 3, "%s %d" % [menu.asks, menu._rows.size()])
	await pick.call(0)
	_check("A kit", menu.asks == &"cycle_kit" and menu._rows.size() == 3, "%s %d" % [menu.asks, menu._rows.size()])
	await pick.call(0)
	_check("One of three, or three others, once", menu.asks == &"cycle_gets" and menu._rows.size() == 5, "%s %d" % [menu.asks, menu._rows.size()])
	var seen: Array[StringName] = KitCycle.kept().gets.duplicate()
	await pick.call(3)
	_check("Three others: none of those, and no more of it", KitCycle.kept().gets.size() == 3 and not KitCycle.kept().gets.any(seen.has) and menu._rows.size() == 4 and KitCycle.kept().others == 0, "%s then %s, %d rows" % [seen, KitCycle.kept().gets, menu._rows.size()])
	_check("It costs him no pick", KitCycle.kept().owed == KitCycle.TUNING.run_gets_first, "%d" % KitCycle.kept().owed)
	await pick.call(0)
	await pick.call(0)
	_check("Where", menu.asks == &"cycle_next" and menu._rows.size() == 4, "%s %d" % [menu.asks, menu._rows.size()])
	var of: KitCycle.State = KitCycle.kept()
	menu.campaign.start()
	await _see()
	_check("One he is in the middle of stands on the start screen", KitCycle.kept() != null, "")
	var past_edge: Array[String] = []
	for row in menu._rows.slice(0, 3):
		var words: Control = row.get_child(0)
		if words.position.y + words.get_combined_minimum_size().y > row.size.y:
			past_edge.append("%d of %d" % [words.position.y + words.get_combined_minimum_size().y, row.size.y])
	_check("None of the three has words past its edge", past_edge.is_empty(), ", ".join(past_edge))
	# All of it at the end, with everything there can be.
	of.route = [&"lake", &"pass", &"night", &"eleven", &"ferry"]
	of.lived = [900, 1100, 1400, 1900, 2500]
	of.years = [300, 140, 60, 9]
	of.held = [100, 100, 100, 100]
	of.at = 4
	of.people = 2500
	of.level = 1
	of.ever = [&"fused_skater", &"fused_diver", &"fused_lifter"]
	for i in 14:
		of.owed = 2
		KitRogue._offer(of)
		if not of.gets.is_empty():
			KitRogue.take(of, of.gets[0])
	for lesson in KitCycle.LESSONS:
		of.lessons[lesson] = 2
	of.part = KitCycle.Part.DONE
	KitRogue.finish(of)
	menu.cycle._done(of)
	await _see()
	_check("At the end: a lesson to keep, once more, the start screen", menu.asks == &"cycle_done" and menu._rows.size() == 3, "%d" % menu._rows.size())
	await pick.call(0)
	_check("Which lesson", menu.asks == &"cycle_keeps" and menu._rows.size() == KitCycle.LESSONS.size(), "%d" % menu._rows.size())
	await pick.call(2)
	_check("It is kept, and asked once", meta.cycle_keeps == KitCycle.LESSONS[2] and menu.asks == &"cycle_done" and menu._rows.size() == 2, "%s %d" % [meta.cycle_keeps, menu._rows.size()])
	menu.cycle.ask()
	await _see()
	_check("Still that screen until he leaves it", menu.asks == &"cycle_done", "%s" % menu.asks)
	meta.keep_cycle({})
	menu.cycle.ask()
	await _see()
	_check("With a level open, a row for it", menu._rows.size() == 4, "%d" % menu._rows.size())
	_check("Every screen of it fits", tall.values().max() <= HIGHEST, "%s" % [tall])
