extends "res://tools/checks/p2_41_base.gd"
## P2-81 (spec v1.95): the whole way. All nine places in a row with one Well:
## where it is offered, what is different at each place, what he gives up
## between two of them, what is kept and when it is gone, and his wall at the end.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_81_checks.gd

const WINDOW_HIGH := 720.0

var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var march: KitMarchTuning = load("res://data/tuning/kits/kit_march_tuning.tres")
var hud: KitHud
var menu: KitMenu


func _run() -> void:
	_check_words()
	await _check_offers()
	await _check_menu()
	await _check_places()
	await _check_goes_on()
	await _check_kept()
	await _check_wall()
	print("")
	print("MANUAL  Whether twelve to eighteen minutes in one go are too many, whether giving things up feels like a choice, and the last minute at his wall.")


func _all_held() -> void:
	meta.stations_held.assign(tuning.stations.map(func(one: KitStation) -> StringName: return one.id))
	meta.station_marks = maxi(meta.station_marks, 9)


func _adopt() -> void:
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	hud = run.get_node(^"KitHud")
	menu = run.get_node(^"KitMenu")


## A map with nobody on it yet and its menu shut.
func _map(map: StringName) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(map)) as PackedScene).instantiate()
	root.add_child(run)
	_adopt()
	Cycle.director().next_seed = 81
	await process_frame
	menu._shut()


## On this way, at the place it has come to.
func _on(way: KitMarch.State) -> void:
	await _map(tuning.stations[way.at].map)
	run.story.begin(tuning.stations[way.at], way.only_try, null, way)
	await _ticks(6)
	_quiet(taln.home)


func _until_screen(which: StringName) -> bool:
	for i in 1800:
		await physics_frame
		if menu.asks == which:
			menu._held = 0.0
			return true
	return false


func _press(index: int) -> void:
	menu._held = 0.0
	menu.press(index)
	menu._held = 0.0


func _texts(of: Node) -> String:
	var out: Array[String] = []
	for label: Node in of.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			out.append((label as Label).text)
	return " | ".join(out)


func _check_words() -> void:
	var nine: int = tuning.stations.size()
	_check("Numbers: every place has its goal, its share of them, of their stones and its waves", march.goals.size() == nine and march.crowds.size() == nine
			and march.toughers.size() == nine and march.stones.size() == nine and march.waves.size() == nine
			and Array(march.goals).count(KitMarch.Goal.THUNDERCLAST) == 3 and march.goals[-1] == KitMarch.Goal.THUNDERCLAST, "%s" % [march.goals])
	var missing: Array[String] = []
	var pools: Array[StringName] = [&"way.begin", &"way.held", &"way.deep", &"way.closed"]
	for i in 6:
		pools.append(StringName("way.end%d" % (i + 1)))
	for one in tuning.stations:
		if not one.rule in KitStory.ONLY_THERE:
			pools.append(StringName("way." + one.id))
	for pool in pools:
		if KitTalkText.pieces(pool).size() < 2:
			missing.append(String(pool))
	_check("Words: they have something to say at every turn of it, twice over", missing.is_empty() and KitTalkText.pieces(&"way.held").size() >= 8, ", ".join(missing))
	_check("Words: its row has a picture", KitIcons.has(&"march"), "")


