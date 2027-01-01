extends "res://tools/checks/p2_41_base.gd"
## P2-76 (spec v1.90): back at a station he has Held. Where he can go back to
## and what else he can do without there, what that changes in a run, what is
## kept, the memory that comes back, and a tester's way in.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_76_checks.gd

const WINDOW_HIGH := 720.0

var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var hud: KitHud
var menu: KitMenu


func _run() -> void:
	_check_words()
	await _check_ways()
	await _check_rules()
	await _check_kept()
	await _check_memory()
	await _check_talk()
	await _check_try()
	print("")
	print("MANUAL  Whether two things to do without at once is fun or only more, and whether a memory is worth going back for.")


## At this station with so many of the nine Held, back there without what
## another of them takes, or for the first time.
func _at(id: StringName, without: StringName = &"", held: int = 9, only_try: bool = false) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	var station: KitStation = tuning.station(id)
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	hud = run.get_node(^"KitHud")
	menu = run.get_node(^"KitMenu")
	Cycle.director().next_seed = 76
	await process_frame
	menu._shut()
	if not only_try:
		meta.stations_held.assign(tuning.stations.slice(0, held).map(func(one: KitStation) -> StringName: return one.id))
	run.story.begin(station, only_try, tuning.station(without))
	await _ticks(6)
	_quiet(taln.home)


func _end(held: bool) -> void:
	run._end(Cycle.Outcome.HELD if held else Cycle.Outcome.CLOSED)
	await _until_screen(&"end")


func _until_screen(which: StringName) -> void:
	for i in 720:
		await physics_frame
		if menu.asks == which:
			menu._held = 0.0
			return


func _press(index: int) -> void:
	menu._held = 0.0
	menu.press(index)
	menu._held = 0.0


func _ids(which: Array[KitStation]) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(which.map(func(one: KitStation) -> StringName: return one.id))
	return out


func _check_words() -> void:
	var missing: Array[String] = []
	for one in tuning.stations:
		if one.rule in KitStory.ONLY_THERE:
			continue
		if not KitText.ALSO.has(one.id) or (KitText.ALSO[one.id] as Array).size() != 2 or not KitIcons.has(KitText.STATIONS[one.id].icon):
			missing.append(String(one.id))
	_check("Words: everything he can do without has a name, a line and a picture", missing.is_empty(), ", ".join(missing))
	missing.clear()
	for id in KitTalkText.memories():
		if KitTalkText.pieces(StringName("back." + id)).is_empty():
			missing.append(String(id))
	_check("Words: they have something to say about every memory that comes back, and about going back",
			missing.is_empty() and KitTalkText.pieces(&"again.begin").size() >= 4, ", ".join(missing))


