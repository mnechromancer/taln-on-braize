extends "res://tools/checks/p2_41_base.gd"
## P2-147 (spec v2.61): practice. The screen he picks from and who he hasn't met; each of the
## eleven, where it stands and what he has there; what counts, his fastest, and the next one;
## the Well that takes no harm; a Fortress and the three Thunderclasts, which come again; which
## map has the round one; the pause; that nothing of it is kept or told; the runs after it.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_147_checks.gd

var practice: KitPractice
var tuning: KitPracticeTuning = KitPractice.tuning
var menu: KitMenu
var downs: Array = []


func _run() -> void:
	root.size = Vector2i(1280, 720)
	KitKnack.tuning.on = false
	await _check_screen()
	await _check_each()
	await _check_counts()
	await _check_well()
	await _check_fortress()
	await _check_clasts()
	await _check_round()
	await _check_pause()
	await _check_begun_again()
	await _check_nothing_kept()
	await _check_runs_count()
	await _check_after_a_run()
	print("\nMANUAL  Practice in a window with each kit: whether what stands there comes fast enough, and whether the time is about him.")


## A map with its start screen up, and nobody has begun anything.
func _open(map: StringName = &"two") -> void:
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
	practice = run.practice
	menu = run.get_node(^"KitMenu")
	downs.clear()
	practice.down.connect(func(what: StringName, seconds: float, best: bool) -> void: downs.append([what, seconds, best]))
	for i in 10:
		await process_frame


## He practises this, and stands where nobody of them gets at him.
func _practise(what: StringName, map: StringName = &"two") -> void:
	await _open(map)
	menu._shut()
	practice.begin(what)
	await _ticks(3)


func _kill_all() -> void:
	swarm.set_striker(1)
	swarm.blast(taln.global_position, 500.0, 1.0e6, Damage.Type.KINETIC, 0.0, 0.0, 60.0)


func _tiles() -> Array[Button]:
	return menu._rows.filter(func(row: Button) -> bool: return row.has_meta(&"picture"))


func _check_screen() -> void:
	meta.wipe()
	await _open()
	var texts: Array[String] = menu.option_texts()
	var row: int = texts.find_custom(func(text: String) -> bool: return text.ends_with(KitText.PRACTICE_ROW))
	_check("Screen: the start screen has a row for it", menu.asks == &"start" and row > 0, str(texts))
	var tests: bool = run.story.tuning.try_on
	run.story.tuning.try_on = false
	menu._held = 0.0
	menu.press(row)
	await process_frame
	var tiles: Array[Button] = _tiles()
	var shut: Array = tiles.filter(func(one: Button) -> bool: return one.disabled)
	_check("Screen: eleven of them, each with its picture", menu.asks == &"practice" and tiles.size() == KitPractice.ALL.size() and KitPractice.ALL.all(func(id: StringName) -> bool: return KitIcons.has(KitPractice.icon(id))), str(tiles.size()))
	_check("Screen: whom he hasn't met he can't pick yet, and it doesn't say who that is", shut.size() == KitPractice.ALL.size() - 2 and shut.all(func(one: Button) -> bool: return one.text == "?"), "%d shut" % shut.size())
	meta.know_kit_hint(&"kit_duelist")
	meta.bring_down({&"ram": 3})
	menu.ask_practice()
	await process_frame
	tiles = _tiles()
	var open: Array = tiles.filter(func(one: Button) -> bool: return not one.disabled).map(func(one: Button) -> String: return one.text)
	_check("Screen: whom he has met in a run or brought down, he can", open.size() == 4 and open.has("Duelist") and open.has("The one that runs"), str(open))
	var note: Array = tiles[KitPractice.ALL.find(&"ram")].find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text)
	_check("Screen: a tile says how many of these he has brought down", note.has("3 down"), str(note))
	run.story.tuning.try_on = true
	menu.ask_practice()
	await process_frame
	var picks: Array = range(_tiles().size()).map(func(i: int) -> bool: return _tiles()[i].get_children().any(func(one: Node) -> bool: return one is Label and (one as Label).text == str(i + 1)))
	_check("Screen: a number only where a key picks it (P2-150)", picks.slice(0, 9).all(func(one: bool) -> bool: return one) and not picks.slice(9).any(func(one: bool) -> bool: return one), str(picks))
	_check("Screen: testers can pick all of them", _tiles().all(func(one: Button) -> bool: return not one.disabled), "")
	run.story.tuning.try_on = tests
	var lines: Array[String] = []
	for id in KitPractice.ALL:
		var line: String = KitText.practice_line(id, 7.25)
		if line.contains("{") or not line.contains("7.") or KitText.practice_name(id).is_empty() or KitText.practice_aim(id, 123, 59.94).length() >= 60:
			lines.append(id)
	_check("Screen: each says what to do about it and his fastest, and fits the HUD's line", lines.is_empty(), str(lines))
	menu._held = 0.0
	menu.press(menu._rows.size() - 1)
	for i in 6:
		await process_frame
	_check("Screen: back is the start screen", menu.asks == &"start" and not practice.on, String(menu.asks))
	meta.wipe()


