extends "res://tools/checks/p2_41_base.gd"
## The first station for somebody new (P2-172, spec v2.83; Jamison couldn't get past its
## Fortress on 2026-12-30): what makes a station easier the first time and nowhere else,
## who comes to The Shelf, the ground that breaks only once the Fortress is down, the goal
## that says how, how hard he has set it, and that they only call out in a run.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_172_checks.gd

const STORY := "res://data/tuning/kits/kit_story_tuning.tres"

## The stations as they are in the files: the base suite takes the ease off.
var kept: Array[KitStation] = []


func _initialize() -> void:
	for station in (load(STORY) as KitStoryTuning).stations:
		kept.append(station.duplicate())
	super._initialize()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_as_in_the_files()
	_check_files()
	await _check_shelf()
	await _check_how()
	await _check_others()
	await _check_ground()
	await _check_again()
	await _check_hard()
	await _check_settings()
	await _check_calls()
	print("\nMANUAL  Whether somebody who has never played gets past The Shelf, and isn't bored by it.")


func _as_in_the_files() -> void:
	var stations: Array[KitStation] = (load(STORY) as KitStoryTuning).stations
	for i in stations.size():
		for what: String in ["taken", "guards", "fewer", "fortress", "is_plain", "throws_rest", "rule_waits", "says_how"]:
			stations[i].set(what, kept[i].get(what))


func _check_files() -> void:
	var shelf: KitStation = kept[0]
	_check("Files: the first station is the easiest", shelf.id == &"shelf" and shelf.is_plain and shelf.rule_waits and shelf.says_how
			and kept.all(func(one: KitStation) -> bool: return one == shelf or (one.taken > shelf.taken and one.guards <= shelf.guards and not one.is_plain)),
			str(kept.map(func(one: KitStation) -> float: return one.taken)))
	_check("Files: easier takes less, sends fewer and gives him more guards, harder the other way",
			_goes(run_tuning().hard_taken, 1) and _goes(run_tuning().hard_crowd, 1) and _goes(run_tuning().hard_stones, 1)
			and run_tuning().hard_guards[0] > 1.0 and PlaySettings.HARD == run_tuning().hard_taken.size() and UiText.HARD.size() == PlaySettings.HARD, "")


func run_tuning() -> KitRunTuning:
	return load("res://data/tuning/kits/kit_run_tuning.tres")


func _goes(by: PackedFloat32Array, middle: int) -> bool:
	return by[0] < by[middle] and is_equal_approx(by[middle], 1.0) and by[2] > by[middle]


## At that station, as somebody who comes there for the first time, or back at it.
func _at(id: StringName, back: StringName = &"") -> void:
	var stations: Array[KitStation] = (load(STORY) as KitStoryTuning).stations
	var there: KitStation = stations.filter(func(one: KitStation) -> bool: return one.id == id)[0]
	if back != &"":
		meta.stations_held.assign(stations.map(func(one: KitStation) -> StringName: return one.id))
	scene = KitMapLayout.scene_of(there.map)
	await _fresh(there.kit, false)
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(there, false, stations.filter(func(one: KitStation) -> bool: return one.id == back)[0] if back != &"" else null)
	await _ticks(6)
	_quiet(taln.home)


func _guards() -> int:
	return run.structures().of_kind(&"kit_guard").size()


func _check_shelf() -> void:
	meta.wipe()
	await _at(&"shelf")
	var before: float = taln.health.current
	taln.take_blow(20.0, taln.global_position + Vector3.RIGHT)
	_check("The Shelf: a blow counts a good deal less", is_equal_approx(before - taln.health.current, 20.0 * kept[0].taken), "%.1f of 20" % (before - taln.health.current))
	taln.health.current = before
	var kinds := {}
	var most: int = 0
	run.wave = 0
	for wave in 13:
		run._next_wave = 0.0
		run._send_waves(0.01)
		for slot: int in swarm.indices_in_radius(Vector3(0.0, 0.0, -80.0), 300.0):
			kinds[swarm.get_enemy_type(slot).id] = true
		if wave == 0:
			most = swarm.get_alive_count()
			_check("The Shelf: his guards come in numbers he can see", _guards() == roundi(run.tuning.guards * run.layout.guards_times * kept[0].guards), "%d beside %d of them" % [_guards(), most])
		_quiet_swarm()
	_check("The Shelf: only walkers and runners, however long it goes on", kinds.keys().all(func(id: StringName) -> bool: return id in [&"kit_walker", &"kit_runner"]) and kinds.size() == 2
			and run.foes._foes.is_empty(), str(kinds.keys()))
	await _at(&"watch")
	before = taln.health.current
	taln.take_blow(20.0, taln.global_position + Vector3.RIGHT)
	_check("The next one: less than anywhere else, more than here", before - taln.health.current > 20.0 * kept[0].taken and before - taln.health.current < 20.0, "%.1f of 20" % (before - taln.health.current))


