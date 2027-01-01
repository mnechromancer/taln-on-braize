extends "res://tools/checks/p2_41_base.gd"
## P2-57 (spec v1.72): the Desolations before Braize, as Taln remembers them.
## That they stand apart from his nine stations and can be left out, how the
## place looks by day and leaves nothing behind, the town; the storm: who it
## takes, who is out of it, who rides it and what it leaves; his copies: which
## way they go, what stops them, what they answer; the ferry: who gets on, what
## a hit costs, and that he goes down once; the pass (P2-62): how Auntie walks,
## what stops her, what makes her run, who takes some of them, the Thunderclast
## behind them, where waves come from, and both ends of it.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_57_checks.gd

const TUNING := "res://data/tuning/kits/kit_story_tuning.tres"

var tuning: KitStoryTuning


func _run() -> void:
	tuning = load(TUNING)
	_check_apart()
	await _check_menu()
	await _check_storm()
	await _check_copies()
	await _check_ferry()
	await _check_pass()
	await _check_pass_end()
	await _check_no_well()
	await _check_calls()


## A run there, begun, with no waves of its own.
func _there(id: StringName) -> KitPast:
	meta.wipe()
	await _load_map(tuning.station(id).map)
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(tuning.station(id))
	await _ticks(6)
	_quiet(taln.home)
	return run.story.past


func _load_map(map: StringName) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 57
	await process_frame


func _check_apart() -> void:
	var faults: Array[String] = []
	for one in tuning.past:
		if tuning.stations.has(one) or KitText.STATIONS.has(one.id) or not KitText.PAST.has(one.id):
			faults.append("%s isn't apart" % one.id)
		var words: Dictionary = KitText.station(one.id)
		if not KitIcons.has(words.icon) or words.name == "" or words.rule == "":
			faults.append("%s has no words or icon" % one.id)
		if not ResourceLoader.exists(KitMapLayout.scene_of(one.map)):
			faults.append("no scene for %s" % one.map)
		for pool: String in [".begin", ".fortress", ".held"]:
			if KitTalkText.pieces(StringName(one.id + pool)).is_empty():
				faults.append("%s%s has no lines" % [one.id, pool])
		if KitTalkText.pieces(StringName(one.id)).size() < 4 or not KitTalkText.TOPICS[one.id].past:
			faults.append("%s has no talk of its own" % one.id)
		if one.kit != &"" or not one.after.is_empty() or not one.gives.is_empty():
			faults.append("%s waits for something" % one.id)
	_check("Five of them, apart from the nine, each with a map, words and lines", tuning.past.size() == 5 and tuning.stations.size() == 9 and faults.is_empty(), ", ".join(faults))


func _check_menu() -> void:
	meta.wipe()
	await _load_map(&"two")
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 40:
		await process_frame
	var start: PackedStringArray = menu.option_texts()
	menu.press(1)
	var shown: PackedStringArray = menu.option_texts()
	_check("The start screen has a row for them, and all five are open from the first run", start.size() == 12 and start[1].contains(KitText.PAST_ROW)
			and shown.size() == 7 and shown[0].contains(KitText.CYCLE_ROW) and menu.asks == &"past", "%s / %s" % [start, shown])
	tuning.past_on = false
	menu.ask_start()
	for i in 6:
		await process_frame
	var without: PackedStringArray = menu.option_texts()
	tuning.past_on = true
	_check("One switch takes them off it", without.size() == start.size() - 1 and not " ".join(without).contains(KitText.PAST_ROW), "%s" % [without])
	_check("Their maps aren't among the free ones", not menu.maps().any(func(map: StringName) -> bool: return tuning.past.any(func(one: KitStation) -> bool: return one.map == map)), "")


## Until the end screen is up.
func _to_the_end() -> void:
	for i in 600:
		await physics_frame
		if (run.get_node(^"KitMenu") as KitMenu).asks == &"end":
			break


# --- Eleven Years ------------------------------------------------------------------