## Each of them, on the map the start screen begins with.
func _check_each() -> void:
	var wrong: Array[String] = []
	var harmed: Array[String] = []
	for id in KitPractice.ALL:
		if id == KitPractice.WHEEL:
			continue
		await _practise(id)
		var them: int = swarm.get_alive_count()
		var kits: bool = run.owned_kits().size() == 4 and run.kits.all(func(kit: Kit) -> bool: return kit.next_ability() == &"")
		var there: bool = false
		var off: float = 0.0
		if practice.stone:
			off = Vector2(practice.stone.global_position.x - taln.global_position.x, practice.stone.global_position.z - taln.global_position.z).length()
			there = them == 0 and absf(off - tuning.stone_far) < 6.0 and KitPractice.kind_of(practice.stone) == id
		elif id == KitPractice.CROWD:
			there = them == tuning.walkers[id] + tuning.crowd_runners + tuning.crowd_slingers + tuning.crowd_brutes
			off = tuning.far
		else:
			there = run.foes.nearest_of(id).size() == tuning.many.get(id, 1) and them >= tuning.many.get(id, 1) + tuning.walkers.get(id, 0)
			off = run.foes.nearest_of(id)[0].at.distance_to(taln.global_position) if there else 0.0
		var ahead: Vector3 = (practice.stone.global_position if practice.stone else swarm.get_enemy_position(run.everyone()[0])) - taln.global_position
		var turned: float = absf(angle_difference(camera.yaw, KitTaln.bearing_of(ahead)))
		if not there or not kits or off < 8.0 or off > 34.0 or turned > 0.6 or run.over:
			wrong.append("%s: %d there, %.0f m, %.1f rad" % [id, them, off, turned])
		if run.kits.any(func(kit: Kit) -> bool: return kit.auto_on):
			harmed.append(id)
	await _open()
	KitLandView.show_title(run, run.landmark())
	menu._shut()
	practice.begin(&"kit_lamp")
	_check("Each: the camera is behind him at once, not up at what stands behind the map", camera.lifted_share == 0.0 and camera.view == KitCamera.View.BEHIND, "%.1f" % camera.lifted_share)
	_check("Each: it stands before him at once, in his view, and he has everything", wrong.is_empty(), str(wrong))
	_check("Each: the kits he has put away do nothing by themselves", harmed.is_empty(), str(harmed))


