extends "res://tools/checks/p2_41_base.gd"
## P2-177 checks: the Final Desolation (spec v2.88). In which order he goes to the nine, one
## Well for all of them, what comes down and it goes on, how much harder each is, what he
## gets and gives up, the question when the Well is dark, both answers, what is kept, its
## screens, and that none of it is anywhere else.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_177_checks.gd

const HIGHEST := 720.0

var menu: KitMenu
var tall: Dictionary[StringName, float] = {}


func _run() -> void:
	KitTree.tuning.on = true
	root.size = Vector2i(1280, 720)
	_check_order()
	_check_offers()
	_check_kept()
	_check_found()
	await _check_place()
	await _check_fused()
	await _check_through()
	await _check_question()
	await _check_yes()
	await _check_nothing_left()
	await _check_clast_there()
	await _check_screens()
	await _check_elsewhere()
	print("\nMANUAL  How the question looks over a dark Well, and the Well as it burns again after a no.")


func _held_all() -> void:
	meta.wipe()
	for one in KitTree.stations().stations:
		meta.stations_held.append(one.id)


## A state whose place is that one.
func _at(id: StringName, legs: int = 0) -> KitFinal.State:
	var of := KitFinal.fresh()
	of.legs = legs
	of.dice = 1
	while KitFinal.place(of).id != id:
		of.dice += 1
	return of


func _go(of: KitFinal.State) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	scene = KitMapLayout.scene_of(KitFinal.place(of).map)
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
	menu.final.begin(of)
	await _ticks(6)
	_quiet()


func _check_order() -> void:
	var of := KitFinal.fresh()
	of.dice = 7
	var twice: int = 0
	for time in 6:
		var seen: Array[StringName] = []
		for i in 9:
			seen.append(KitFinal.place(of, time * 9 + i).id)
		var all: Dictionary = {}
		for id in seen:
			all[id] = true
		if all.size() != 9:
			twice += 1
	_check("All nine before any of them comes again", twice == 0, "")
	var beside: int = 0
	for dice in 40:
		of.dice = dice
		for i in 30:
			beside += int(KitFinal.place(of, i).id == KitFinal.place(of, i + 1).id)
	_check("Never the same one twice in a row", beside == 0, "%d" % beside)
	of.dice = 7
	var first: StringName = KitFinal.place(of).id
	of.dice = 8
	var other: bool = false
	for dice in range(8, 20):
		of.dice = dice
		other = other or KitFinal.place(of).id != first
	_check("Another order each time", other, first)


func _check_offers() -> void:
	_held_all()
	KitTree.buy(&"meteor", &"cairn")
	KitTree.buy(&"meteor", KitTree.WIDE)
	KitTree.buy(&"meteor", KitKnack.SLIDE)
	var of := KitFinal.fresh()
	of.well = 0.5
	of.offer = KitFinal.offers_for(of, KitTree.KITS)
	_check("Three to pick from, the Well among them", of.offer.size() == 3 and of.offer.has(KitFinal.WELL), "%s" % [of.offer])
	KitFinal.take(of, KitFinal.WELL)
	_check("A third of it comes back", is_equal_approx(of.well, 0.5 + KitFinal.TUNING.well_more) and of.offer.is_empty(), "%.2f" % of.well)
	KitFinal.take(of, &"earth.push")
	_check("Or something for a kit that he hasn't bought", KitFinal.rank(&"earth", &"push", of) == 1 and KitTree.rank(&"earth", &"push") == 0, "")
	var asks: Array[StringName] = KitFinal.asks_for(of, KitTree.KITS)
	_check("What he can give up: three things he has, the dearest among them", asks.size() == 3 and asks[0] == &"meteor.slide", "%s" % [asks])
	var did: Dictionary[StringName, int] = {}
	var others: Array[StringName] = []
	for id in KitFinal.things(of, KitTree.KITS):
		if id != &"meteor.slide" and others.size() < 2 and KitFinal.asks_for(of, KitTree.KITS).size() == 3 and not KitTree.is_needed(StringName(String(id).get_slice(".", 0)), StringName(String(id).get_slice(".", 1)), KitFinal.rank.bind(of)):
			others.append(id)
			did[id] = KitFinal.TUNING.asks_from
	asks = KitFinal.asks_for(of, KitTree.KITS, did)
	_check("And two that did something for him, before any he has no use for", asks.size() == 3 and asks.has(others[0]) and asks.has(others[1]), "%s of %s" % [asks, others])
	of.lost.append(&"meteor.slide")
	_check("Without it he hasn't got it", KitFinal.rank(&"meteor", KitKnack.SLIDE, of) == 0, "")
	var back: bool = false
	for legs in range(1, 12):
		of.legs = legs
		of.well = 0.9
		back = back or KitFinal.offers_for(of, KitTree.KITS).has(KitFinal.COMES_BACK)
	_check("It can come back to him later", back, "")
	KitFinal.take(of, KitFinal.COMES_BACK)
	_check("And is his again", KitFinal.rank(&"meteor", KitKnack.SLIDE, of) == 1, "")
	_check("The campaign's tree is as he left it", meta.tree.size() == 3, "%s" % [meta.tree])