func _check_storm() -> void:
	var storm: KitStorm = await _there(&"eleven")
	_check("He has all four kits and everything they do", run.owned_kits().size() == 4 and run.kits.all(func(kit: Kit) -> bool: return kit.order.all(kit.knows)), "")
	var place: KitPlace = run.get_node(^"KitPlace")
	var well: KitWell = run.get_node(^"KitWell")
	_check("It is day there, and a town stands where the Well would", place.tuning.day and place._sun != null and well.town != null and well.town.windows.size() == KitTown.LIGHTS, "")
	run._hurt_well(run.tuning.well_health * 0.35)
	await process_frame
	_check("A light goes out for every tenth of the town that is lost", well.town.lights_on() == 7, "%d" % well.town.lights_on())

	meta.talk_topic = &"horse"
	meta.talk_line = 1
	_check("They talk about this place there and about nothing else", run.story.talk.topic() == &"eleven", run.story.talk.topic())
	meta.talk_topic = &"eleven"
	var there: KitStation = run.story.station
	run.story.station = tuning.stations[0]
	_check("And on Braize nobody goes on with it", run.story.talk.topic() != &"" and not KitTalk._is_past(run.story.talk.topic()), run.story.talk.topic())
	run.story.station = there

	storm.left = 0.01
	await _ticks(3)
	_check("A storm can be seen coming", storm.state == KitStorm.At.COMING and storm.shown().hot, "")
	await _ticks(2)
	var ledge: Rect2 = run.layout.ledges[0]
	var behind := Vector3(ledge.position.x - 1.5, 0.0, ledge.get_center().y)
	var before := Vector3(ledge.end.x + 2.0, 0.0, ledge.get_center().y)
	var open := Vector3(9.0, 0.0, -26.0)
	_check("West of a stone is out of it, east of it isn't", storm.is_sheltered(behind) and not storm.is_sheltered(before) and not storm.is_sheltered(open), "")
	_check("So is the town, and up on the stone isn't", storm.is_sheltered(run.well_at() + Vector3(4.0, 0.0, 0.0)) and not storm.is_sheltered(behind + Vector3.UP * 4.0), "")
	var safe: Variant = storm.safe_place(open)
	_check("There is somewhere to go from the open", safe != null and storm.is_sheltered(safe), "%s" % [safe])

	# Five in the open, five behind it, he in the open.
	var out_there: Array[int] = []
	var hidden: Array[int] = []
	for i in 5:
		out_there.append(_put(run.walker, open + Vector3(i * 1.5, 0.0, -5.0)))
		hidden.append(_put(run.walker, behind + Vector3(0.0, 0.0, i * 1.2 - 2.4)))
	for slot in hidden + out_there:
		swarm.set_enemy_goal(slot, swarm.get_enemy_position(slot))
	taln.reset_body(open)
	taln.health.refill()
	for kit in run.kits:
		kit.cooldowns[&"left"] = 30.0
	storm.left = 0.01
	var health: float = taln.health.current
	while storm.state != KitStorm.At.RAIN:
		await _ticks(1)
	var gone: int = out_there.filter(func(slot: int) -> bool: return not swarm.is_enemy_alive(slot)).size()
	var kept: int = hidden.filter(func(slot: int) -> bool: return swarm.is_enemy_alive(slot)).size()
	_check("It takes whoever stands in the open and leaves who is behind the stone", gone == 5 and kept == 5 and storm.taken == 5, "%d gone, %d there" % [gone, kept])
	_check("It throws him too, to the west, and hurts him", taln.health.current < health and taln.global_position.x < open.x - 3.0, "%.0f of %.0f, x %.1f" % [taln.health.current, health, taln.global_position.x])
	_check("After it everything is ready again", run.kits.all(func(kit: Kit) -> bool: return kit.cooldowns.is_empty()) and storm.shown().text == KitText.STORM_RAIN, "")
	await process_frame
	_check("It rains then, and only then", storm._rain_falls.all(func(one: MultiMeshInstance3D) -> bool: return one.visible), "")

	# In the air it takes him along.
	storm.state = KitStorm.At.OVER
	storm.front = 40.0
	taln.reset_body(Vector3(6.0, 0.0, -26.0))
	taln.health.refill()
	taln.launch(Vector3(0.0, 26.0, 0.0))
	await _ticks(2)
	storm.front = 7.0
	health = taln.health.current
	await _ticks(20)
	_check("In the air it takes him along and doesn't hurt him", taln.health.current >= health and taln.velocity.x < -8.0, "%.1f m/s" % taln.velocity.x)
	storm.state = KitStorm.At.OVER
	storm.front = 40.0
	taln.reset_body(Vector3(6.0, 0.0, -26.0))
	taln.go_under()
	await _ticks(2)
	storm.front = 7.0
	health = taln.health.current
	await _ticks(20)
	_check("Under the map it doesn't find him", taln.health.current >= health and absf(taln.global_position.x - 6.0) < 1.0, "")
	taln.rise()

	run._end(Cycle.Outcome.HELD)
	_check("Once it is over nothing says any more what he should do", run.over and run.aim_text() == "", run.aim_text())
	await _to_the_end()
	var says: Array[Node] = run.get_node(^"KitMenu").find_children("*", "Label", true, false)
	_check("At a town it is the town that stands", says.any(func(one: Label) -> bool: return one.is_visible_in_tree() and one.text == KitText.TOWN_HELD)
			and not says.any(func(one: Label) -> bool: return one.is_visible_in_tree() and one.text.contains("Well")), "")
	_check("What he does there is kept apart: no station Held, no mark, no memory due", meta.stations_held.is_empty() and meta.station_marks == 0
			and meta.memories_due == 0 and meta.past_best.has(&"eleven"), "%s" % [meta.past_best])


