extends "res://tools/checks/p2_41_base.gd"
## P2-51 (spec v1.66): Taln's story on the four-kit run. Its stations and the
## fork between them, what stays between runs, the station screen, what he gets
## at a station and with its Fortress, the four things he does without, who says
## what and when, and that free play has none of it.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_51_checks.gd

var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var said: Array[String] = []


func _run() -> void:
	_check_data()
	_check_fork()
	_check_kept()
	await _check_menu()
	await _check_free()
	await _check_shelf()
	await _check_watch()
	await _check_gates()
	await _check_field()
	await _check_ends()
	await _check_scenes()
	print("")
	print("MANUAL  Whether a hole, a shut gate and what they say can be read in a fight.")


func _ids(from: Array[KitStation]) -> Array:
	return from.map(func(one: KitStation) -> StringName: return one.id)


## A fresh run at a station, with everything before it Held, no waves and nobody there.
func _at(id: StringName, before: Array[StringName] = []) -> void:
	meta.wipe()
	meta.stations_held.assign(before)
	var station: KitStation = tuning.station(id)
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 51
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	said.clear()
	run.story.spoke.connect(func(who: StringName, text: String) -> void: said.append("%s: %s" % [who, text]))
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)


func _check_data() -> void:
	var faults: Array[String] = []
	for station in tuning.stations:
		if not KitText.STATIONS.has(station.id):
			faults.append("%s has no words" % station.id)
		if not ResourceLoader.exists(KitMapLayout.scene_of(station.map)):
			faults.append("%s has no scene" % station.id)
		for id in station.after:
			if tuning.station(id) == null:
				faults.append("%s waits for %s" % [station.id, id])
	_check("Stations: each has its words and its map", faults.is_empty() and tuning.stations.size() == 9, ", ".join(faults))
	var kits: Array = tuning.stations.map(func(one: KitStation) -> StringName: return one.kit)
	_check("Stations: each of the first four brings a kit of its own", kits.slice(0, 4) == [&"meteor", &"plague", &"earth", &"summon"], str(kits))
	var gives: Array[StringName] = []
	for one in tuning.stations:
		gives.append_array(one.gives)
	# Meteor's one, Plaguebringer's two, Earthshaper's two, Summoner's six.
	var all: int = 11
	_check("Stations: every ability comes at one of them, and none twice", gives.size() == all and gives.all(func(one: StringName) -> bool: return gives.count(one) == 1), str(gives))
	_check("Stations: at most three new things at one", tuning.stations.all(func(one: KitStation) -> bool: return one.gives.size() <= 3), "")


func _check_fork() -> void:
	var story := KitStory.new()
	meta.wipe()
	var first: Array = _ids(story.open_stations())
	meta.mark_station(&"shelf", false)
	var lost: Array = _ids(story.open_stations())
	meta.mark_station(&"shelf", true)
	var fork: Array = _ids(story.open_stations())
	meta.mark_station(&"gates", true)
	var other: Array = _ids(story.open_stations())
	meta.mark_station(&"watch", true)
	var last: Array = _ids(story.open_stations())
	_check("Fork: the first alone, then two at once in either order, then the fourth",
			first == [&"shelf"] and fork == [&"watch", &"gates"] and other == [&"watch"] and last == [&"quiet_field"], "%s %s %s %s" % [first, fork, other, last])
	_check("Fork: a run he didn't Hold leaves him where he was", lost == [&"shelf"], str(lost))
	meta.mark_station(&"quiet_field", true)
	var second: Array = _ids(story.open_stations())
	meta.mark_station(&"parting", true)
	var one_of_two: Array = _ids(story.open_stations())
	meta.mark_station(&"descent", true)
	var third: Array = _ids(story.open_stations())
	meta.mark_station(&"stair", true)
	meta.mark_station(&"muster", true)
	var end: Array = _ids(story.open_stations())
	_check("Fork: one in each part, and the ninth alone", second == [&"parting", &"descent"] and one_of_two == [&"descent"]
			and third == [&"muster", &"stair"] and end == [&"count"], "%s %s %s %s" % [second, one_of_two, third, end])
	meta.mark_station(&"count", true)
	_check("Fork: nothing is open after the last one there is", story.open_stations().is_empty(), "")
	story.free()