func _check_counts() -> void:
	await _practise(&"kit_duelist")
	taln.health.set_invulnerable(&"check", true)
	run.take_kit(run.earth())
	run.summon().auto_on = true
	await _seconds(1.0)
	_kill_all()
	await _ticks(4)
	var first: float = meta.practice_best.get(&"kit_duelist", 0.0)
	_check("Counts: it is down, with the time it took", downs.size() == 1 and downs[0][0] == &"kit_duelist" and downs[0][1] > 0.9 and downs[0][1] < 1.4 and not downs[0][2] and practice.many == 1, str(downs))
	_check("Counts: that is his fastest, and one more of them", is_equal_approx(first, downs[0][1]) and meta.downed.get(&"kit_duelist", 0) == 1, "%.2f, %s" % [first, meta.downed])
	_check("Counts: the line up there says so", run.aim_text().contains("1 down") and run.aim_text().contains(KitText.seconds(first)) and run.aim_icon() == &"kit_duelist", run.aim_text())
	_check("Counts: his name is on his bar, so it isn't up there too; who has no bar has it there (P2-152)", not run.aim_text().contains(KitText.practice_name(&"kit_duelist"))
			and KitText.practice_aim(&"kit_lamp", 2, 0.0, false).contains(KitText.practice_name(&"kit_lamp")), run.aim_text())
	await _seconds(tuning.again - 0.3)
	var nobody: bool = run.foes.nearest_of(&"kit_duelist").is_empty()
	var waits: Array = [run.progress.share_text(), run.progress.share()]
	await _seconds(0.5)
	var there: Array = [KitText.with_buttons(run.progress.share_text()), run.progress.share()]
	_check("Counts: the bar at the left says that another one comes and fills until then, and how to stop once it is there (P2-154)",
			waits[0] == KitText.PRACTICE_AGAIN and waits[1] > 0.8 and there[0].begins_with(KitText.button(&"pause") + ":") and there[1] == 0.0, "%s, %s" % [waits, there])
	_check("Counts: after a moment there is another", nobody and run.foes.nearest_of(&"kit_duelist").size() == 1, "")
	_check("Counts: with the same kit in his hand, and the ones he let go on by themselves", run.hand == run.earth() and run.summon().auto_on and not run.plague().auto_on, "")
	_kill_all()
	await _ticks(4)
	_check("Counts: one that goes faster is his fastest now", downs.size() == 2 and downs[1][2] and meta.practice_best[&"kit_duelist"] < first, str(downs))
	await _seconds(tuning.again + 3.0)
	_kill_all()
	await _ticks(4)
	_check("Counts: a slower one isn't", downs.size() == 3 and not downs[2][2] and is_equal_approx(meta.practice_best[&"kit_duelist"], downs[1][1]) and practice.many == 3, str(downs))
	var file: Meta = Meta.new()
	file.path = meta.path
	file.load_state()
	_check("Counts: both are in his file", file.downed.get(&"kit_duelist", 0) == 3 and is_equal_approx(file.practice_best.get(&"kit_duelist", 0.0), meta.practice_best[&"kit_duelist"]), str(file.downed))
	file.free()
	await _practise(KitPractice.CROWD)
	taln.health.set_invulnerable(&"check", true)
	await _seconds(0.5)
	swarm.set_striker(1)
	_kill_all()
	await _ticks(3)
	_check("Counts: a crowd is one", downs.size() == 1 and meta.downed.get(KitPractice.CROWD, 0) == 1, str(downs))
	# They go on coming while no wave does.
	await _seconds(30.0)
	_check("Counts: no wave comes, however long he takes", run.wave == 0 and run.structures().of_kind(&"kit_guard").is_empty(), "wave %d" % run.wave)


## What gets in is gone, and that is all.
func _check_well() -> void:
	await _practise(&"kit_student")
	taln.health.set_invulnerable(&"check", true)
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -40.0))
	for i in 60 * 40:
		await physics_frame
		if not downs.is_empty():
			break
	_check("The Well: one that gets in leaves it whole", run.got_in >= 1 and is_equal_approx(run.well_health, run.tuning.well_health) and not run.over, "%d in, %.0f" % [run.got_in, run.well_health])
	_check("The Well: and it is no time of his", downs.size() == 1 and is_inf(downs[0][1]) and not meta.practice_best.has(&"kit_student") and practice.many == 0, str(downs))
	await _seconds(tuning.again + 0.3)
	_check("The Well: there is another all the same", run.foes.nearest_of(&"kit_student").size() == 1, "")
	_check("The Well: nobody warns him of it", not run.watch.warns and not run.watch.presses and not run.says_well(), "")