# --- The Night Before --------------------------------------------------------------

func _check_copies() -> void:
	var past: KitCopies = await _there(&"night")
	past._next = 0.0
	await _ticks(3)
	past._next = 9999.0
	_check("Two of them come first", past.copies.size() == 2 and past.copies.all(func(copy: KitCopies.Copy) -> bool: return swarm.get_enemy_type(copy.slot).id == &"kit_copy"), "%d" % past.copies.size())
	var copy: KitCopies.Copy = past.copies[0]
	swarm.set_enemy_lifetime(past.copies[1].slot, 0.001)
	await _ticks(4)
	await _set_copy(copy, Vector3(-14.0, 0.0, -44.0))
	taln.reset_body(Vector3(14.0, 0.0, -12.0))
	past._him = taln.global_position
	var from: Vector3 = copy.at
	await _ticks(40)
	_check("He stands and it stands", copy.at.distance_to(from) < 0.5, "%.2f m" % copy.at.distance_to(from))
	var his: Vector3 = taln.global_position
	camera.yaw = 0.0
	hands.walk(Vector2(0.0, 1.0))
	await _ticks(60)
	hands.walk(Vector2.ZERO)
	await _ticks(30)
	var by_him: float = taln.global_position.z - his.z
	var by_it: float = copy.at.z - from.z
	_check("He goes north and it goes south, as far", by_him < -3.0 and absf(by_it + by_him) < 1.6, "he %.1f, it %.1f" % [by_him, by_it])

	# One stone pen, open to the north: it can't get out of the south of it.
	await _set_copy(copy, Vector3(0.0, 0.0, -39.5))
	taln.reset_body(Vector3(14.0, 0.0, -12.0))
	past._him = taln.global_position
	hands.walk(Vector2(0.0, 1.0))
	await _ticks(110)
	hands.walk(Vector2.ZERO)
	_check("A stone in its way holds it", copy.at.z < -36.0, "z %.1f" % copy.at.z)

	await _set_copy(copy, Vector3(-14.0, 0.0, -60.0))
	from = copy.at
	taln.reset_body(Vector3(14.0, 0.0, -30.0))
	past._him = taln.global_position
	await _ticks(2)
	var told: Array[StringName] = []
	past.happened.connect(func(call: StringName) -> void: told.append(call))
	taln.launch(Vector3(0.0, 12.0, -14.0))
	await _ticks(10)
	while taln.state == KitTaln.State.AIR:
		await _ticks(1)
	await _ticks(70)
	_check("One throw of his is a leap of its own, the other way", copy.at.z > from.z + 6.0 and copy.at.z < from.z + tuning.station(&"night").copy_leap + 1.0, "%.1f m" % (copy.at.z - from.z))

	_check("A leap of theirs near him is something to talk about", told == [&"past.copy"], "%s" % [told])

	var answers: Dictionary[StringName, bool] = {}
	past.answered.connect(func(kit: StringName, _at: Vector3) -> void: answers[kit] = true)
	for kit in run.kits:
		copy.cool = 0.0
		await _set_copy(copy, taln.global_position + Vector3(0.0, 0.0, -16.0))
		run.take_kit(kit)
		var alive: int = swarm.get_alive_count()
		kit.used.emit(&"left", false)
		if kit.id == &"summon":
			await _ticks(2)
			_check("It calls somebody when he does", swarm.get_alive_count() >= alive + tuning.station(&"night").copy_calls, "")
	_check("It answers every kit in his hand", answers.size() == 4, "%s" % [answers.keys()])
	answers.clear()
	copy.cool = 0.0
	run.kits[0].used.emit(&"left", true)
	_check("What a kit does by itself it leaves alone", answers.is_empty(), "")

	for i in 3:
		run.toll_of(KitCopies.TYPE)
	_check("To ask what one would cost isn't one that got in", past.reached == 0 and past.fallen >= 0, "%d in, %d broken" % [past.reached, past.fallen])
	var town: float = run.well_health
	await _set_copy(copy, run.well_at() + Vector3(1.0, 0.0, -1.0))
	await _ticks(8)
	_check("One that gets into the town costs it", is_equal_approx(town - run.well_health, tuning.station(&"night").copy_cost) and past.reached == 1 and past.copies.is_empty(),
			"%.0f, %d in" % [town - run.well_health, past.reached])
	var figures: KitFigures = run.find_children("*", "KitFigures", true, false)[0]
	var here: PackedScene = figures._him()
	var was: KitMapLayout = run.layout
	run.layout = load("res://data/map/kits/two.tres")
	_check("He looks as he did then on Roshar, and as he is at the Well", here == KitFigures.TALN_BEFORE and figures._him() == KitFigures.TALN, "")
	run.layout = was