func _quiet_swarm() -> void:
	swarm.clear_all()


func _check_how() -> void:
	meta.wipe()
	await _at(&"shelf")
	var stone: KitFoeStone = run.outposts[0]
	_check("How: the goal says it, with his button in it", run.aim_text() == KitText.HOW and KitText.with_buttons(run.aim_text()).to_lower().contains("button")
			and KitText.with_buttons(KitText.HOW_AGAIN).length() < 60, KitText.with_buttons(run.aim_text()))
	var by: Vector3 = stone.global_position + Vector3(0.0, 0.0, stone.radius + 3.0)
	run.landed_hard.emit(by, 8.0, 0)
	_check("How: a small hop onto it isn't it", run.aim_text() == KitText.HOW, run.aim_text())
	taln.reset_body(Vector3(by.x, 0.0, by.z))
	_check("How: before it, he is told to go away again", run.aim_text() == KitText.HOW_AWAY, run.aim_text())
	run.landed_hard.emit(by, 30.0, 0)
	taln.reset_body(Vector3(0.0, 0.0, -12.0))
	_check("How: once he has landed on it, the same again", run.aim_text() == KitText.HOW_AGAIN, run.aim_text())
	stone.hurt(1.0e6, stone.global_position)
	await _ticks(3)
	_check("How: it is down, and he knows", run.aim_text() == KitText.AIM_BREAKER, run.aim_text())
	await _at(&"shelf")
	_check("How: the next time nobody tells him", run.aim_text() == KitText.AIM_OUTPOSTS[1], run.aim_text())


## The other three kits, each at the station where he gets it.
func _check_others() -> void:
	meta.wipe()
	await _at(&"watch")
	var watch: String = run.aim_text()
	await _at(&"quiet_field")
	var army: String = run.aim_text()
	await _at(&"gates")
	var wall: String = run.aim_text()
	var stone: KitFoeStone = run.goal_stone()
	var by: Vector3 = stone.global_position + Vector3(0.0, 0.0, stone.radius + 14.0)
	taln.reset_body(Vector3(by.x, 0.0, by.z + 5.0))
	run.earth().raise_wall(run.earth().across(Vector3(by.x, 0.0, by.z), 0.0, 3))
	await _ticks(4)
	_check("The other kits: each is told what breaks a Fortress with it", [watch, army, wall] == [KitText.HOW_EYE, KitText.HOW_ARMY, KitText.HOW_WALL]
			and run.aim_text() == KitText.HOW_PUSH, "%s | %s | %s | %s" % [watch, army, wall, run.aim_text()])
	for i in run.outposts.size():
		run.outposts[i].hurt(1.0e6, run.outposts[i].global_position)
	_check("The other kits: gone once he has broken one, and only with that kit", meta.kit_hints.has(&"fortress_how_earth") and not meta.kit_hints.has(&"fortress_how_plague"), str(meta.kit_hints))
	_check("The other kits: every one of these fits", [KitText.HOW, KitText.HOW_AWAY, KitText.HOW_AGAIN, KitText.HOW_EYE, KitText.HOW_WALL, KitText.HOW_PUSH, KitText.HOW_ARMY].all(
			func(text: String) -> bool: return KitText.with_buttons(text).length() < 65), "")


func _check_ground() -> void:
	meta.wipe()
	await _at(&"shelf")
	run.landed_hard.emit(Vector3(0.0, 0.0, -20.0), 20.0, 0)
	_check("The ground: it bears him while the Fortress stands", run.story.holes.is_empty(), str(run.story.holes.size()))
	run.outposts[0].hurt(1.0e6, run.outposts[0].global_position)
	await _ticks(3)
	run.landed_hard.emit(Vector3(0.0, 0.0, -20.0), 20.0, 0)
	_check("The ground: once it is down, it breaks", run.story.holes.size() == 1, str(run.story.holes.size()))