func _check_fortress() -> void:
	await _practise(KitPractice.FORT)
	taln.health.set_invulnerable(&"check", true)
	var other: KitFoeStone = run.outposts.filter(func(one: KitFoeStone) -> bool: return one != practice.stone)[0]
	_check("A Fortress: the arrow is on this one, and only it throws", run.goal_stone() == practice.stone and practice.keeps_still(other) and not practice.keeps_still(practice.stone), "")
	taln.health.set_invulnerable(&"check", false)
	taln.take_blow(1.0e6, practice.stone.global_position)
	await _ticks(3)
	var down: bool = not taln.is_up()
	for i in 1200:
		if taln.is_up():
			break
		await physics_frame
	await _ticks(3)
	_check("A Fortress: he comes back before it, not at the Well (P2-150)", down and absf(taln.global_position.distance_to(practice.stone.global_position) - tuning.stone_far) < 7.0, "%.0f m" % taln.global_position.distance_to(practice.stone.global_position))
	taln.health.set_invulnerable(&"check", true)
	run.take_kit(run.summon())
	await _seconds(1.0)
	_check("A Fortress: up there is only its bar (P2-150)", _bars_there() == [run.layout.roads[practice.stone.road].id], str(_bars_there()))
	var stone: KitFoeStone = practice.stone
	_check("A Fortress: it has what the first stations' have, not what four kits get (P2-152)", is_equal_approx(stone.max_hp, run.tuning.outpost_health * tuning.stones), "%.0f" % stone.max_hp)
	var at: Vector3 = stone.global_position
	stone.hurt(1.0e9, at)
	await _ticks(3)
	_check("A Fortress: it falls, and that ends nothing", stone.is_down and downs.size() == 1 and not run.over and run.breaker.is_shut and meta.downed.get(KitPractice.FORT, 0) == 1, str(downs))
	_check("A Fortress: nobody joins him for it", run.units().filter(func(u: KitUnit) -> bool: return u.on_road).is_empty(), "")
	await _seconds(tuning.again_stone + 0.3)
	_check("A Fortress: then it stands again, whole, and he before it with the same kit", not practice.stone.is_down and practice.stone.share() > 0.99 and practice.stone.global_position.distance_to(at) < 0.1
			and absf(taln.global_position.distance_to(at) - tuning.stone_far) < 7.0 and run.hand == run.summon() and practice.many == 1, "%.0f m, %s" % [taln.global_position.distance_to(at), run.hand.id])


## Whose bars there are at the top of the picture.
func _bars_there() -> Array[StringName]:
	var hud: KitHud = run.find_children("*", "KitHud", true, false)[0]
	return hud._bars.keys().filter(func(one: StringName) -> bool: return (hud._bars[one].cell as Control).is_visible_in_tree())