func _set_copy(copy: KitCopies.Copy, to: Vector3) -> void:
	copy.leaping = false
	swarm.leap_enemy(copy.slot, to, 0.05, 0.01)
	await _ticks(5)
	copy.at = swarm.get_enemy_position(copy.slot)
	copy.to = copy.at
	await _ticks(1)


# --- The Ferry ---------------------------------------------------------------------

func _check_ferry() -> void:
	var ferry: KitFerry = await _there(&"ferry")
	var there: KitStation = tuning.station(&"ferry")
	_check("They wait at the landing", ferry.waiting == there.people and ferry.people.how_many() == there.people and ferry.is_here, "")
	ferry.left = there.boat_waits * 0.5
	await _ticks(2)
	_check("They get on one after the other", ferry.waiting < there.people and ferry._aboard > 0 and ferry._aboard < there.boat_takes, "%d on" % ferry._aboard)
	ferry.left = 0.01
	await _ticks(2)
	_check("The boat takes ten and is away for a while", ferry.over_there == there.boat_takes and not ferry.is_here and ferry.waiting == there.people - there.boat_takes,
			"%d over, %d wait" % [ferry.over_there, ferry.waiting])
	run._hurt_well(1.5)
	var gone: int = there.people - there.boat_takes - ferry.waiting
	_check("Whoever gets to the landing takes some of them", gone >= 1 and ferry.lost == gone and run.well_health < run.tuning.well_health and not run.over, "%d" % gone)
	_check("Each boat that has left brings the next wave sooner", ferry.wave_wait(30.0) < 30.0 and ferry.wave_wait(5.0) >= there.wave_least, "")
	ferry.waiting = 3
	ferry.is_here = true
	ferry.left = 0.01
	await _ticks(3)
	_check("With the last of them away the Thunderclast gets up", ferry.alone and run.breaker_walks and not run.over and run.aim_text() == KitText.FERRY_ALONE, "")
	await _ticks(60)
	_check("From then on every hit hurts him more", taln.health.get_damage_mult() > 1.02, "%.2f times" % taln.health.get_damage_mult())
	taln.health.damage(9999.0, Damage.Type.KINETIC)
	await _to_the_end()
	_check("He goes down once, and that is the end of it", run.over and meta.past_best.get(&"ferry", 0.0) == float(ferry.over_there), "%s" % [meta.past_best])
	_check("The end screen says how many got over", ferry.title().contains(str(ferry.over_there)), ferry.title())
	await _check_best(float(ferry.over_there))