func _check_kept() -> void:
	meta.wipe()
	meta.mark_station(&"shelf", false)
	meta.mark_station(&"shelf", true)
	meta.redirect(meta.path)
	_check("Kept: a mark for every run, and the stations he Held, in the file", meta.station_marks == 2 and meta.stations_held == [&"shelf"],
			"%d, %s" % [meta.station_marks, meta.stations_held])
	var file := FileAccess.open(meta.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema_version": 1, "kit_runs_held": 2}))
	file.close()
	meta.redirect(meta.path)
	_check("Kept: a file from before the story still loads", meta.kit_runs_held == 2 and meta.station_marks == 0 and meta.stations_held.is_empty(), "")
	meta.wipe()


## The first line of a pool's first piece, as said has it.
func _line_of(pool: StringName) -> String:
	var line: Array = KitTalkText.pieces(pool)[0][0]
	return "%s: %s" % line


## Everything a menu says.
func _screen(menu: KitMenu) -> String:
	var texts: Array[String] = []
	for label: Label in menu._column.find_children("*", "Label", true, false):
		texts.append(label.text)
	return " | ".join(texts)


func _rows_of(menu: KitMenu) -> String:
	return " | ".join(menu.option_texts())


func _press(menu: KitMenu, row: int) -> void:
	menu._held = 0.0
	menu.press(row)


func _check_menu() -> void:
	meta.wipe()
	meta.mark_station(&"shelf", true)
	run = (load(KitMapLayout.scene_of(&"view")) as PackedScene).instantiate()
	root.add_child(run)
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 10:
		await process_frame
	var row: String = menu.option_texts()[0]
	_press(menu, 0)
	var rows: String = _rows_of(menu)
	_check("Menu: his story is the first row, and shows what is open", row.contains(KitText.STORY) and menu.asks == &"story" and rows.contains("The Long Watch")
			and rows.contains("The Gates") and not rows.contains("The Shelf") and not rows.contains("Quiet"), rows)
	_press(menu, menu.option_texts().size() - 1)
	for i in 10:
		await process_frame
	var back: bool = menu.asks == &"start"
	_press(menu, 0)
	_press(menu, 0)
	await _ticks(3)
	_check("Menu: back again, or into the station", back and run.hand == run.plague() and run.story.station.id == &"watch" and not paused, "")
	paused = false


func _check_free() -> void:
	meta.wipe()
	scene = KitMapLayout.scene_of(&"stones")
	await _fresh(&"meteor", false)
	run.landed_hard.emit(Vector3(0, 0, -20), 30.0, 0)
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	await _seconds(4.0)
	_check("Free play: no holes, nobody back, nothing said, no mark", not run.story.is_on() and run.story.holes.is_empty() and run.owned_kits().size() == 1
			and (run.get_node(^"KitHud") as KitHud)._spoken.text.is_empty() and meta.station_marks == 0, "")
	_check("Free play: a quiet spell after a set, longer while the Thunderclast kneels", run.breaker_kneels()
			and run.progress.wave_wait(3) == run.tuning.set_interval_open, "%.0f s" % run.progress.wave_wait(3))
	scene = RUN


func _check_shelf() -> void:
	await _at(&"shelf")
	var station: KitStation = run.story.station
	_check("Shelf: he begins as Meteor, with nothing else", run.hand == run.meteor() and run.owned_kits().size() == 1, "")
	await _seconds(tuning.begin_after + 0.5)
	_check("Lines: they say something as he begins", not said.is_empty() and said[0] == _line_of(&"shelf.begin"), str(said))
	# A throw of his own, onto an open place.
	var at := Vector3(0, 0, -20)
	_quiet(at)
	run.meteor().throw_to(at + Vector3(0, 0, -12))
	await _until_down()
	await _ticks(2)
	var made: int = run.story.holes.size()
	var hole: Vector3 = run.story.holes[0].at if made > 0 else Vector3.ZERO
	var health: float = taln.health.current
	# At once he is safe; back on it later he isn't.
	taln.velocity = Vector3.ZERO
	taln.global_position = hole
	await _ticks(5)
	var safe: bool = taln.state == KitTaln.State.GROUND
	await _seconds(station.hole_grace + 0.2)
	var fell: bool = taln.state == KitTaln.State.UNDER
	_check("Footing: where he landed he falls through, after a moment", made == 1 and safe and fell and taln.health.current < health,
			"%d hole(s), Health %.0f to %.0f" % [made, health, taln.health.current])
	await _seconds(station.fall_seconds + 1.0)
	_check("Footing: he comes up by himself, and once is all it takes", taln.state != KitTaln.State.UNDER and run.story.holes.is_empty(), "")
	_check("Footing: falling isn't pressing Shift", not hands.done.get(&"under", false), "")
	run.landed_hard.emit(at, 30.0, 0)
	await _seconds(station.hole_seconds + 0.2)
	_check("Footing: the ground closes again", run.story.holes.is_empty(), "")
	run.landed_hard.emit(at + Vector3.UP * 3.0, 30.0, 0)
	_check("Footing: not on top of a stone", run.story.holes.is_empty(), "")
	# What he gets there.
	run.progress._in_spell = true
	run.progress._untouched = &""
	await _ticks(3)
	var next: Dictionary = run.progress._next()
	_check("Shelf: the Cairn, and then nothing more: no harder blows", run.meteor().known.has(&"cairn") and next.is_empty(), str(next))


func _check_watch() -> void:
	await _at(&"watch", [&"shelf"])
	_check("Watch: no longer wait after a set", run.progress.wave_wait(3) == run.tuning.wave_interval, "%.0f s" % run.progress.wave_wait(3))
	run.wave = run.tuning.set_waves
	run.wave_sent.emit(run.wave)
	await _seconds(run.tuning.spell_after + 0.5)
	_check("Watch: what a quiet spell would bring comes all the same", run.plague().known.has(&"spores"), str(run.plague().known))
	_check("Watch: nothing calls it a quiet spell", run.progress.share_text() == KitText.WAVE_NOW % run.tuning.set_waves, run.progress.share_text())
	var alone: int = run.owned_kits().size()
	said.clear()
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	# What happened is called out first.
	await _seconds(tuning.fortress_after + 4.0)
	var meteor: MeteorKit = run.meteor()
	_check("Fortress: his other kit is back with all it could do, and he keeps the one in his hand",
			alone == 1 and meteor.owned and meteor.known.has(&"cairn") and run.hand == run.plague() and run.owned_kits().size() == 2, "")
	_check("Fortress: they say something about it", said.has(_line_of(&"watch.fortress")), str(said))
	var menu: KitMenu = run.get_node(^"KitMenu")
	run.progress._in_spell = true
	await _seconds(5.0)
	_check("Fortress: nobody asks him to pick a kit", menu.asks == &"", menu.asks)
	for outpost in run.outposts:
		outpost.hurt(99999.0, outpost.global_position)
	await _ticks(5)
	_check("Watch: nor while the Thunderclast kneels", run.breaker_kneels() and run.progress.wave_wait(3) == run.tuning.wave_interval,
			"%.0f s" % run.progress.wave_wait(3))


func _check_gates() -> void:
	await _at(&"gates", [&"shelf"])
	var gates: KitGates = run.gates
	var layout: KitMapLayout = run.layout
	await _ticks(10)
	var ground: StationGround = run.get_node(^"StationGround")
	var blocked: Callable = func() -> Array:
		return range(3).filter(func(i: int) -> bool: return ground.is_blocked_at(layout.gates[i].x, layout.gates[i].y))
	_check("Gates: he can see it, all the way up", gates._stone._body.position.y > gates._stone.height * 0.49, "%.1f" % gates._stone._body.position.y)
	_check("Gates: one of three is shut from the start", blocked.call() == [gates.now], "%s, shut %d" % [blocked.call(), gates.now])
	var seen: Dictionary[int, bool] = {gates.now: true}
	var right: bool = true
	var walks: bool = true
	for i in 12:
		var was: int = gates.now
		gates._on_wave_sent(1 + tuning.gate_waves * (i + 1))
		var coming: int = gates.next
		await _seconds(tuning.gate_warning - 0.5)
		right = right and gates.now == was
		# He stands where it comes up.
		taln.global_position = KitMapLayout.on_ground(layout.gates[coming]) + Vector3.UP * 0.05
		await _seconds(0.7)
		right = right and gates.now == coming and coming != was and blocked.call() == [coming] and taln.is_up()
		for point in layout.gate_points:
			walks = walks and absf(layout.roads[0].points[point].x - layout.gates[coming].x) > 1.0
		seen[coming] = true
		await _ticks(40)
		var out: float = absf(taln.global_position.z - layout.gates[coming].y)
		right = right and out > layout.gate_size.y * 0.5
	_check("Gates: it changes after a warning, never the same twice, and he isn't walled in", right, "")
	_check("Gates: each of them is shut some time", seen.size() == 3, str(seen.keys()))
	_check("Gates: the road goes through one that is open", walks, "")
	_check("Gates: the map's own file stays as it was", (load("res://data/map/kits/gates.tres") as KitMapLayout).roads[0].points[1].x == 0.0, "")
	_check("Gates: nobody else has them", run.layout.gates.size() == 3 and (load("res://data/map/kits/gaps.tres") as KitMapLayout).gates.is_empty(), "")
	# Everybody still gets through, whichever is shut, with somebody in the way as it shuts.
	taln.global_position = Vector3(20, 60, 0)
	taln.process_mode = Node.PROCESS_MODE_DISABLED
	var before: float = run.well_health
	var sent: int = 0
	gates._on_wave_sent(1 + tuning.gate_waves)
	for x: float in [-18.0, -9.0, 0.0, 9.0, 18.0]:
		for z: float in [-48.0, -47.0, -43.0]:
			if z > -44.0 and absf(x) == 9.0:
				continue
			_put(run.walker, Vector3(x, 0, z), false)
			sent += 1
	var ticks: int = 0
	while swarm.get_alive_count() > 0 and ticks < 60 * 90:
		await physics_frame
		ticks += 1
		for guard in run.units():
			guard.crumble(false)
	_check("Gates: whoever comes gets past it", swarm.get_alive_count() == 0 and absf(before - run.well_health - sent * run.tuning.well_cost) < 0.1,
			"%d left of %d after %d s" % [swarm.get_alive_count(), sent, ticks / 60])


func _check_field() -> void:
	await _at(&"quiet_field", [&"shelf", &"watch", &"gates"])
	var station: KitStation = run.story.station
	var ground: StationGround = run.get_node(^"StationGround")
	var fits: bool = Array(station.wave_places).all(func(at: Vector2) -> bool:
		return run.map_rect.grow(-3.5).has_point(at) and not ground.is_blocked_at(at.x, at.y))
	_check("Field: every place a wave can come from is open ground", fits, str(station.wave_places))
	var places: Array[int] = []
	var near: bool = true
	for i in 10:
		run._next_wave = 0.0
		await _ticks(2)
		run._next_wave = 1.0e9
		places.append(run.story.wave_place)
		var from: Vector3 = KitMapLayout.on_ground(station.wave_places[run.story.wave_place])
		for slot: int in run.everyone():
			near = near and swarm.get_enemy_position(slot).distance_to(from) < 7.0
		swarm.clear_all()
	var twice: bool = false
	for i in range(1, places.size()):
		twice = twice or places[i] == places[i - 1]
	_check("Warning: a wave comes from one place, and the next from another", near and not twice and places.max() > 1, str(places))
	var me: Vector3 = taln.global_position
	_check("Warning: his map shows only who is near", run.story.shows(me + Vector3(station.sees - 1.0, 0, 0)) and not run.story.shows(me + Vector3(station.sees + 1.0, 0, 0)), "")
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	await _ticks(5)
	_check("Field: with the Fortress down he has all four", run.owned_kits().size() == 4 and run.hand == run.summon()
			and _new(run.plague()).size() == 2 and _new(run.earth()).size() == 2, "")
	run.progress._in_spell = true
	for i in 8:
		run.progress._had = false
		run.progress._untouched = &""
		await _ticks(2)
	_check("Field: three new things and no more", _new(run.summon()) == [&"hound", &"call", &"sling"], str(_new(run.summon())))


## What a kit has learned on the way, in its order.
func _new(kit: Kit) -> Array[StringName]:
	return kit.order.filter(func(one: StringName) -> bool: return kit.known.get(one, false))


func _check_ends() -> void:
	await _at(&"shelf")
	var menu: KitMenu = run.get_node(^"KitMenu")
	run._hurt_well(9999.0)
	await _seconds(4.0)
	var texts: String = " ".join(menu.end_lines(Cycle.Outcome.CLOSED))
	_check("End: a run he didn't Hold is a mark, and he goes again", menu.asks == &"end" and meta.station_marks == 1 and meta.stations_held.is_empty()
			and _screen(menu).contains(KitTalkText.pieces(&"shelf.closed")[0][0][1]) and menu.option_texts()[0].contains(KitText.AGAIN), texts)
	await _at(&"shelf")
	menu = run.get_node(^"KitMenu")
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	run.breaker.hurt(99999.0, run.breaker.global_position)
	await _seconds(4.0)
	texts = " ".join(menu.end_lines(Cycle.Outcome.HELD))
	var row: String = menu.option_texts()[0]
	var end: String = _screen(menu)
	_press(menu, 0)
	var rows: String = _rows_of(menu)
	_check("End: he Held it, and goes on to the two after it", meta.station_marks == 1 and meta.stations_held == [&"shelf"] and meta.kit_runs_held == 0
			and end.contains(KitTalkText.pieces(&"shelf.held")[0][0][1]) and row.contains(KitText.GO_ON) and menu.asks == &"story" and rows.contains("The Long Watch") and rows.contains("The Gates"), rows)


## As he plays it: the game's own scene, and from one station's end to the next map.
func _check_scenes() -> void:
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	paused = false
	meta.wipe()
	change_scene_to_file(RUN)
	var menu: KitMenu = await _next_menu()
	_press(menu, 0)
	_press(menu, 0)
	run = null
	await _next_menu()
	var first: bool = run.layout.id == &"stones" and run.story.is_on() and run.story.station.id == &"shelf" and not paused
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	run.breaker.hurt(99999.0, run.breaker.global_position)
	menu = run.get_node(^"KitMenu")
	for i in 60 * 8:
		if menu.asks == &"end":
			break
		await physics_frame
	_press(menu, 0)
	_press(menu, 1)
	await _next_menu()
	var second: bool = run.layout.id == &"gates" and run.story.is_on() and run.story.station.id == &"gates" and run.hand == run.earth() and not paused
	_check("Scenes: from the start screen to the first station, and from its end to one of the next two", first and second,
			"%s, %s" % [first, second])
	# Started over from the pause menu, it is that station again (P2-154).
	var pause: PauseMenu = run.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	pause.press(&"start_over")
	pause.press(&"start_over")
	run = null
	await _next_menu()
	_check("Scenes: started over from the pause menu, he is at the same station again", run.story.is_on() and run.story.station.id == &"gates" and run.hand == run.earth() and not paused
			and meta.station_marks == 1, "")
	pause = run.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	pause.press(&"to_start")
	pause.press(&"to_start")
	menu = await _next_menu()
	_check("Scenes: from the pause to the start screen, he can pick again", menu.asks == &"start" and KitStory.chosen == &"" and meta.station_marks == 1, menu.asks)
	# By the keys themselves: the menu is out of the tree once the next map is
	# asked for, and whatever it does after that closes a release build (v1.73).
	menu._held = 0.0
	await _key(KEY_2)
	var asked: StringName = menu.asks
	menu._held = 0.0
	await _key(KEY_1)
	run = null
	await _next_menu()
	_check("Scenes: a number key goes to another map, and the menu does nothing after it", asked == &"past" and run.layout.id == &"eleven"
			and run.story.is_past(), "%s, %s" % [asked, run.layout.id])
	paused = false
	unload_current_scene()
	run = null
	Cycle.director().scene_override = ""
	await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		root.push_input(key)
	for i in 30:
		await process_frame


func _next_menu() -> KitMenu:
	for i in 20:
		await process_frame
	run = current_scene as KitRun
	return run.get_node(^"KitMenu")