func _check_kept() -> void:
	_held_all()
	var of := KitFinal.fresh()
	of.legs = 3
	of.well = 0.61
	of.seconds = 400.0
	of.lost = [&"meteor.cairn"]
	of.gains = [&"earth.push", &"earth.harder", &"earth.harder"]
	of.offer = [&"well", &"plague.spores"]
	KitFinal.keep(of)
	meta.load_state()
	var back: KitFinal.State = KitFinal.kept()
	_check("He can stop and go on later", back != null and back.legs == 3 and is_equal_approx(back.well, 0.61) and back.years() == of.years() and back.lost == of.lost and back.gains == of.gains
			and back.offer == of.offer and back.dice == of.dice, "%s" % [back.to_save() if back else {}])
	meta.end_final(120, 4)
	meta.end_final(80, 9)
	_check("Its end keeps his longest, and there is none to go on with", KitFinal.kept() == null and meta.final_best == 120 and meta.final_places == 4 and meta.final_times == 2, "%d %d" % [meta.final_best, meta.final_places])


## What a bug hunt found (2027-01-01).
func _check_found() -> void:
	_held_all()
	KitTree.buy(&"earth", &"push")
	KitTree.buy(&"earth", &"walk")
	KitTree.buy(&"earth", KitKnack.BURST)
	var of := KitFinal.fresh()
	_check("He can't give up what something else of his needs", not KitFinal.asks_for(of, KitTree.KITS).has(&"earth.push") and KitFinal.asks_for(of, KitTree.KITS).has(&"earth.burstwall"), "%s" % [KitFinal.asks_for(of, KitTree.KITS)])
	KitFinal.keep(of)
	KitTree.take_all_back()
	_check("Points he moves later are for the campaign: here he has what he began with", KitFinal.rank(&"earth", &"push", KitFinal.kept()) == 1 and KitTree.rank(&"earth", &"push") == 0, "")
	of.seconds = 300.0
	KitFinal.keep(of)
	meta.begin_story_again()
	_check("The story from the beginning leaves it alone", KitFinal.kept() != null, "")
	meta.wipe()
	_check("A file that is wiped has none", KitFinal.kept() == null, "")