## Kept since v1.72, and shown nowhere until P2-129.
func _check_best(first: float) -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	_check("Best: the first time there is none before it", run.story.past_before == 0.0 and menu.end_best().is_empty() and not menu.end_facts().any(func(one: Array) -> bool: return (one[1] as String).begins_with("Best")), "")
	menu.ask_past()
	var lines: Array = tuning.past.map(func(one: KitStation) -> String:
		menu._rows[KitMenu.FIRST_PAST + tuning.past.find(one)].focus_entered.emit()
		return menu._about.text)
	var best: String = KitText.PAST_SO_FAR % KitText.past_best(&"ferry", first)
	_check("Best: the list of these runs says it, only for one he has played", lines.filter(func(line: String) -> bool: return line.contains(best)).size() == 1
			and lines.filter(func(line: String) -> bool: return line.contains(KitText.PAST_SO_FAR.trim_suffix("%s"))).size() == meta.past_best.size(), "%s" % [lines])
	run.story.past_before = first - 1.0
	_check("Best: more than before is his best yet", menu.end_best().size() == 1 and menu.end_best()[0][1] == KitText.past_best(&"ferry", first), "%s" % [menu.end_best()])
	run.story.past_before = first
	_check("Best: otherwise the end says what it is", menu.end_best().is_empty() and menu.end_facts().any(func(one: Array) -> bool: return one[1] == KitText.PAST_SO_FAR % KitText.past_best(&"ferry", first)), "")
	var words: Array = tuning.past.map(func(one: KitStation) -> String: return KitText.past_best(one.id, 312.0))
	_check("Best: every one of them has its words", words.all(func(line: String) -> bool: return line.contains("312") or line.contains("5:12")), "%s" % [words])
	await process_frame


# --- The Pass ------------------------------------------------------------------------