func _check_again() -> void:
	await _at(&"shelf", &"watch")
	var before: float = taln.health.current
	taln.take_blow(20.0, taln.global_position + Vector3.RIGHT)
	run.landed_hard.emit(Vector3(0.0, 0.0, -20.0), 20.0, 0)
	_check("Back at it: none of that", is_equal_approx(before - taln.health.current, 20.0) and run.story.holes.size() == 1 and not run.story.is_plain()
			and run.story.guards() == 1.0 and run.story.how_text() == "", "%.1f of 20" % (before - taln.health.current))
	scene = RUN
	await _fresh(&"meteor", false)
	before = taln.health.current
	taln.take_blow(20.0, taln.global_position + Vector3.RIGHT)
	_check("In free play: none of it either", is_equal_approx(before - taln.health.current, 20.0) and run.aim_text() == KitText.AIM_OUTPOSTS[2], run.aim_text())


func _check_hard() -> void:
	meta.wipe()
	var took: Array[float] = []
	var came: Array[int] = []
	var guards: Array[int] = []
	var stands: Array[float] = []
	for hard in PlaySettings.HARD:
		PlaySettings.hard = hard
		await _fresh(&"meteor", false)
		await _ticks(2)
		stands.append(run.outposts[0].max_hp)
		var before: float = taln.health.current
		taln.take_blow(20.0, taln.global_position + Vector3.RIGHT)
		took.append(before - taln.health.current)
		run._next_wave = 0.0
		run._send_waves(0.01)
		came.append(swarm.get_alive_count())
		guards.append(_guards())
	PlaySettings.hard = 1
	_check("How hard: a blow, a wave and a Fortress, each more than the one before", took[0] < took[1] and took[1] < took[2] and came[0] < came[1] and came[1] < came[2]
			and stands[0] < stands[1] and stands[1] < stands[2] and guards[0] > guards[1], "%s, %s, %s, %s" % [took, came, stands, guards])


func _check_settings() -> void:
	PlaySettings.hard_first = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://checks_settings_new.json"))
	PlaySettings.redirect("user://checks_settings_new.json")
	_check("Settings: somebody new begins with easier, and as many come after a good run", PlaySettings.hard == 0 and not PlaySettings.answers, "")
	var page: SettingsMenu = run.pause_menu.settings
	page.change(&"hard", 1)
	var shows: String = page._value(&"hard")[0]
	PlaySettings.redirect(SETTINGS)
	PlaySettings.redirect("user://checks_settings_new.json")
	_check("Settings: he can change it, and it is kept", PlaySettings.hard == 1 and shows == UiText.HARD[1], shows)
	SaveFile.write("user://checks_settings_new.json", {"answers": true})
	PlaySettings.redirect("user://checks_settings_new.json")
	_check("Settings: a file from before didn't choose that more of them come", not PlaySettings.answers, "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://checks_settings_new.json"))
	PlaySettings.hard_first = 1
	PlaySettings.redirect(SETTINGS)


func _check_calls() -> void:
	Meta.talk_first = KitTalk.Much.CALLS
	meta.wipe()
	await _at(&"watch")
	var talk: KitTalk = run.story.talk
	_check("Calls: that is what they do for somebody who hasn't chosen", meta.talk_much == KitTalk.Much.CALLS, "")
	talk.moment(&"watch.begin", 0.0)
	_check("Calls: nothing to begin with, no remark, no bet, nothing after the run", not talk.is_busy() and not talk.remark(KitTalk.CROWD, true) and talk.last_words(true).is_empty()
			and talk.tell_a_piece().is_empty(), "")
	var long: Array[String] = []
	var none: Array[String] = []
	for pool: StringName in KitTalkText.book():
		if not String(pool).begins_with(KitTalk.SHORT):
			continue
		if KitTalkText.pieces(StringName("bark." + String(pool).trim_prefix(KitTalk.SHORT))).is_empty():
			none.append(pool)
		for piece: Array in KitTalkText.pieces(pool):
			if piece.size() != 1 or piece[0][0] != KitTalkText.LETTERS["U:"] or String(piece[0][1]).length() > 45:
				long.append(pool)
	_check("Calls: one short line of Toa'uma's each, and all of them are called out somewhere", long.is_empty() and none.is_empty(), "%s %s" % [long, none])
	talk.reset()
	var said: bool = talk.call_out(KitTalk.AT_WELL)
	await _ticks(60)
	_check("Calls: the short one is said, and it is a call", said and talk.is_call() and String(talk._name).begins_with(KitTalk.SHORT), String(talk._name))
	talk.reset()
	_check("Calls: what he can't do anything about isn't called out", not talk.call_out(KitTalk.DOWN), "")
	Meta.talk_first = KitTalk.Much.ALL
	meta.wipe()