func _check_clasts() -> void:
	var wrong: Array[String] = []
	for id: StringName in KitPractice.CLASTS:
		await _practise(id)
		taln.health.set_invulnerable(&"check", true)
		var it: KitFoeStone = run.breaker
		if it.is_shut or it.kind != KitPractice.CLASTS[id] or run.breaker_walks or run.goal_stone() != it:
			wrong.append("%s kneels" % id)
		run._open_for = tuning.kneels - 0.5
		await _seconds(0.8)
		if not run.breaker_walks:
			wrong.append("%s doesn't get up" % id)
		if run.habit:
			run.habit.reset()
			run.habit.left = 1.0e9
		# It is there already.
		it.global_position = run.well_at() + Vector3(0.0, 0.0, -5.0)
		run.breaker_at_well()
		await _seconds(run.tuning.stone_first_blow + 0.4)
		if run.well_blows < 1 or run.over or run.well_health < run.tuning.well_health:
			wrong.append("%s: %d blows, %.0f left" % [id, run.well_blows, run.well_health])
		it.hurt(1.0e9, it.global_position)
		await _ticks(3)
		if not it.is_down or run.over or downs.size() != 1 or meta.downed.get(id, 0) != 1:
			wrong.append("%s falls: over %s, %s, %s" % [id, run.over, downs, meta.downed])
		await _seconds(tuning.again_stone + 0.5)
		if it.is_down or it.share() < 0.99 or run.breaker_walks or run.strikes_well or it.kind != KitPractice.CLASTS[id] or practice.many != 1 \
				or it.global_position.distance_to(KitMapLayout.on_ground(run.layout.breaker)) > 0.5:
			wrong.append("%s isn't there again" % id)
	_check("Thunderclasts: each kneels, gets up soon, strikes the Well for nothing, falls, and is there again", wrong.is_empty(), str(wrong))


func _check_round() -> void:
	var maps: Array[StringName] = menu.maps()
	var here: KitMapLayout = KitMapLayout.of(&"two")
	var there: KitMapLayout = KitMapLayout.of(KitPractice.map_for(KitPractice.WHEEL, here, maps))
	_check("Round Fortress: it is on another map, everybody else is here", there != here and there.roads.any(func(road: KitRoad) -> bool: return road.fort == KitFoeStone.WHEEL)
			and KitPractice.map_for(&"kit_lamp", here, maps) == &"two" and KitPractice.map_for(KitPractice.WHEEL, KitMapLayout.of(&"round"), maps) == &"round", "")
	var without: Array[String] = []
	for map: StringName in KitText.MAPS:
		for id: StringName in [KitPractice.FORT, KitPractice.WHEEL]:
			var goes_to: KitMapLayout = KitMapLayout.of(KitPractice.map_for(id, KitMapLayout.of(map), maps))
			if not goes_to.roads.any(func(road: KitRoad) -> bool: return (road.fort == KitFoeStone.WHEEL) == (id == KitPractice.WHEEL)):
				without.append("%s from %s on %s" % [id, map, goes_to.id])
	_check("Round Fortress: from every map, both kinds are where he is taken (P2-152)", without.is_empty() and KitText.MAPS.size() > 8, str(without))
	_check("Round Fortress: from Roshar he goes back to Braize", KitPractice.map_for(&"kit_lamp", KitMapLayout.of(&"lake"), maps) == maps[0], "")
	KitPractice.chosen = KitPractice.WHEEL
	await _open(&"round")
	_check("Round Fortress: the map that was loaded for it begins with it", KitPractice.chosen == &"" and practice.on and practice.what == KitPractice.WHEEL and menu.asks == &"" and practice.stone.wheel != null, "")
	taln.health.set_invulnerable(&"check", true)
	practice.stone.hurt(1.0e9, practice.stone.global_position)
	await _seconds(tuning.again_stone + 0.5)
	_check("Round Fortress: it comes again", practice.many == 1 and not practice.stone.is_down and practice.stone.wheel != null, "")