func _check_offers() -> void:
	meta.wipe()
	var wrong: Array[String] = []
	var kits: Dictionary[StringName, int] = {}
	for dice in 60:
		var way := KitMarch.State.new()
		way.dice = dice
		for i in tuning.stations.size() - 1:
			way.at = i + 1
			KitMarch._offer(way, tuning)
			var left: int = KitMarch.things_left(way, tuning).size()
			var things: Array = way.offer.map(func(one: Array) -> StringName: return one[0])
			var hits: Array = way.offer.map(func(one: Array) -> StringName: return one[1])
			if things.size() != mini(march.things, left) and things.size() != left - 1:
				wrong.append("%d of %d at %d" % [things.size(), left, i + 1])
			if things.has(&"gates") or things.any(func(id: StringName) -> bool: return way.without.has(id) or things.count(id) > 1) or hits.any(func(id: StringName) -> bool: return hits.count(id) > 1):
				wrong.append("%s at %d" % [way.offer, i + 1])
			if things.has(tuning.stations[way.at].id) and left > 1:
				wrong.append("%s is taken there anyway" % things)
			var again: Array[Array] = way.offer.duplicate(true)
			KitMarch._offer(way, tuning)
			if again != way.offer:
				wrong.append("rolled again")
			KitMarch._take(way, dice % way.offer.size())
			kits[way.gains[-1]] = kits.get(way.gains[-1], 0) + 1
		if way.without.size() != 8 or not KitMarch.things_left(way, tuning).is_empty():
			wrong.append("%d in the end" % way.without.size())
	_check("Offers: three things he still has, each with another kit, none the next place takes anyway; all eight are gone by the last place", wrong.is_empty() and kits.size() == 4, "%s %s" % [wrong.slice(0, 4), kits])
	var one: KitMarch.State = KitMarch.fresh(tuning, 5)
	one.offer.assign([[&"count", &"earth"]])
	one.well = 0.43
	one.seconds = 321.5
	one.hand = &"plague"
	meta.keep_march(one.to_save(), {})
	meta.save()
	meta.march = {}
	meta.load_state()
	var back: KitMarch.State = KitMarch.kept()
	_check("Offers: the way is the same out of its file", back != null and back.to_save() == one.to_save() and back.offer == one.offer and back.without == one.without, "%s" % [meta.march])


func _check_menu() -> void:
	meta.wipe()
	await _map(&"two")
	meta.stations_held.assign(tuning.stations.slice(0, 8).map(func(one: KitStation) -> StringName: return one.id))
	menu.ask_story()
	var early: bool = " ".join(menu.option_texts()).contains(KitText.MARCH_ROW)
	_all_held()
	menu.ask_story()
	_check("Menu: it is there once all nine are Held, first of the rows", not early and menu.option_texts()[0].contains(KitText.MARCH_ROW) and menu._rows[0].has_focus(), " | ".join(menu.option_texts()))
	_press(0)
	_check("Menu: with nothing begun he begins at the first place", menu.asks == &"march" and menu.option_texts().size() == 2 and menu.option_texts()[0].contains(KitText.STATIONS[&"shelf"].name), " | ".join(menu.option_texts()))
	var on: KitMarch.State = KitMarch.fresh(tuning, 7)
	var third: KitMarch.State = KitMarch.fresh(tuning, 6)
	meta.keep_march(on.to_save(), third.to_save())
	meta.march_far = 7
	menu.ask_march()
	_check("Menu: on one he goes on from where he is, or again from its last third, or begins over", menu.option_texts().size() == 4
			and menu.option_texts()[0].contains(KitText.STATIONS[&"stair"].name) and menu.option_texts()[1].contains(KitText.STATIONS[&"muster"].name)
			and _texts(menu).contains(KitText.MARCH_FAR % 7), " | ".join(menu.option_texts()))
	_press(2)
	var asks: bool = menu.asks == &"march_over" and menu._rows[-1].has_focus()
	_press(1)
	_check("Menu: it asks before that is gone", asks and menu.asks == &"march" and not meta.march.is_empty(), "")
	meta.march_times = 2
	meta.march_best = 754.0
	meta.memories_given = KitTalkText.memories()
	meta.memories_back = KitTalkText.memories().slice(0, 5)
	var offered: KitMarch.State = KitMarch.fresh(tuning, 5)
	offered.at = 6
	# Those with the longest lines.
	offered.offer = [[&"muster", &"plague"], [&"stair", &"earth"], [&"descent", &"summon"]] as Array[Array]
	# The longest of the talks there is room for.
	run.story.begin(tuning.stations[0], true, null, KitMarch.fresh(tuning, 0, true))
	await _ticks(3)
	root.size = Vector2i(1280, 720)
	var fits: Array[String] = []
	run.got_in = 200
	run.got_in_far = 150
	run.well_health = 0.0
	for ask: Callable in [menu.ask_story, menu.ask_march, menu.ask_march_over, menu.ask_march_try, menu.ask_without.bind(offered, false), menu._march_ended.bind(false), menu._march_ended.bind(true)]:
		menu._shut()
		ask.call()
		fits.append(await _fits())
	for piece: Array in KitTalkText.pieces(&"way.held"):
		menu.ask_without(offered, false)
		menu._talk(piece)
		fits.append(await _fits())
	_check("Menu: every row has its picture and every screen fits 720 lines, with the longest talk too", fits.all(func(one: String) -> bool: return one.is_empty()), str(fits))
	run.well_health = run.tuning.well_health
	root.size = Vector2i(64, 64)
	menu._shut()