func _check_ways() -> void:
	meta.wipe()
	await _at(&"shelf", &"", 0)
	_check("Ways: with nothing Held there is nowhere to go back to", run.story.stations_again().is_empty() and not menu.can_go_back(), "")
	meta.stations_held.assign([&"shelf"])
	_check("Ways: with one Held neither, for there is nothing else he knows", run.story.stations_again().is_empty(), "")
	meta.stations_held.assign([&"shelf", &"watch"])
	_check("Ways: with two he can do without the one's thing at the other", _ids(run.story.stations_again()) == [&"shelf", &"watch"]
			and _ids(run.story.things_for(tuning.station(&"shelf"))) == [&"watch"] and menu.can_go_back(), "%s" % [_ids(run.story.stations_again())])
	meta.stations_held.assign([&"shelf", &"gates"])
	_check("Ways: the walls stay at The Gates", _ids(run.story.stations_again()) == [&"gates"], "%s" % [_ids(run.story.stations_again())])
	meta.stations_held.assign(_ids(tuning.stations))
	var wrong: Array[String] = []
	var ways: int = 0
	for one in tuning.stations:
		var things: Array[KitStation] = run.story.things_for(one)
		ways += things.size()
		if things.has(one) or _ids(things).has(&"gates"):
			wrong.append(String(one.id))
	_check("Ways: with all nine Held there are 62, none twice the same", ways == 62 and wrong.is_empty(), "%d %s" % [ways, wrong])
	_check("Ways: in the dark there is no map left to take from him", not _ids(run.story.things_for(tuning.station(&"descent"))).has(&"quiet_field")
			and not _ids(run.story.things_for(tuning.station(&"quiet_field"))).has(&"descent"), "")
	run.story.reset()
	run.hand = null
	menu.ask_story()
	var rows: Array[String] = menu.option_texts()
	# The first is the whole way (P2-81).
	_check("Menu: with all nine Held a row goes back, and beginning over isn't under his thumb",
			rows[1].contains(KitText.STORY_AGAIN) and menu._rows[0].has_focus() and rows[2].contains(KitText.AGAIN_ROW), " | ".join(rows))
	_press(1)
	var asks: bool = menu.asks == &"over" and menu._rows[-1].has_focus()
	_press(1)
	_check("Menu: it asks before it takes his marks away, and a hasty press keeps them", asks and menu.asks == &"story" and meta.stations_held.size() == 9, "")
	_press(2)
	rows = menu.option_texts()
	var says: String = _texts(menu)
	_check("Menu: he picks a station, and sees what each takes from him", menu.asks == &"again" and rows.size() == 10
			and run.story.tuning.stations.all(func(one: KitStation) -> bool: return says.contains(KitText.TAKES[one.id])), " | ".join(rows))
	meta.stations_again[&"shelf"] = [&"descent"]
	menu.ask_again()
	_check("Menu: or how much he has Held it without", " ".join(menu.option_texts()).contains(KitText.AGAIN_DONE % [KitText.station(&"shelf").name, 1, 7]), " | ".join(menu.option_texts()))
	_press(0)
	rows = menu.option_texts()
	_check("Menu: then what he does without there, with those he has Held marked", menu.asks == &"also" and rows.size() == 8
			and rows.any(func(text: String) -> bool: return text.contains(KitText.ALSO_HELD % KitText.ALSO[&"descent"][0])) and menu._rows[0].has_focus(), " | ".join(rows))
	meta.stations_again[&"shelf"] = [&"watch", &"quiet_field"]
	menu.ask_also(tuning.station(&"shelf"))
	_check("Menu: his thumb is on the first he hasn't done yet", menu._rows[2].has_focus(), "")
	_press(0)
	await _ticks(3)
	_check("Menu: and it begins", run.story.is_again() and run.story.station.id == &"shelf" and run.story.also.id == &"watch" and not paused, "")
	tuning.again_on = false
	menu.ask_story()
	_check("Menu: one switch takes it away", not " ".join(menu.option_texts()).contains(KitText.AGAIN_ROW), "")
	tuning.again_on = true
	# The most there can be on each of them.
	root.size = Vector2i(1280, 720)
	var fits: Array[String] = []
	for one in tuning.stations:
		meta.stations_again[one.id] = _ids(run.story.things_for(one))
	meta.memories_given = KitTalkText.memories()
	meta.memories_back = KitTalkText.memories().slice(0, 5)
	meta.memories_back_due = 1
	meta.station_marks = 30
	KitMenu._told_at = 0
	for ask: Callable in [menu.ask_story, menu.ask_again, menu.ask_also.bind(tuning.station(&"count")), menu.ask_also.bind(tuning.station(&"count"), true), menu.ask_return]:
		menu._shut()
		ask.call()
		fits.append(await _fits())
	_check("Menu: every row has its picture and room for its line, and every screen fits 720 lines", fits.all(func(one: String) -> bool: return one.is_empty()), str(fits))
	root.size = Vector2i(64, 64)
	menu._shut()


## Empty if the screen fits (as in p2_55).
func _fits() -> String:
	for i in 3:
		await process_frame
	var panel: Control = menu._column.get_parent()
	if panel.size.y > WINDOW_HIGH:
		return "%.0f high" % panel.size.y
	for row in menu._rows:
		if not row.has_meta(&"icon") and not row.has_meta(&"picture"):
			return "no icon: %s" % row.text
		for label: Label in row.find_children("*", "Label", false, false):
			var needs: float = label.get_line_count() * label.get_line_height()
			if label.position.y + needs > row.size.y:
				return "too long: %s" % label.text
			# Its name is over its line, in a row beside a higher one too.
			var box: StyleBox = row.get_theme_stylebox(&"normal")
			if label.text != "%d" % (menu._rows.find(row) + 1) and absf((row.size.y - box.content_margin_bottom) * 0.5 - MenuLook.LINE_DOWN * 0.65) > 3.0:
				return "its name lies on its line: %s" % row.text
	return ""