func _check_place() -> void:
	_held_all()
	KitTree.buy(&"meteor", &"cairn")
	KitTree.buy(&"meteor", KitTree.WIDE)
	KitTree.buy(&"meteor", KitTree.HARDER)
	var of: KitFinal.State = _at(&"gates", 3)
	of.well = 0.4
	await _go(of)
	_check("A place of it: that station with what he does without there", run.story.final != null and run.story.station.id == &"gates" and run.story.chapter == null, "")
	_check("The Well is as the last place left it", is_equal_approx(run.well_health, run.tuning.well_health * 0.4), "%.0f" % run.well_health)
	_check("All four kits, each with what he bought", run.owned_kits().size() == 4 and run.meteor().known.get(&"cairn", false) and not run.earth().known.get(&"push", false)
			and run.meteor().step == run.earth().step + 1, "")
	_check("Nothing new comes by itself", run.progress._next().is_empty() and run.progress.is_settled(), "")
	var here: float = run.story.final.crowd()
	of.legs += 5
	_check("More of them come the farther he is, and they take more", run.story.final.crowd() > here * 1.3 and run.story.final.tougher() > 1.0, "%.2f to %.2f" % [here, run.story.final.crowd()])
	of.legs -= 5
	for hard in 3:
		PlaySettings.hard = hard
		await _go(_at(&"gates", 2))
		_check("As hard for everybody, whatever he has set (%d)" % hard, is_equal_approx(run.taln().takes, run.story.taken() * run.tuning.hard_taken[KitFinal.TUNING.hard]) and run.how_hard() == KitFinal.TUNING.hard, "%.2f" % run.taln().takes)
	PlaySettings.hard = 1
	_check("What the HUD says is years", run.story.final.shown().icon == &"years", "%s" % [run.story.final.shown()])


## Fused come down his roads from a few places on, and nobody gets in for nothing.
func _check_fused() -> void:
	var from: int = KitFinal.TUNING.fused_from
	await _go(_at(&"gates", from - 1))
	run.story.final._next_fused = 0.01
	await _ticks(5)
	_check("No Fused at his first places", run.fused.ones.is_empty(), "%d" % run.fused.ones.size())
	var of: KitFinal.State = _at(&"gates", from + KitFinal.TUNING.fused_lights_after)
	of.well = 1.0
	await _go(of)
	run.story.final._next_fused = 0.01
	await _ticks(5)
	_check("Then one comes, with more lights the farther he is", run.fused.ones.size() == 1 and run.fused.ones[0].lights > KitFinal.TUNING.fused_lights, "%d" % run.fused.ones.size())
	_check("On its way down a road, not at the Well", run.fused.ones[0].at.distance_to(run.well_at()) > 20.0, "%.0f" % run.fused.ones[0].at.distance_to(run.well_at()))
	run.story.final._next_fused = 0.01
	await _ticks(5)
	run.story.final._next_fused = 0.01
	await _ticks(5)
	_check("Never more at once than that", run.fused.ones.size() == KitFinal.TUNING.fused_most, "%d" % run.fused.ones.size())
	run.fused.reset()
	swarm.clear_all()
	await _ticks(3)
	var was: float = run.well_health
	swarm.spawn(run.walker, run.well_at() + Vector3(0.3, 0.0, 0.3), 1.0, 1.0)
	await _ticks(6)
	_check("Whoever gets in costs more than elsewhere", is_equal_approx(was - run.well_health, run.toll_of(run.walker) * KitFinal.TUNING.toll), "%.1f" % (was - run.well_health))
	was = run.well_health
	run._hurt_well(run.stone_blow())
	_check("A Thunderclast's blow is the same everywhere, or the goal counts them wrong", is_equal_approx(was - run.well_health, run.stone_blow()), "%.1f" % (was - run.well_health))


func _check_through() -> void:
	_held_all()
	var of: KitFinal.State = _at(&"watch")
	of.well = 0.8
	await _go(of)
	run._on_stone_fell(run.outposts[0])
	await _until_ended()
	_check("Any one Fortress, and he is through", run.over and of.legs == 1, "over %s, %d" % [run.over, of.legs])
	_check("The Well gets a little back on the way", of.well > 0.8 and of.well <= 1.0, "%.2f" % of.well)
	_check("Then one of three things", menu.asks == &"final_gets" and menu._rows.size() == 4, "%s %d" % [menu.asks, menu._rows.size()])