## Empty if the screen fits (as in p2_55).
func _fits() -> String:
	for i in 3:
		await process_frame
	var panel: Control = menu._column.get_parent()
	if panel.size.y > WINDOW_HIGH:
		return "%s %.0f high" % [menu.asks, panel.size.y]
	for row in menu._rows:
		if not row.has_meta(&"icon") and not row.has_meta(&"picture"):
			return "no icon: %s" % row.text
		for label: Label in row.find_children("*", "Label", false, false):
			if label.position.y + label.get_line_count() * label.get_line_height() > row.size.y:
				return "too long: %s" % label.text
	return ""


func _check_places() -> void:
	var wrong: Array[String] = []
	var aims: Array[String] = []
	for i in tuning.stations.size():
		meta.wipe()
		_all_held()
		var way: KitMarch.State = KitMarch.fresh(tuning, i)
		way.well = 0.7
		way.hand = &"earth"
		var here: String = tuning.stations[i].id
		await _on(way)
		var story: KitStory = run.story
		if story.march == null or story.march.state != way:
			wrong.append(here + ": not on the way")
			continue
		if absf(run.well_health / run.tuning.well_health - 0.7) > 0.01:
			wrong.append("%s: Well %.2f" % [here, run.well_health / run.tuning.well_health])
		if run.owned_kits().size() != 4 or not run.progress._next().is_empty() or story._gift_left >= 0.0:
			wrong.append(here + ": not all his kits")
		if run.hand.id != &"earth" and not story.has_rule(KitStation.Rule.NAMES):
			wrong.append(here + ": another kit in his hand")
		for id in way.without:
			if not story.has_rule(tuning.station(id).rule):
				wrong.append("%s: still has %s" % [here, id])
		if not story.has_rule(tuning.stations[i].rule):
			wrong.append(here + ": without its own rule")
		for kit in run.kits:
			if kit.step != way.gains.count(kit.id):
				wrong.append("%s: %s %d" % [here, kit.id, kit.step])
		if run.first_wave != march.waves[i] + 1 or run.wave < march.waves[i]:
			wrong.append("%s: wave %d" % [here, run.wave])
		if run.breaker.is_shut == (march.goals[i] == KitMarch.Goal.THUNDERCLAST):
			wrong.append(here + ": the wrong one to break")
		var aim: String = run.aim_text()
		if aim.strip_edges().is_empty() or aim.contains("%"):
			wrong.append("%s: '%s'" % [here, aim])
		aims.append(aim)
		hud._process(0.1)
		if not hud._without.is_visible_in_tree() or hud._without.get_child_count() != 1 + way.without.size():
			wrong.append("%s: %d pictures" % [here, hud._without.get_child_count()])
	_check("Places: at each he has one Well, all his kits as hard as he has paid for, none of what he gave up, and one thing to break", wrong.is_empty(), "%s" % [wrong.slice(0, 6)])
	_check("Places: any Fortress is enough at six of them", aims.count(KitText.MARCH_AIM_ANY) + aims.count(KitText.AIM_OUTPOSTS[1]) + aims.count(KitText.NAMELESS[&"any"]) + aims.count(KitText.NAMELESS[&"one"]) == 6, "%s" % [aims])


