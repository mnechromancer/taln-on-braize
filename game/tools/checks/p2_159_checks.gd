extends "res://tools/checks/p2_41_base.gd"
## P2-159 (spec v2.70): they answer how he does. After a run that went well more of
## them come on the next one, after one that didn't fewer again; how many, and
## nothing else. The end screen says so, a row in the settings turns it off, and
## where there is something of its own for it (the whole way, Roshar, practice, a
## run that goes on, a station he only tries) it isn't there.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_159_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var tuning: KitAnswerTuning = KitAnswer.tuning
var talks: Array[StringName] = []


func _run() -> void:
	tuning.on = true
	PlaySettings.answers = true
	root.size = Vector2i(1280, 720)
	await _check_free()
	await _check_how_it_went()
	await _check_station()
	await _check_nowhere_else()
	await _check_switch()
	print("\nMANUAL  Whether a run after three good ones is more fun than the first, and where it is too much.")


## A station, begun like from the stations screen or tried.
func _at(id: StringName, only_try: bool = false, way: KitMarch.State = null) -> void:
	var station: KitStation = load(STATIONS % id)
	await _map(station.map)
	talks.clear()
	run.story.talk.began.connect(func(what: StringName, _index: int) -> void: talks.append(what))
	run.story.begin(station, only_try, null, way)
	await _ticks(6)
	_quiet(taln.home)


func _map(map: StringName) -> void:
	paused = false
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
	Cycle.director().next_seed = 159
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()


func _on(menu: KitMenu) -> String:
	return " ".join(menu.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text))


## So many of them come with wave number this.
func _wave(number: int) -> int:
	swarm.clear_all()
	run.wave = number - 1
	run._next_wave = 0.0
	await _ticks(2)
	run._next_wave = 1.0e9
	var many: int = 0
	for slot: int in run.everyone():
		many += int(swarm.get_enemy_type(slot) == run.walker)
	swarm.clear_all()
	return many


## How it goes on after a run that ended like that. left: what is in the Well.
func _after(steps: int, held: bool, left: float, downs: int = 0) -> int:
	meta.goes_well = steps
	run.answer.begin()
	run.well_health = run.tuning.well_health * left
	taln.downs = downs
	run.answer.finish(held)
	return meta.goes_well


func _check_free() -> void:
	await _fresh(&"meteor", true)
	_check("First: as many as ever", run.answer.counts() and run.answer.steps == 0 and is_equal_approx(run.answer.crowd(), 1.0), "%d" % run.answer.steps)
	var first: int = await _wave(8)
	var tougher: float = run._tougher()
	var stone: float = run.full_health(run.breaker)
	run._end(Cycle.Outcome.HELD)
	await _seconds(4.0)
	var menu: KitMenu = run.get_node(^"KitMenu")
	_check("Held with a full Well: one step more, and the end screen says so", meta.goes_well == 1 and _on(menu).contains(KitText.END_MORE), _on(menu).left(300))
	await _fresh(&"meteor", true)
	var more: int = await _wave(8)
	_check("The next run: so many times as many come", run.answer.steps == 1 and absf(more - first * tuning.grows) <= 2.0 and more > first, "%d, %d before" % [more, first])
	_check("The next run: each of them and every stone takes as much as before", is_equal_approx(run._tougher(), tougher) and is_equal_approx(run.full_health(run.breaker), stone), "%.2f, %.0f" % [run._tougher(), run.full_health(run.breaker)])
	var path: String = meta.path
	meta.redirect("user://p2_159_other.json")
	meta.redirect(path)
	_check("It is in the file", meta.goes_well == 1, str(meta.goes_well))


func _check_how_it_went() -> void:
	var most: int = tuning.steps_most
	_check("Well: only so far", _after(most, true, 1.0) == most and is_equal_approx(run.answer.crowd(), pow(tuning.grows, most)) and run.answer.crowd() < 4.0, "%.2f" % run.answer.crowd())
	_check("Well: as many again where some got in, or where he went down often",
			_after(2, true, tuning.well_from - 0.05) == 2 and _after(2, true, 1.0, tuning.downs_most + 1) == 2 and run.answer.turned() == 0, "")
	_check("Well: he may go down once", _after(2, true, 1.0, tuning.downs_most) == 3 and run.answer.turned() == 1, "")
	_check("Not well: one step fewer where it was close", _after(2, true, tuning.well_under - 0.05) == 1 and run.answer.turned() == -1, "")
	_check("Not well: more where the Well closed", _after(3, false, 0.0) == 3 - tuning.closed_takes and run.answer.turned() == -1, "")
	_check("Not well: in free play fewer than the first time too, but only so far", _after(0, false, 0.0) == -1 and _after(-tuning.steps_least, false, 0.0) == -tuning.steps_least
			and run.answer.turned() == 0 and run.answer.crowd() < 0.8 and _after(-1, true, 1.0) == 0, "%.2f" % run.answer.crowd())