func _check_rules() -> void:
	meta.wipe()
	await _at(&"shelf", &"descent")
	var story: KitStory = run.story
	_check("Run: both things are gone there, each by its own station's numbers", story.has_rule(KitStation.Rule.FOOTING) and story.has_rule(KitStation.Rule.SIGHT)
			and not story.has_rule(KitStation.Rule.SLEEP) and story.by(KitStation.Rule.FOOTING).id == &"shelf" and story.by(KitStation.Rule.SIGHT).id == &"descent"
			and story.dark != null and not story.shows(Vector3(0, 0, -70)), "")
	_check("Run: he has all his kits from the start, with all they could do, and nothing more comes", run.owned_kits().size() == 4
			and run.owned_kits().all(func(kit: Kit) -> bool: return story.abilities_of(kit).all(func(one: StringName) -> bool: return kit.knows(one)))
			and run.progress._next().is_empty() and story._gift_left < 0.0, "%d kits, next %s" % [run.owned_kits().size(), run.progress._next()])
	_check("Run: more of them come, and their stones take more", is_equal_approx(story.crowd(), story.station.crowd * tuning.again_crowd * story.station.again_crowd * story.also.also_crowd)
			and is_equal_approx(story.stones(), story.station.stones * tuning.again_stones * story.station.again_stones) and tuning.again_crowd > 1.0 and tuning.again_stones > 1.0, "")
	_check("Run: it says both on cards", hud._cards.size() + int(hud._card_left > 0.0) >= 2, "%d" % hud._cards.size())
	run.landed_hard.emit(taln.global_position, 20.0, 0)
	_check("Run: where he comes down there is a hole", story.holes.size() == 1 and is_equal_approx(story.holes[0].ring.scale.x, story.station.hole_radius), "")

	await _at(&"descent", &"shelf")
	run.landed_hard.emit(taln.global_position, 20.0, 0)
	story = run.story
	_check("Run: and in the dark, as wide as on the Shelf", story.dark != null and story.holes.size() == 1
			and is_equal_approx(story.holes[0].ring.scale.x, tuning.station(&"shelf").hole_radius), "")

	await _at(&"watch", &"quiet_field")
	story = run.story
	run._ring(run.walker, 3, taln.global_position + Vector3(0, 0, -60), 2.0)
	await _ticks(2)
	var from: Vector3 = swarm.get_enemy_position(run.everyone()[0])
	story.pick_wave_place()
	_check("Run: without his map he sees them near him only, and they still come up their road", not story.shows(from) and story.shows(taln.global_position + Vector3(0, 0, -5))
			and story.wave_place == -1 and not story.tells_of_well(), "")

	await _at(&"gates", &"parting")
	run._ring(run.walker, 20, Vector3(0, 0, -60), 6.0)
	await _ticks(2)
	var ghosts: int = Array(run.everyone()).filter(func(slot: int) -> bool: return swarm.get_enemy_type(slot).id == KitStory.NOT_THERE).size()
	_check("Run: half of them aren't there at The Gates, and the walls still move", ghosts == 10 and run.gates != null, "%d of 20" % ghosts)

	await _at(&"quiet_field", &"muster")
	_check("Run: soldiers fall within seconds and cost half, by The Muster's numbers", is_equal_approx(run.story.unit_seconds(), tuning.station(&"muster").unit_seconds)
			and is_equal_approx(run.story.unit_cost(10.0), 10.0 * tuning.station(&"muster").unit_cost), "")

	await _at(&"shelf", &"stair")
	story = run.story
	story.kit_left = tuning.station(&"stair").kit_warning - 0.05
	var before: Kit = run.hand
	await _ticks(3)
	var told: bool = story.next_kit != null
	story.kit_left = 0.0
	await _ticks(4)
	_check("Run: his kits change without him on the Shelf too", told and run.hand != before and is_equal_approx(story.kit_left, tuning.station(&"stair").kit_seconds)
			or absf(story.kit_left - tuning.station(&"stair").kit_seconds) < 0.2, "%s, %.1f s" % [run.hand.id, story.kit_left])
	hud._process(0.1)
	_check("Run: and have no names", not _texts(hud).contains(KitText.NAMES[run.hand.id]), "")
	var told_to: Array[String] = [run.aim_text()]
	await _at(&"muster", &"stair")
	told_to.append(run.aim_text())
	for i in 2:
		run.outposts[i].is_down = true
		told_to.append(run.aim_text())
	_check("Run: what he has to break is counted right without names, on every map", told_to == [KitText.NAMELESS[&"one"], KitText.NAMELESS[&"three"], KitText.NAMELESS[&"others"], KitText.NAMELESS[&"other"]], "%s" % [told_to])

	await _at(&"shelf")
	_check("Run: on his first time there nothing of this is so", not run.story.is_again() and run.owned_kits().size() == 1 and is_equal_approx(run.story.crowd(), run.story.station.crowd), "")


func _texts(of: Node) -> String:
	var out: Array[String] = []
	for label: Node in of.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			out.append((label as Label).text)
	return " | ".join(out)