func _check_goes_on() -> void:
	meta.wipe()
	_all_held()
	var way: KitMarch.State = KitMarch.fresh(tuning)
	await _on(way)
	var talk: KitTalk = run.story.talk
	_check("On: they talk of the way down as he begins", talk._due.any(func(one: Dictionary) -> bool: return one.name == &"way.begin") or talk._name == &"way.begin", "")
	run.well_health = run.tuning.well_health * 0.5
	await _seconds(KitMarch.KEEPS_EVERY + 0.2)
	_check("On: whoever leaves in the middle comes back to the Well as low as it was", absf(float(meta.march.get("well", 1.0)) - 0.5) < 0.01, "%s" % [meta.march.get("well")])
	var stood: int = run.outposts.size()
	run.outposts[0].hurt(1.0e6, run.outposts[0].global_position)
	var there: bool = await _until_screen(&"without")
	_check("On: one Fortress is enough there, and he is asked what he goes on without", there and run.over and menu.option_texts().size() == 4 and stood >= 1
			and way.at == 1 and way.without.is_empty() and meta.march_far == 1, "%s" % [menu.option_texts()])
	_check("On: the Well gets a little back, and it is written down", is_equal_approx(way.well, 0.5 + march.well_back) and absf(float(meta.march.well) - way.well) < 0.001 and meta.station_marks == 9, "%.2f" % way.well)
	var offer: Array = way.offer[1].duplicate()
	menu.ask_march()
	_press(0)
	await process_frame
	await process_frame
	# P2-131: whichever kit, its foot stays on its card, and what it says about the thing stays over that.
	for row: Button in menu._rows.slice(0, 3):
		var parts: Array = row.get_children().filter(func(one: Node) -> bool: return one is Label or one is HBoxContainer)
		var about: Label = parts.filter(func(one: Node) -> bool: return one is Label).back()
		var foot: Control = parts.filter(func(one: Node) -> bool: return one is HBoxContainer).back()
		_check("On: a card's words stay on it", foot.position.x + foot.get_combined_minimum_size().x <= row.size.x and foot.position.y + foot.get_combined_minimum_size().y <= row.size.y
				and about.position.y + about.get_line_count() * about.get_line_height() <= foot.position.y + 2.0,
				"%s: %s in %s, %d lines" % [row.text, foot.get_combined_minimum_size(), row.size, about.get_line_count()])
	_check("On: looked at again, it is the same three", menu.asks == &"without" and KitMarch.kept().offer[1] == offer, "")
	_press(1)
	for i in 8:
		await process_frame
	var next: KitRun = Cycle.director().station as KitRun
	for i in 60:
		if next and next.story.march:
			break
		await process_frame
		next = Cycle.director().station as KitRun
	var came: bool = next != null and next.story.march != null
	_check("On: he is at the next place at once, without that and with that kit harder", came and next.story.station.id == &"watch" and next.story.has_rule(tuning.station(offer[0]).rule)
			and next.kit(offer[1]).step == 1 and KitMarch.chosen == null and meta.march.without == [String(offer[0])], "%s" % [offer])
	if came:
		run = next
		_adopt()
		talk = run.story.talk
		_check("On: and they talk about it", talk._due.any(func(one: Dictionary) -> bool: return one.name == StringName("way." + offer[0])) or talk._name == StringName("way." + offer[0]), "%s" % [talk._due])
		_check("On: a card says what is gone", hud._cards.any(func(one: Array) -> bool: return (one[0] as String).contains(KitText.ALSO[offer[0]][0])) or hud._card_name.text.contains(KitText.ALSO[offer[0]][0]), "")
	# The first wave of a place comes up nearer even when he has waves behind him.
	way = KitMarch.fresh(tuning, 6)
	way.well = 1.0
	await _on(way)
	run._next_wave = 0.0
	await _ticks(3)
	_check("On: at a later place he has waves behind him, and the first is as near as a first one", run.wave == march.waves[6] + 1 and run.wave == run.first_wave and swarm.get_alive_count() > 0, "wave %d" % run.wave)