func _check_pause() -> void:
	await _practise(&"kit_porter")
	taln.health.set_invulnerable(&"check", true)
	var pause: PauseMenu = run.pause_menu
	pause.open()
	_check("Pause: it has a row for somebody else", pause.row_texts().has(UiText.PAUSE_ROWS[&"practice"]), str(pause.row_texts()))
	pause.press(&"practice")
	await process_frame
	_check("Pause: there he picks again, and the row he is on is the one he has", menu.asks == &"practice" and paused and not pause.is_open and menu._rows[KitPractice.ALL.find(&"kit_porter")].has_focus(), String(menu.asks))
	menu._held = 0.0
	menu.press(menu._rows.size() - 1)
	await _ticks(3)
	_check("Pause: back is to the one he had", menu.asks == &"" and not paused and practice.what == &"kit_porter" and run.foes.nearest_of(&"kit_porter").size() == 1, "")
	run.take_kit(run.plague())
	menu.ask_practice()
	menu._held = 0.0
	menu.press(KitPractice.ALL.find(&"kit_bearer"))
	await _ticks(3)
	_check("Pause: or somebody else stands there, with the kit he had in his hand", practice.what == &"kit_bearer" and run.foes.nearest_of(&"kit_bearer").size() == 2 and run.foes.nearest_of(&"kit_porter").is_empty() and run.hand == run.plague(), String(practice.what))
	await _fresh()
	run.pause_menu.open()
	_check("Pause: in a run there is no such row", not run.pause_menu.row_texts().has(UiText.PAUSE_ROWS[&"practice"]), "")
	run.pause_menu.close()


## What he raised, threw or called for the last one doesn't stand there for the next (P2-150).
func _check_begun_again() -> void:
	await _practise(&"kit_bearer")
	taln.health.set_invulnerable(&"check", true)
	await _ticks(20)
	var before: Dictionary[String, int] = _what_stands()
	var at: Vector3 = taln.global_position + Vector3(0.0, 0.0, -6.0)
	run.plague().throw_spores(at)
	run.meteor().set_cairn(at + Vector3(3.0, 0.0, 0.0))
	var places: Array[Vector3] = [at + Vector3(-2.0, 0.0, 3.0), at + Vector3(0.0, 0.0, 3.0), at + Vector3(2.0, 0.0, 3.0)]
	run.earth().raise_wall(places)
	run.summon().motes = run.summon().tuning.motes_most
	run.take_kit(run.summon())
	hands.press(&"q")
	await _ticks(3)
	hands.release(&"q")
	await _seconds(1.5)
	swarm.infect_in_radius(taln.global_position, 500.0)
	var ill: int = swarm.get_infected_count()
	var meanwhile: Dictionary[String, int] = _what_stands()
	# Each of his buttons once, with every kit.
	for kit in run.kits:
		run.take_kit(kit)
		for key: StringName in [&"left", &"right", &"q", &"e", &"r"]:
			hands.press(key)
			await _ticks(10)
			hands.release(key)
			await _ticks(4)
	# One is still in the air as he picks the next.
	run.plague().throw_spores(at)
	practice.begin(&"kit_bearer")
	await _seconds(1.5)
	var after: Dictionary[String, int] = _what_stands()
	var more: Array[String] = []
	for what in after:
		if after[what] > before.get(what, 0):
			more.append("%s %d, was %d" % [what, after[what], before.get(what, 0)])
	var had: Array[String] = ["KitCloud", "KitCairn", "KitBlock", "KitUnit"]
	_check("Begun again: he had a cloud, a Cairn, a wall and somebody of his there, and they were ill", had.all(func(what: String) -> bool: return meanwhile.get(what, 0) > before.get(what, 0)) and ill > 0,
			str(had.map(func(what: String) -> int: return meanwhile.get(what, 0))) + ", %d ill" % ill)
	_check("Begun again: none of it is there for the next one", more.is_empty(), str(more))
	_check("Begun again: and none of them is ill", swarm.get_infected_count() == 0 and run.foes.nearest_of(&"kit_bearer").size() == 2 and run.earth().walls.is_empty(), "%d ill" % swarm.get_infected_count())


## How many there are of every kind of thing of ours on the map.
func _what_stands() -> Dictionary[String, int]:
	var all: Dictionary[String, int] = {}
	for node in run.find_children("*", "Node3D", true, false):
		var script: Script = node.get_script()
		if script and not node.is_queued_for_deletion():
			var kind: String = script.get_global_name()
			all[kind] = all.get(kind, 0) + 1
	return all