func _check_pass() -> void:
	var walk: KitWalk = await _there(&"pass")
	var there: KitStation = run.story.station
	var well: Node3D = run.get_node(^"KitWell")
	var from: Vector3 = run.well_at()
	await _ticks(180)
	var went: float = run.well_at().distance_to(from)
	_check("She walks by herself, and what they go for goes with her", went > there.walk_pace * 1.5 and walk.auntie.global_position.is_equal_approx(well.global_position)
			and walk.why == KitWalk.Why.WALKS, "%.1f m in 3 s" % went)
	_check("The people walk beside her", walk.people.how_many() == there.people - KitWalk.RIDERS
			and range(there.people - KitWalk.RIDERS).all(func(i: int) -> bool: return walk._at[i].distance_to(run.well_at()) < 24.0), "")
	_check("He comes back where they are", taln.home.distance_to(run.well_at()) < 20.0, "%.0f m" % taln.home.distance_to(run.well_at()))

	# She walks into his back (P2-129): the camera stood in her then.
	taln.reset_body(run.well_at() + walk.heading(walk.along) * (KitAuntie.DECK.z * 0.5 + 0.6))
	camera.yaw = KitTaln.bearing_of(walk.heading(walk.along))
	await _ticks(90)
	await process_frame
	var eye: Vector3 = camera.view_camera().global_position
	_check("With her at his back the camera stays where it was, and she opens", eye.distance_to(taln.global_position) > 2.5
			and is_equal_approx(walk.auntie._looks[0].get_shader_parameter("him_room"), KitLook.sides.him_room), "%.1f m" % eye.distance_to(taln.global_position))
	_check("She pushes him along, not through her or the ground", absf(taln.global_position.y) < 0.2 and taln.global_position.distance_to(run.well_at()) > KitAuntie.DECK.z * 0.45, "%s" % taln.global_position)
	taln.global_position = run.well_at() + Vector3(0.0, KitTaln.LOWEST - 1.0, 0.0)
	await _ticks(3)
	_check("Pressed through the ground he stands on it again, beside her", taln.global_position.y > -0.2 and taln.global_position.distance_to(run.well_at()) > KitAuntie.DECK.x * 0.45, "%s" % taln.global_position)
	taln.reset_body(run.well_at() + Vector3(12.0, 0.0, 0.0))

	# Hard beside her: she runs, and only once in a while.
	run.landed_hard.emit(run.well_at() + Vector3(40.0, 0.0, 0.0), 40.0, 0)
	var far_off: bool = walk.runs_left <= 0.0
	run.landed_hard.emit(run.well_at() + Vector3(there.run_hears - 1.0, 0.0, 0.0), 40.0, 0)
	await _ticks(50)
	_check("Coming down hard beside her makes her run, far from her doesn't", far_off and walk.why == KitWalk.Why.RUNS and walk.pace > there.walk_pace * 1.8, "%.1f m/s" % walk.pace)
	var under: int = swarm.spawn(run.walker, run.well_at() + walk.heading(walk.along) * 7.0, 1.0, 1.0)
	await _ticks(40)
	_check("Whoever is before her then is trampled", swarm.get_enemy_hp(under) <= 0.0 or not swarm.is_enemy_alive(under), "")
	walk.runs_left = 0.0
	walk.frighten()
	_check("She won't do it again at once", walk.runs_left <= 0.0 and walk.rest_left > 0.0, "%.0f s" % walk.rest_left)

	# Too many of them, right before her.
	_quiet(taln.home)
	for i in there.stops_for + 2:
		swarm.spawn(run.brute, run.well_at() + walk.heading(walk.along) * (KitWalk.HEAD + 4.0) + Vector3(i - 3.0, 0.0, 0.0), 50.0, 1.0)
	await _ticks(3)
	_check("She doesn't walk into a crowd", walk.why == KitWalk.Why.CROWD and walk.shown().text.contains(KitText.WALK_CROWD), walk.shown().text)
	_quiet(taln.home)

	# The Fortress.
	walk.along = walk._next_fortress() - there.stops_at - 2.0
	await _ticks(240)
	var stood: float = walk.along
	await _ticks(30)
	_check("She stops before a Fortress that stands", walk.why == KitWalk.Why.FORTRESS and is_equal_approx(stood, walk.along) and walk._next_fortress() - walk.along > there.stops_at - 3.0, "")
	walk.rest_left = 0.0
	walk.frighten()
	_check("And nothing makes her run past it", walk.runs_left <= 0.0, "")
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(90)
	_check("With it down she goes on", walk.why == KitWalk.Why.WALKS and walk.along > stood + 0.5 and run.outposts.size() == 3, "")

	# Small ones take less than one of them each.
	var before: int = walk.left_of_them
	run._hurt_well(run.tuning.well_cost)
	var first: int = before - walk.left_of_them
	for i in 9:
		run._hurt_well(run.tuning.well_cost)
	var ten: int = before - walk.left_of_them
	_check("Ten small ones take about as many of them as their toll says", first <= 1 and absi(ten - roundi(10.0 * run.tuning.well_cost * there.people_a_point)) <= 1
			and is_equal_approx(run.well_health, run.tuning.well_health * walk.left_of_them / there.people), "%d" % ten)

	# Where waves come from.
	var ahead: Vector3 = walk.wave_from(0)
	var sides: Array = [walk.wave_from(1), walk.wave_from(2)]
	_check("A wave comes from past the next Fortress, and out of two valleys", way_of(walk, ahead) > walk._next_fortress() and sides[0] != sides[1]
			and sides.all(func(at: Vector3) -> bool: return at.distance_to(run.well_at()) > 20.0 and run.on_map(at)), "%s %s" % [ahead, sides])
	run._send_guards()
	run._units.assign(run.structures().standing().filter(func(one: Structure) -> bool: return one is KitUnit))
	run._walk_guards()
	var guards: Array[KitUnit] = run.units().filter(func(unit: KitUnit) -> bool: return unit.on_road)
	_check("Whoever carries a spear goes beside her", not guards.is_empty() and guards.all(func(unit: KitUnit) -> bool: return unit.post.distance_to(run.well_at()) < 16.0), "%d" % guards.size())


func way_of(walk: KitWalk, at: Vector3) -> float:
	return walk.way.get_closest_offset(Vector2(at.x, at.z))