## What they say once that wave is on its way, with nothing else to say.
func _third_wave() -> void:
	await _seconds(run.story.tuning.begin_after + 9.0)
	run.wave = tuning.says_at_wave - 1
	run._next_wave = 0.0
	await _ticks(2)
	run._next_wave = 1.0e9
	swarm.clear_all()
	await _seconds(3.0)


func _check_station() -> void:
	meta.wipe()
	meta.goes_well = 2
	await _at(&"watch")
	_check("Station: there too", run.answer.steps == 2, "%d" % run.answer.steps)
	await _third_wave()
	_check("Station: and they talk about it", talks.has(KitTalk.GREW), str(talks))
	run._hurt_well(9999.0)
	await _seconds(4.0)
	var menu: KitMenu = run.get_node(^"KitMenu")
	_check("Station: fewer after a Well that closed, by both", meta.goes_well == 2 - tuning.closed_takes and meta.stations_closed.get(&"watch", 0) == 1 and _on(menu).contains(KitText.END_FEWER), _on(menu).left(300))
	run.answer.finish(false)
	_check("Station: never fewer than the first time by this, since the station sends fewer itself", meta.goes_well == 0 and run.story.eases(&"watch") < 1.0, str(meta.goes_well))
	meta.goes_well = -2
	await _at(&"watch")
	_check("Station: nor after free play where it went badly", run.answer.steps == 0 and is_equal_approx(run.answer.crowd(), 1.0), str(run.answer.steps))
	await _third_wave()
	_check("Station: nobody says so where as many come as ever", not talks.has(KitTalk.GREW), str(talks))
	meta.goes_well = 3
	await _at(&"quiet_field")
	_check("Station: less of it where more is soon too many", run.answer.crowd() > 1.05 and run.answer.crowd() < pow(tuning.grows, 2), "%.2f" % run.answer.crowd())


func _check_nowhere_else() -> void:
	var bad: Array[String] = []
	meta.wipe()
	meta.goes_well = 3
	await _at(&"shelf", true)
	_none("tries a station", bad)
	var story: KitStoryTuning = run.story.tuning
	await _at(story.past[0].id)
	_none("Roshar", bad)
	var way := KitMarch.State.new()
	await _at(story.stations[0].id, false, way)
	_none("the whole way", bad)
	meta.goes_on = true
	await _fresh(&"meteor", true)
	_none("a run that goes on", bad)
	meta.goes_on = false
	await _fresh(&"meteor", true)
	run.practice.begin(KitPractice.CROWD)
	await _ticks(4)
	_none("practice", bad)
	run.practice.stop()
	_check("Nowhere else: it has none of it and says nothing about him", bad.is_empty(), ", ".join(bad))


func _none(where: String, bad: Array[String]) -> void:
	var before: int = meta.goes_well
	var crowd: float = run.answer.crowd()
	run.well_health = run.tuning.well_health
	run.answer.finish(true)
	if not is_equal_approx(crowd, 1.0) or meta.goes_well != before or run.answer.turned() != 0:
		bad.append("%s (%.2f, %d to %d)" % [where, crowd, before, meta.goes_well])
	meta.goes_well = before


func _check_switch() -> void:
	meta.wipe()
	meta.goes_well = 3
	await _fresh(&"meteor", true)
	var page: SettingsMenu = run.pause_menu.settings
	_check("Settings: on where he has turned it on", PlaySettings.answers and run.answer.steps == 3 and page._value(&"answers")[0] == UiText.ANSWERS[1], str(page._value(&"answers")))
	page.change(&"answers", 1)
	await _fresh(&"meteor", true)
	var as_ever: float = run.answer.crowd()
	run.answer.finish(true)
	_check("Settings: turned off, as many come as ever", not PlaySettings.answers and is_equal_approx(as_ever, 1.0) and meta.goes_well == 3, "%.2f" % as_ever)
	PlaySettings.redirect("user://checks_settings_other.json")
	PlaySettings.redirect(SETTINGS)
	_check("Settings: it is kept", not PlaySettings.answers, "")
	run.pause_menu.settings.change(&"answers", 1)
	run.answer.finish(true)
	_check("Settings: on again in the middle of a run, it counts from the next one on", PlaySettings.answers and meta.goes_well == 3 and run.answer.turned() == 0, str(meta.goes_well))