## What he did there is no run, and he is told as if he had never been there.
func _check_nothing_kept() -> void:
	meta.wipe()
	meta.goes_on = true
	Telemetry.recorder().enabled = true
	Telemetry.recorder().directory = "user://telemetry_147"
	Telemetry.recorder().path = ""
	var before: Dictionary = {}
	for what: String in ["kit_runs_held", "kit_hints", "lights_out", "left_there", "longest", "talk_used", "most_ever", "usual_runs", "fastest_landing", "moments"]:
		before[what] = str(meta.get(what))
	await _practise(&"kit_lamp")
	taln.health.set_invulnerable(&"check", true)
	_check("Kept: a run that goes on doesn't here", not run.onward.on, "")
	await _seconds(3.0)
	practice.begin(KitPractice.CLAST)
	await _ticks(3)
	taln.health.set_invulnerable(&"check", true)
	run._rise()
	await _seconds(1.0)
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	await _seconds(2.0)
	var changed: Array = before.keys().filter(func(what: String) -> bool: return str(meta.get(what)) != before[what])
	_check("Kept: nothing but how many and how fast", changed.is_empty(), str(changed))
	_check("Kept: and no log of a run", Telemetry.recorder().path.is_empty(), Telemetry.recorder().path)
	_check("Kept: a report says what it was", str(run.report_facts().get("practice", "")).begins_with("clast"), str(run.report_facts().get("practice", "")))
	await _fresh(&"meteor", false)
	practice = run.practice
	_check("Kept: the run after it is a run, and he is told what he needs", not practice.on and not meta.hints_rest and meta.kit_hints.has(&"well") and run.onward.on and not Telemetry.recorder().path.is_empty(), str(meta.kit_hints))
	run._next_wave = 0.0
	await _ticks(3)
	_check("Kept: with waves, and a Well that can close", run.wave == 1, "wave %d" % run.wave)
	run._hurt_well(5.0)
	_check("Kept: it takes harm again", is_equal_approx(run.well_health, run.tuning.well_health - 5.0), "%.0f" % run.well_health)
	Telemetry.recorder().enabled = false
	meta.goes_on = false


## In a run he meets them, and what he brings down there counts too.
func _check_runs_count() -> void:
	meta.wipe()
	await _fresh()
	var foe: KitFoes.Foe = run.foes.send(KitFoes.PORTER, taln.global_position + Vector3(0.0, 0.0, -9.0))
	await _ticks(20)
	_check("A run: whom he has met there he can practise on", foe != null and KitPractice.is_met(&"kit_porter", false) and not KitPractice.is_met(&"kit_student", false), str(meta.kit_hints))
	_kill_all()
	await _ticks(5)
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(5)
	_check("A run: so is the Thunderclast that opened", KitPractice.is_met(KitPractice.CLAST, false) and meta.downed.get(KitPractice.FORT, 0) == 2, str(meta.downed))
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	await run.ended
	_check("A run: all he brought down is counted once it is over", run.over and meta.downed.get(KitPractice.CLAST, 0) == 1 and meta.downed.get(&"kit_porter", 0) == 1, str(meta.downed))
	meta.wipe()
	_check("A run: a new file knows nothing of it", meta.downed.is_empty() and meta.practice_best.is_empty(), "")