func _dark() -> void:
	run.got_in_at = run.well_at()
	run._hurt_well(run.well_health + 1.0)
	await process_frame
	await process_frame


func _check_question() -> void:
	_held_all()
	KitTree.buy(&"meteor", &"cairn")
	KitTree.buy(&"meteor", KitTree.WIDE)
	KitTree.buy(&"plague", &"spores")
	var of: KitFinal.State = _at(&"gates")
	await _go(of)
	for i in 12:
		swarm.spawn(run.walker, run.well_at() + Vector3.BACK.rotated(Vector3.UP, i) * 8.0, 1.0, 1.0)
	for i in 12:
		swarm.spawn(run.walker, run.well_at() + Vector3(i - 6.0, 0.0, -60.0), 1.0, 1.0)
	run.wave += 9
	await _ticks(2)
	await _dark()
	_check("The Well is dark: nothing is over, and he is asked", menu.asks == &"break" and not run.over and paused, "%s over %s" % [menu.asks, run.over])
	_check("Three things he could do without, and yes", menu._rows.size() == 4 and menu.option_texts()[3].contains(KitText.FINAL_YES), "%s" % [menu.option_texts()])
	var hud := run.get_node(^"KitHud") as KitHud
	var says: Array = menu.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	_check("Nothing else is on the screen, and both answers say what comes of them", not hud.visible and says.has(menu.final.yes_line(run.story.final.years())) and says.has(KitText.FINAL_NO % roundi(KitFinal.TUNING.well_again * 100.0)), "%s" % [says])
	_check("He is asked for the same three if he leaves", KitFinal.kept().asking == of.asking and of.asking.size() == 3, "%s" % [KitFinal.kept().asking])
	_check("In the words it is about", (menu._column.get_child(0) as Label).text == KitText.FINAL_ASK, (menu._column.get_child(0) as Label).text)
	var before: int = KitFinal.things(of, KitTree.KITS).size()
	menu.press(3)
	_check("No press counts yet: he was in a fight a moment ago", menu.asks == &"break" and menu._held > 1.0, "%.1f" % menu._held)
	menu._held = 0.0
	for code: Key in [KEY_4, KEY_1, KEY_SPACE]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = true
		root.push_input(key)
		await process_frame
	_check("No key he uses in a fight is an answer", menu.asks == &"break" and of.lost.is_empty() and not run.over, "%s %s" % [menu.asks, of.lost])
	_check("He can't get round it by leaving", KitFinal.kept() != null and KitFinal.kept().asked, "")
	menu.press(0)
	await _ticks(3)
	_check("No: on in the same run, without that one", not run.over and not paused and of.lost.size() == 1 and KitFinal.things(of, KitTree.KITS).size() == before - 1, "%s" % [of.lost])
	_check("The HUD is back", hud.visible and of.asking.is_empty(), "")
	_check("The Well burns again, and whoever stood at it is gone", is_equal_approx(run.well_health, run.tuning.well_health * KitFinal.TUNING.well_again) and swarm.query_count_in_radius(run.well_at(), 20.0) == 0, "%.0f, %d" % [run.well_health, swarm.query_count_in_radius(run.well_at(), 20.0)])
	_check("So is everybody else, and the waves begin as they did here", swarm.get_alive_count() == 0 and run.wave == KitFinal.TUNING.waves and run._next_wave > KitFinal.TUNING.rests - 1.0, "%d, wave %d" % [swarm.get_alive_count(), run.wave])
	_check("What he gave up is out of his hands", not run.kit(StringName(String(of.lost[0]).get_slice(".", 0))).known.get(StringName(String(of.lost[0]).get_slice(".", 1)), false), "%s" % [of.lost])