func _check_kept() -> void:
	meta.wipe()
	_all_held()
	# Whoever has given up counting isn't told how far they got.
	var way: KitMarch.State = KitMarch.fresh(tuning, 2)
	while way.without.has(&"count"):
		way = KitMarch.fresh(tuning, 2)
	way.at = 3
	way.well = 0.2
	KitMarch._offer(way, tuning)
	KitMarch.give_up(way, 1 if way.offer[0][0] == &"count" else 0)
	_check("Kept: every third place he can begin again from, with no less than this in the Well", int(meta.march_third.get("at", -1)) == 3
			and is_equal_approx(float(meta.march_third.well), march.third_well) and is_equal_approx(float(meta.march.well), 0.2), "%s" % [meta.march_third])
	await _on(way)
	await _ticks(100)
	run.well_health = run.tuning.well_health * 0.15
	await _seconds(KitMarch.KEEPS_EVERY + 0.5)
	var old: KitRun = run
	run.pause_menu.open()
	run.pause_menu.press(&"start_over")
	run.pause_menu.press(&"start_over")
	for i in 300:
		await process_frame
		if current_scene is KitRun and current_scene != old and (current_scene as KitRun).hand:
			break
	run = current_scene as KitRun
	_adopt()
	await _ticks(3)
	_check("Kept: started over from the pause, he is at the same place, without the same, and the Well is no fuller for it (P2-154)", run.story.march != null and run.story.march.state.at == 3
			and Array(run.story.march.state.without) == Array(way.without) and absf(run.well_health / run.tuning.well_health - 0.15) < 0.02 and menu.asks == &"",
			"at %d, %.2f of the Well" % [run.story.march.state.at if run.story.march else -1, run.well_health / run.tuning.well_health])
	unload_current_scene()
	run = null
	await process_frame
	await _on(way)
	run.got_in = 20
	run.got_in_far = 15
	run.well_health = 0.0
	run._end(Cycle.Outcome.CLOSED)
	await _until_screen(&"end")
	_check("Kept: under it stands how far he got and why the Well closed (P2-159)", _texts(menu).contains(KitText.WHY_FAR % [15, 20]) and _texts(menu).contains("You got as far as"),
			"%s, %d of %d far, %d down, %.2f of the Well" % [menu.why_closed(), run.got_in_far, run.got_in, run.got_in_down, run.well_health / run.tuning.well_health])
	_check("Kept: with the Well dark the way is over, from its third he can go again", meta.march.is_empty() and int(meta.march_third.at) == 3 and menu.option_texts()[0].contains(KitText.STATIONS[&"quiet_field"].name)
			and _texts(menu).contains(KitText.CLOSED) and meta.march_times == 0, " | ".join(menu.option_texts()))
	var before: Dictionary = meta.march_third.duplicate(true)
	way = KitMarch.fresh(tuning, 4, true)
	await _on(way)
	run.outposts[0].hurt(1.0e6, run.outposts[0].global_position)
	await _until_screen(&"without")
	_check("Kept: whoever tries it keeps nothing, and isn't told he can stop", meta.march.is_empty() and meta.march_third == before and meta.march_far == 3 or meta.march_far == 0
			and not " ".join(menu.option_texts()).contains(KitText.MARCH_STOP), "%d %s" % [meta.march_far, menu.option_texts()])
	meta.begin_story_again()
	_check("Kept: his story begun over, there is no way either", meta.march_third.is_empty() and meta.march_far == 0, "")


## Without his footing he went through the ground just before the last Thunderclast fell (P2-137).
func _falls_through() -> void:
	var taln: KitTaln = run.taln()
	run.story.without = run.story.without.duplicate()
	if not run.story.has_rule(KitStation.Rule.FOOTING):
		run.story.without.append(run.story.tuning.station(&"shelf"))
	run.story._on_landed_hard(taln.global_position, 30.0, 0)
	run.story._on_landed_hard(taln.global_position + Vector3(9.0, 0.0, 0.0), 30.0, 0)
	run.story._fall(taln)
	await _ticks(2)
	_check("Wall: he is under the ground, and another place is about to break", taln.state == KitTaln.State.UNDER and run.story.holes.size() == 2, "%d" % run.story.holes.size())