func _check_kept() -> void:
	meta.wipe()
	await _at(&"shelf", &"watch")
	await _end(false)
	_check("Kept: a run he didn't Hold is a mark and no more", meta.station_marks == 1 and meta.stations_again.is_empty() and meta.memories_back_due == 0, "")
	_check("Kept: again is the same again", menu.option_texts()[0].contains(KitText.AGAIN), menu.option_texts()[0])
	await _at(&"shelf", &"watch")
	await _end(true)
	_check("Kept: what he Held it without, once, and no station twice", meta.stations_again == {&"shelf": [&"watch"]} and meta.stations_held.size() == 9 and meta.memories_due == 0,
			"%s" % [meta.stations_again])
	_check("Kept: with nothing given up nothing comes back", meta.memories_back_due == 0 and run.story.talk.memories_to_come_back().is_empty(), "")
	meta.memories_given.assign([&"horse"])
	meta.mark_station(&"shelf", true, &"watch")
	var twice: int = meta.memories_back_due
	meta.mark_station(&"shelf", true, &"descent")
	meta.take_memory_back(&"horse")
	meta.save()
	meta.load_state()
	_check("Kept: the same thing twice brings nothing, another one does, and a file has it all", twice == 0 and meta.memories_back == [&"horse"] and meta.memories_back_due == 0
			and meta.stations_again.get(&"shelf") == [&"watch", &"descent"] and meta.forgotten().is_empty() and meta.memories_given == [&"horse"], "%s %s" % [meta.stations_again, meta.memories_back])
	meta.begin_story_again()
	_check("Kept: begun over, none of it is left", meta.stations_again.is_empty() and meta.memories_back.is_empty(), "")


func _check_memory() -> void:
	meta.wipe()
	meta.memories_given.assign([&"horse", &"roof", &"sword", &"bread"])
	await _at(&"watch", &"shelf")
	var step: int = run.meteor().step
	await _end(true)
	_press(0)
	var rows: Array[String] = menu.option_texts()
	_check("Memory: after it one of the last he gave up comes back, his choice", menu.asks == &"return" and rows.size() == run.story.talk.tuning.memories_shown
			and rows[-1].contains(KitTalkText.TOPICS[&"bread"].memory), " | ".join(rows))
	var id: StringName = run.story.talk.memories_to_come_back()[0]
	_press(0)
	_check("Memory: then he picks one of two ways for that station's kit (P2-95)", menu.asks == &"knack", menu.asks)
	_press(0)
	_check("Memory: he has it, and is asked no more", meta.memories_back == [id] and menu.asks == &"story" and not meta.forgotten().has(id)
			and _texts(menu).contains(KitText.CAME_BACK % KitTalkText.TOPICS[id].memory) and not (KitText.GIVEN % ", ".join(meta.forgotten())).contains(String(id)), "%s" % [meta.memories_back])
	menu._shut()
	await _at(&"watch", &"descent")
	_check("Memory: his kit hits as hard as before", run.meteor().step == step and step == 2, "%d" % run.meteor().step)


func _check_talk() -> void:
	meta.wipe()
	meta.memories_given.assign([&"horse", &"roof"])
	meta.memories_back.assign([&"horse"])
	await _at(&"watch", &"shelf")
	var talk: KitTalk = run.story.talk
	_check("Talk: they say something else than on the first time there", talk._due.any(func(one: Dictionary) -> bool: return one.name == &"again.begin")
			or talk._name == &"again.begin", "")
	var said: Array[StringName] = []
	var all: int = KitTalkText.pieces(&"back.horse").size()
	for i in all:
		said.append(talk._aside())
		KitTalk.pick(said[-1])
	_check("Talk: what came back is the first thing he talks about, every piece of it once", said.count(&"back.horse") == all and talk._aside() != &"back.horse", "%s" % [said])
	var pools: Array[StringName] = []
	for i in 60:
		talk._turn = i
		var pool: StringName = talk._aside()
		if pool != &"" and not pools.has(pool):
			pools.append(pool)
	_check("Talk: he no longer asks about it, only about what is still gone", not pools.has(&"after.horse") and pools.has(&"after.roof"), "%s" % [pools])


func _check_try() -> void:
	meta.wipe()
	await _at(&"shelf", &"", 0)
	run.story.reset()
	run.hand = null
	menu.ask_try()
	_press(3)
	var rows: Array[String] = menu.option_texts()
	_check("Try: a tester picks a station and may add a thing", menu.asks == &"also" and rows[0].contains(KitText.ALSO_NOTHING) and menu._rows[0].has_focus() and rows.size() == 8, " | ".join(rows))
	_check("Try: a kit he wouldn't have yet isn't missed", not _ids(run.story.things_for(tuning.station(&"shelf"), true)).has(&"muster")
			and not _ids(run.story.things_for(tuning.station(&"shelf"), true)).has(&"stair"), "")
	menu._shut()
	await _at(&"quiet_field", &"shelf", 0, true)
	_check("Try: he has what the stations before it give, from the start", run.owned_kits().size() == 4 and run.summon().owned, "%d" % run.owned_kits().size())
	await _end(true)
	_check("Try: nothing of it is kept", meta.stations_held.is_empty() and meta.stations_again.is_empty() and meta.station_marks == 0, "")
	menu._shut()
	paused = false