func _check_pass_end() -> void:
	var walk: KitWalk = await _there(&"pass")
	var there: KitStation = run.story.station
	var told: Array[StringName] = []
	walk.happened.connect(func(call: StringName) -> void: told.append(call))
	_check("The Thunderclast kneels behind them", run.breaker.is_shut and way_of(walk, run.breaker.global_position) < walk.along - 20.0 and walk.clast_behind() == INF, "")
	walk._clock = there.clast_wakes
	await _ticks(120)
	var behind: float = walk.clast_behind()
	await _ticks(120)
	_check("After a while it gets up and comes after them", run.breaker_walks and told.has(&"past.behind") and walk._clast_along > 1.0 and behind < INF, "%.0f m" % walk.clast_behind())
	run.breaker.hurt(run.breaker.max_hp * 0.4, run.breaker.global_position)
	await _ticks(5)
	var at: Vector3 = run.breaker.global_position
	await _ticks(60)
	_check("With a third of its Health gone it goes down on its knees for a while", walk.clast_kneels() and at.distance_to(run.breaker.global_position) < 0.01 and not run.breaker.is_down, "")
	walk._kneels_left = 0.0
	run.breaker.global_position = run.well_at() + Vector3(0.0, 0.0, 6.0)
	var before: int = walk.left_of_them
	await _ticks(4)
	_check("Once it is there it takes some of them, not all, and she runs", before - walk.left_of_them == there.clast_takes and walk.runs_left > 0.0 and not run.over, "%d" % (before - walk.left_of_them))
	run.breaker.hurt(99999.0, run.breaker.global_position)
	await _ticks(5)
	_check("Bringing it down isn't the end of it here", run.breaker.is_down and not run.over and walk.clast_behind() == INF, "")
	for stone in run.outposts:
		stone.hurt(99999.0, stone.global_position)
	await _ticks(5)
	_check("With every Fortress down nobody comes from ahead", way_of(walk, walk.wave_from(0)) < walk.along + 40.0, "")
	walk.along = walk.way.get_baked_length() - 1.0
	await _to_the_end()
	_check("At the pass the run is over, and it says how many are there", run.over and Cycle.director().outcome == Cycle.Outcome.HELD and walk.title().contains(str(walk.left_of_them))
			and meta.past_best.get(&"pass", 0.0) == float(walk.left_of_them), walk.title())
	walk = await _there(&"pass")
	run._hurt_well(run.tuning.well_health * 40.0)
	await _to_the_end()
	_check("With nobody left it is over too", run.over and Cycle.director().outcome == Cycle.Outcome.CLOSED and walk.left_of_them == 0, "")


# --- what they say about it (P2-60, spec v1.75) ------------------------------------

## There is no Well on Roshar (P2-101, spec v2.15).
func _check_no_well() -> void:
	for station: KitStation in tuning.past:
		var id: StringName = station.id
		await _there(id)
		var seen: PackedStringArray = []
		for state in 4:
			match state:
				1:
					for stone in run.outposts:
						stone.is_down = true
				2:
					run.breaker.is_shut = false
				3:
					run.breaker_walks = true
			seen.append(run.aim_text())
		_check("%s: what he has to do there names no Well" % id, not "Well" in " ".join(seen), "%s" % [seen])
	var kept: bool = false
	for pool: StringName in [&"past.down", &"past.stone_near", &"past.rises"]:
		for piece: Array in KitTalkText.pieces(pool):
			for line: Array in piece:
				kept = kept or "Well " in str(line) or "the Well" in str(line)
	_check("Nor does what they call out there", not kept, "")


func _check_calls() -> void:
	var storm: KitStorm = await _there(&"eleven")
	var talk: KitTalk = run.story.talk
	var said: Array[StringName] = []
	talk.began.connect(func(name: StringName, _index: int) -> void: said.append(name))
	storm.left = 0.01
	await _ticks(90)
	_check("Somebody says that there is a storm on the way", said.has(&"past.storm"), "%s" % [said])
	for i in 1200:
		if not talk.is_talking() and talk._due.is_empty():
			break
		await _ticks(1)
	talk._since_call = INF
	storm._rain()
	await _ticks(400)
	_check("And that it has gone over", said.has(&"past.storm_over"), "%s" % [said])
	for i in 9:
		talk._since_call = INF
		talk._last_call.clear()
		talk.there(&"past.storm_over")
	_check("In one run they say none of it twice", talk._said_there[&"past.storm_over"] == KitTalkText.pieces(&"past.storm_over").size(), "%d" % talk._said_there[&"past.storm_over"])

	var ferry: KitFerry = await _there(&"ferry")
	var told: Array[StringName] = []
	ferry.happened.connect(func(call: StringName) -> void: told.append(call))
	ferry.waiting = 13
	ferry.left = 0.01
	await _ticks(2)
	_check("A full boat that leaves is something to talk about", told == [&"past.boat"], "%s" % [told])
	ferry.is_here = true
	ferry.left = 0.01
	await _ticks(2)
	_check("One that isn't full they leave alone", told.size() == 1 and ferry.alone, "%s" % [told])