func _check_wall() -> void:
	meta.wipe()
	_all_held()
	meta.march_far = 8
	var way: KitMarch.State = KitMarch.fresh(tuning, 8)
	await _on(way)
	var it: KitMarch = run.story.march
	var marks: int = meta.station_marks
	run._ring(run.walker, 30, Vector3(0, 0, -40), 6.0)
	run.foes.send(KitFoes.PORTER, Vector3(0, 0, -30))
	await _ticks(3)
	await _falls_through()
	run.breaker.hurt(1.0e7, run.breaker.global_position)
	_check("Wall: the ground is whole again, and he comes up out of what broke", run.story.holes.is_empty() and run.taln().state != KitTaln.State.UNDER, "")
	await _ticks(20)
	run._next_wave = 0.0
	run._next_throw = 0.0
	await _seconds(3.0)
	_check("Wall: the last Thunderclast is down, and it isn't over: nobody is there and nobody comes", run.breaker.is_down and not run.over and it.is_quiet()
			and swarm.get_alive_count() == 0 and run.foes.elites().is_empty(), "%d there" % swarm.get_alive_count())
	var fell: Array[KitFoeStone] = []
	run.outpost_fell.connect(func(one: KitFoeStone) -> void: fell.append(one))
	for one in run.outposts:
		one.hurt(1.0e6, one.global_position)
	_check("Wall: his army breaks no Fortress any more", fell.is_empty(), "")
	hud._process(0.1)
	_check("Wall: no bars, only where to go", run.aim_text() == KitText.MARCH_AIM_WALL and not hud._top_row.visible and not hud._without.visible
			and not hud._bottom.visible and not hud._corner.visible and not hud._map.visible and not hud._card.visible, run.aim_text())
	var mark: KitGoalMark = hud._mark
	mark._process(0.4)
	_check("Wall: its mark shows his wall", mark._to_wall() and it.wants_wall(), "")
	hands.press(&"f")
	hands.release(&"f")
	_check("Wall: far from it the button makes no mark", it.blows == 0, "")
	await _seconds(30.0)
	_check("Wall: as long as he doesn't go it stays quiet", not run.over and it.quiet == KitMarch.Quiet.WALK and swarm.get_alive_count() == 0 and it._told_way, "%d %d there, told %s, due %s" % [it.quiet, swarm.get_alive_count(), it._told_way, run.story.talk._due])
	_check("Wall: the light has come back by then", run.story.dark == null or is_equal_approx(run.story.dark.lift, 1.0), "")
	_check("Wall: the way there leads to where his next mark goes", absf(it.wall_at().x - run.layout.tally_at.x) < run.layout.tally_wide * 0.5 and absf(it.wall_at().z - run.layout.tally_at.y - KitTally.OUT) < 0.1, "%s" % it.wall_at())
	taln.reset_body(it.wall_at() + Vector3(-1.0, 0.0, 2.0))
	await _ticks(4)
	_check("Wall: there he is told the button", it.takes_mark() and run.aim_text() == KitText.MARCH_AIM_MARK and not it.wants_wall(), run.aim_text())
	hud._process(0.1)
	_check("Wall: by the name his keys have for it", not hud._aim.text.contains("{"), hud._aim.text)
	var was: int = run.tally.bright
	for i in march.blows:
		hands.press(&"f")
		hands.release(&"f")
		hands.press(&"f")
		hands.release(&"f")
		await _seconds(march.blow_every + 0.1)
		if i == 0:
			_check("Wall: a blow is a piece of a mark, and mashing isn't faster", it.blows == 1 and run.tally._fresh.multimesh.instance_count == 1 and meta.station_marks == marks, "%d" % it.blows)
	_check("Wall: so many make his mark, one more than before", it.quiet >= KitMarch.Quiet.AFTER and meta.station_marks == marks + 1 and run.tally.bright == mini(was + 1, run.tally.room())
			and run.tally._fresh.multimesh.instance_count == 1, "%d of %d" % [meta.station_marks, marks])
	_check("Wall: then nothing tells him what to do", run.aim_text().strip_edges().is_empty(), "")
	var seconds: float = 0.0
	while it.quiet != KitMarch.Quiet.COMING and seconds < 90.0:
		await _ticks(6)
		seconds += 0.1
	await _ticks(2)
	_check("Wall: it is quiet for a while, then they are there again, far off", it.quiet == KitMarch.Quiet.COMING and swarm.get_alive_count() >= march.comes * 0.8 and seconds > march.quiet_first + march.quiet_then
			and Array(run.everyone()).all(func(slot: int) -> bool: return swarm.get_enemy_position(slot).distance_to(taln.global_position) > 30.0), "%d after %.1f s" % [swarm.get_alive_count(), seconds])
	var ended: bool = await _until_screen(&"end")
	_check("Wall: and there it ends, with how long the way was and no word of winning", ended and Cycle.director().outcome == Cycle.Outcome.HELD and meta.march_times == 1 and meta.march.is_empty() and meta.march_third.is_empty()
			and meta.march_best > 0.0 and meta.march_far == 9 and _texts(menu).contains(KitText.MARCH_DONE), _texts(menu))
	_check("Wall: they are still there as it goes dark", swarm.get_alive_count() > 0 and it._dark != null and it._dark.color.a > 0.9, "")
	var harder: KitMarch.State = KitMarch.fresh(tuning)
	await _on(harder)
	_check("Wall: the next time there are more of them", is_equal_approx(run.story.march.crowd(), march.crowds[0] * (1.0 + march.more_each_time)), "%.2f" % run.story.march.crowd())