## A Well has closed: the end screen names whoever did it, and from there he goes back (P2-151).
func _check_after_a_run() -> void:
	KitNoticed.tuning.on = true
	meta.wipe()
	await _fresh()
	practice = run.practice
	taln.health.set_invulnerable(&"check", false)
	taln.take_blow(1.0e6, taln.global_position + Vector3.FORWARD, Damage.Type.KINETIC, &"kit_brute")
	await _ticks(2)
	_check("After a run: nobody while the Well is there", taln.downs == 1 and practice.due() == &"", String(practice.due()))
	run.well_health = 0.0
	var crowd: StringName = practice.due()
	run.noticed.downs_by[&"fortress_round"] = 2
	var wheel: StringName = practice.due()
	run.stone_got_in = true
	run.breaker.be(&"ram")
	_check("After a run: whoever brought him down most, one of many is a crowd, and before all the Thunderclast that got in",
			crowd == KitPractice.CROWD and wheel == KitPractice.WHEEL and KitPractice.CLASTS[practice.due()] == &"ram", "%s, %s, %s" % [crowd, wheel, practice.due()])
	run.queue_free()
	await process_frame
	# From a station to its end, to practice, and back to it.
	KitStory.chosen = &"shelf"
	Cycle.director().scene_override = KitMapLayout.scene_of(&"stones")
	change_scene_to_file(KitMapLayout.scene_of(&"stones"))
	await _next_scene()
	var there: bool = run.story.is_on() and run.story.station.id == &"shelf"
	taln.take_blow(1.0e6, taln.global_position + Vector3.FORWARD, Damage.Type.KINETIC, &"kit_duelist")
	await _ticks(2)
	run.well_health = 0.0
	run._end(Cycle.Outcome.CLOSED)
	for i in 60 * 8:
		if menu.asks == &"end":
			break
		await physics_frame
	var rows: Array[String] = menu.option_texts()
	var row: int = rows.find_custom(func(one: String) -> bool: return one.ends_with(KitText.PRACTICE_DUE % "Duelist"))
	_check("After a run: the end screen has a row for it, and going again is still the first", there and row > 0 and menu._rows[0].has_focus() and rows[0].ends_with(KitText.AGAIN), str(rows))
	menu._held = 0.0
	menu.press(row)
	await _next_scene()
	_check("After a run: it takes him there", practice.on and practice.what == &"kit_duelist" and not run.story.is_on() and run.layout.id == &"stones", "%s on %s" % [practice.what, run.layout.id])
	var pause: PauseMenu = run.pause_menu
	pause.open()
	var texts: Array[String] = pause.row_texts()
	_check("After a run: the pause there has the way back, and says where Start over goes", texts.has(UiText.PAUSE_ROWS[&"back_to"] % KitText.STATIONS[&"shelf"].name)
			and texts.has(KitText.TO_START) and not texts.has(UiText.PAUSE_ROWS[&"start_over"]), str(texts))
	pause.press(&"back_to")
	await _next_scene()
	_check("After a run: one press, and he plays that station again", run.story.is_on() and run.story.station.id == &"shelf" and not practice.on and run.hand != null and not paused, "")
	run.pause_menu.open()
	texts = run.pause_menu.row_texts()
	_check("After a run: there the pause is as it always was", texts.has(UiText.PAUSE_ROWS[&"start_over"]) and not texts.any(func(one: String) -> bool: return one.begins_with("Back to")), str(texts))
	run.pause_menu.close()
	KitPractice.chosen = &"kit_lamp"
	run.pause_menu.open()
	run.pause_menu.press(&"to_start")
	run.pause_menu.press(&"to_start")
	await _next_scene()
	run.pause_menu.open()
	run.pause_menu.press(&"start_over")
	await _next_scene()
	_check("After a run: one press goes from practice to the start screen, and the way back is forgotten", menu.asks == &"start" and KitPractice.back_to == &"" and not practice.on, "%s, %s" % [menu.asks, KitPractice.back_to])
	paused = false
	unload_current_scene()
	run = null
	Cycle.director().scene_override = ""
	KitNoticed.tuning.on = false
	await process_frame


## The next scene, once somebody plays in it or its start screen is up.
func _next_scene() -> void:
	var old: Node = current_scene
	for i in 600:
		await process_frame
		if current_scene is KitRun and current_scene != old:
			run = current_scene as KitRun
			menu = run.get_node_or_null(^"KitMenu")
			if menu and (run.hand or menu.asks == &"start"):
				break
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	practice = run.practice
	await _ticks(3)