func _check_yes() -> void:
	_held_all()
	KitTree.buy(&"meteor", &"cairn")
	var of: KitFinal.State = _at(&"gates")
	of.seconds = 300.0
	await _go(of)
	await _dark()
	menu._held = 0.0
	menu.press(menu._rows.size() - 1)
	await _until_ended()
	_check("Yes: it is over", run.over and menu.asks == &"end" and KitFinal.kept() == null, "%s" % menu.asks)
	_check("And so many years it was", meta.final_best >= 150 and (menu._column.get_child(0) as Label).text.contains(str(meta.final_best)), "%d" % meta.final_best)


func _check_nothing_left() -> void:
	_held_all()
	var of: KitFinal.State = _at(&"gates")
	await _go(of)
	await _dark()
	await _until_ended()
	_check("With nothing to give there is no question", run.over and menu.asks != &"break", "%s" % menu.asks)


func _check_clast_there() -> void:
	_held_all()
	KitTree.buy(&"meteor", &"cairn")
	KitTree.buy(&"meteor", KitTree.WIDE)
	var which: int = Array(KitFinal.TUNING.goals).find(1)
	var of: KitFinal.State = _at(KitTree.stations().stations[which].id)
	await _go(of)
	_check("Where the Thunderclast has to come down it kneels from the start", not run.breaker.is_shut, "")
	_check("A Fortress is no way through there", not run.story.final.is_through(run.outposts[0]) and run.story.final.is_through(run.breaker), "")
	run.strikes_well = true
	run._next_blow = 0.5
	run.story.final.go_on_without(&"meteor.cairn")
	_check("After a no the one at the Well waits before it strikes again", run._next_blow >= KitFinal.TUNING.blow_after - 0.1, "%.1f" % run._next_blow)


func _see() -> void:
	await process_frame
	await process_frame
	tall[menu.asks] = maxf(tall.get(menu.asks, 0.0), (menu._column.get_parent() as Control).size.y)


func _check_screens() -> void:
	meta.wipe()
	KitTree.stations().try_on = false
	scene = RUN
	run.queue_free()
	await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	menu = run.get_node(^"KitMenu")
	await _ticks(30)
	_check("Shut until he has Held all nine", menu._rows[2].disabled, "")
	KitTree.stations().try_on = true
	menu.campaign.start()
	await process_frame
	_check("Open for a tester", not menu._rows[2].disabled, "")
	_held_all()
	meta.end_final(300, 7)
	menu.final.ask()
	await _see()
	_check("Before it: his kits first while he has points for them, begin and back", menu.asks == &"final" and menu._rows.size() == 3 and menu.option_texts()[0].contains(str(KitTree.points_left())), "%s" % [menu.option_texts()])
	while KitTree.KITS.any(func(kit: StringName) -> bool:
			return (KitTree.ROWS[kit] as Array).any(func(row: Array) -> bool:
				return row.any(func(node: StringName) -> bool: return KitTree.buy(kit, node)))):
		pass
	menu.final.ask()
	await _see()
	_check("With none left only begin and back", KitTree.points_left() > 0 or menu._rows.size() == 2, "%d, %d left" % [menu._rows.size(), KitTree.points_left()])
	var of := KitFinal.fresh()
	of.legs = 12
	of.seconds = 2000.0
	for i in 12:
		of.lost.append([&"plague.harder", &"earth.push", &"meteor.slide"][i % 3])
	of.offer = [&"summon.muster", &"meteor.slide", KitFinal.COMES_BACK]
	menu.final._ask_offer(of)
	await _see()
	menu.final._done(of)
	await _see()
	_check("Every screen of it fits", tall.values().max() <= HIGHEST, "%s" % [tall])


func _check_elsewhere() -> void:
	_held_all()
	scene = RUN
	await _fresh(&"meteor", false)
	_check("In free play there is no question", run.story.final == null, "")
	await _dark()
	await _ticks(4)
	_check("There a dark Well ends it", run.over, "")
