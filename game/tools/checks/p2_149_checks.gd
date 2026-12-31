extends "res://tools/checks/p2_41_base.gd"
## P2-149 (spec v2.63): what he has is safe. A file written beside the old one, the one before
## it that stays, a game that dies in the middle of writing, a file the disk has damaged, and
## what he is told then; his settings the same way; a save of another build, with numbers and
## names this one doesn't know: every screen, a station, a run in free play, practice.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_149_checks.gd

const FILE := "user://checks_save.json"

var menu: KitMenu


func _run() -> void:
	_clean()
	_check_writing()
	_check_damaged()
	_check_settings()
	await _check_told()
	await _check_strange()
	meta.redirect("user://checks_meta.json")
	_clean()
	print("\nMANUAL  A save of an older build in this one: that everything he has Held is there.")


func _clean() -> void:
	for ending: String in ["", SaveFile.NEW, SaveFile.BEFORE, SaveFile.BROKEN]:
		if FileAccess.file_exists(FILE + ending):
			DirAccess.remove_absolute(FILE + ending)


func _is_there(ending: String = "") -> bool:
	return FileAccess.file_exists(FILE + ending)


func _spoil(text: String) -> void:
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## His state as if the game had just been started.
func _again() -> void:
	meta.stations_held.assign([&"nothing"])
	meta.redirect(FILE)


func _check_writing() -> void:
	print("-- writing it")
	meta.redirect(FILE)
	_check("nobody has played here: nothing is wrong", meta.damaged == SaveFile.Was.FINE and meta.stations_held.is_empty(), str(meta.damaged))
	meta.stations_held.assign([&"shelf"])
	meta.save()
	_check("written, and nothing is left beside it", _is_there() and not _is_there(SaveFile.NEW), "")
	meta.stations_held.assign([&"shelf", &"watch"])
	meta.save()
	_again()
	_check("he has what he had", meta.stations_held == [&"shelf", &"watch"], str(meta.stations_held))
	_check("and the one before it stays", SaveFile.read(FILE + SaveFile.BEFORE, MetaState.SCHEMA_VERSION).get("stations_held", []).size() == 1, "")
	# It died while it was writing: half of the new one stands beside the old one.
	var half := FileAccess.open(FILE + SaveFile.NEW, FileAccess.WRITE)
	half.store_string("{\"schema_version\": 1, \"stations_he")
	half.close()
	_again()
	_check("the game died while it wrote: he has all of it", meta.stations_held.size() == 2 and meta.damaged == SaveFile.Was.FINE, str(meta.stations_held))
	meta.save()
	# It died with the old one put away and the new one not in its place yet.
	DirAccess.rename_absolute(FILE, FILE + SaveFile.NEW)
	_again()
	_check("or between the two steps", meta.stations_held.size() == 2 and meta.damaged == SaveFile.Was.FINE, str(meta.stations_held))
	meta.save()
	_check("and it goes on from there", _is_there() and not _is_there(SaveFile.NEW), "")
	DirAccess.remove_absolute(FILE)
	_again()
	_check("somebody took the file away on purpose: he begins anew", meta.stations_held.is_empty() and meta.damaged == SaveFile.Was.FINE, str(meta.stations_held))
	_clean()


func _check_damaged() -> void:
	print("-- a damaged one")
	meta.redirect(FILE)
	meta.stations_held.assign([&"shelf", &"watch", &"gates"])
	meta.save()
	meta.station_marks = 7
	meta.save()
	_spoil("{\"schema_version\": 1, \"stations_held\": [\"sh\u0001\u0002")
	_again()
	_check("he has what he had just before", meta.stations_held.size() == 3 and meta.damaged == SaveFile.Was.FROM_BEFORE, "%s, %d" % [meta.stations_held, meta.damaged])
	_check("the damaged one is put aside", FileAccess.get_file_as_string(FILE + SaveFile.BROKEN).begins_with("{\"schema"), "")
	_again()
	_check("once more before anything is written: still there", meta.stations_held.size() == 3 and meta.damaged == SaveFile.Was.FINE, "%s, %d" % [meta.stations_held, meta.damaged])
	meta.save()
	meta.save()
	_check("and two saves later the good one is before it, too", SaveFile.read(FILE + SaveFile.BEFORE, 1).get("stations_held", []).size() == 3, "")
	_spoil("")
	DirAccess.remove_absolute(FILE + SaveFile.BEFORE)
	_again()
	_check("with nothing before it he begins anew, and is told", meta.stations_held.is_empty() and meta.damaged == SaveFile.Was.BROKEN, str(meta.damaged))
	_clean()
	_spoil("{\"schema_version\": 99, \"stations_held\": [\"shelf\"]}")
	_again()
	_check("one of a later kind isn't thrown away", meta.damaged == SaveFile.Was.BROKEN and FileAccess.get_file_as_string(FILE + SaveFile.BROKEN).contains("99"), str(meta.damaged))
	_clean()


func _check_settings() -> void:
	print("-- his settings")
	PlaySettings.redirect(FILE)
	PlaySettings.sound = 3
	PlaySettings.save()
	PlaySettings.sound = 4
	PlaySettings.save()
	_spoil("{\"sound\": ")
	PlaySettings.redirect(FILE)
	_check("damaged: those from before it", PlaySettings.sound == 3, str(PlaySettings.sound))
	_clean()
	PadSettings.redirect(FILE)
	PadSettings.gyro_speed = PadSettings.GYRO_SPEEDS[0]
	PadSettings.save()
	PadSettings.save()
	_spoil("nothing")
	PadSettings.redirect(FILE)
	_check("the controller's too", is_equal_approx(PadSettings.gyro_speed, PadSettings.GYRO_SPEEDS[0]), str(PadSettings.gyro_speed))
	_clean()
	PlaySettings.redirect(SETTINGS)


## This map with its start screen up.
func _open(map: StringName) -> void:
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
	menu = run.get_node(^"KitMenu")
	for i in 10:
		await process_frame


func _line() -> String:
	var all: Array = menu.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text)
	return " | ".join(all.filter(func(one: String) -> bool: return one in KitText.DAMAGED.values() or one == KitText.START_LINE))


func _check_told() -> void:
	print("-- what he is told")
	meta.redirect(FILE)
	meta.stations_held.assign([&"shelf"])
	meta.save()
	meta.save()
	await _open(&"two")
	_check("nothing, where nothing is wrong", _line() == KitText.START_LINE, _line())
	_spoil("?")
	_again()
	await _open(&"two")
	_check("the start screen says it", _line() == KitText.DAMAGED[SaveFile.Was.FROM_BEFORE], _line())
	menu._shut()
	run.begin(&"meteor", true)
	_check("until he begins a run", meta.damaged == SaveFile.Was.FINE, str(meta.damaged))
	_clean()


## Everything in it is far more than there is here, and there are names nobody knows.
func _strange(from: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in from:
		var it: Variant = from[key]
		if key == "schema_version":
			out[key] = it
		elif it is float and key not in ["they_talk"]:
			out[key] = 9999.0
		elif it is Array:
			out[key] = (it as Array) + (["gone"] if it.is_empty() or it[0] is String else [])
		elif it is Dictionary and key in ["talk_told", "talk_rests", "stations_closed", "bet_next", "most_ever", "downed", "practice_best", "past_best", "usual", "light_news"]:
			var more: Dictionary = {"gone": 9999.0}
			for id: String in it:
				more[id] = 9999.0
			out[key] = more
		elif key == "talk_used":
			var all: Dictionary = {"gone": [0.0, 5000.0]}
			for id: StringName in KitTalkText.book():
				all[String(id)] = range(0, 400).map(func(i: int) -> float: return i)
			out[key] = all
		else:
			out[key] = it
	return out


func _check_strange() -> void:
	print("-- a save of another build")
	meta.redirect(FILE)
	meta.wipe()
	var tuning: KitStoryTuning = run.story.tuning
	meta.stations_held.assign(tuning.stations.slice(0, 5).map(func(one: KitStation) -> StringName: return one.id))
	for id: StringName in KitTalkText.memories():
		meta.talk_told[id] = 1
	meta.talk_topic = KitTalkText.memories()[0]
	meta.talk_line = 2
	meta.memories_given.assign([KitTalkText.memories()[0]])
	meta.knacks = {&"meteor": &"gone"}
	meta.lights_out = {&"two": 3, &"gone": 9}
	meta.left_there = {&"two": {}, &"gone": {}}
	meta.goes_on = true
	meta.save()
	var plain: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	SaveFile.write(FILE, _strange(plain))
	_again()
	_check("it is read, and what he has Held is there", meta.damaged == SaveFile.Was.FINE and meta.stations_held.size() == 5, str(meta.stations_held))
	_check("names nobody knows are gone", not &"gone" in meta.memories_given and meta.memories_given.size() == 1 and meta.knacks.is_empty() and not meta.talk_told.has(&"gone"),
			"%s %s" % [meta.memories_given, meta.knacks])
	await _open(&"two")
	for ask: Callable in [menu.ask_story, menu.ask_again, menu.ask_try, menu.ask_map, menu.ask_past, menu.ask_practice, menu.ask_march_try, menu.ask_over]:
		ask.call()
		await _ticks(2)
	menu.ask_moments(run.story.held_stations(), 900.0, menu.ask_story)
	await _ticks(2)
	_check("every screen comes up", menu.asks != &"", str(menu.asks))
	menu._shut()
	run.begin(&"meteor")
	run.take_kit(run.meteor())
	await _seconds(20.0)
	_check("a run in free play goes on for a while", not run.over and run.wave >= 1, "wave %d" % run.wave)
	run.practice.begin(&"kit_duelist")
	await _seconds(4.0)
	_check("and practice", run.practice.on and swarm.get_alive_count() > 0, str(swarm.get_alive_count()))
	var station: KitStation = tuning.stations[5]
	await _open(station.map)
	menu._shut()
	menu._begin_station(station)
	taln.health.set_invulnerable(&"check", true)
	await _seconds(45.0)
	_check("and the next station, with their talk", run.story.is_on() and not run.over and run.wave >= 2 and not run.story.talk.heard.is_empty(),
			"%s, wave %d, %d said" % [run.story.station.id if run.story.station else &"", run.wave, run.story.talk.heard.size()])
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	run.breaker.open_up()
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	await _seconds(8.0)
	_check("to its end screen", run.over and menu.asks == &"end", str(menu.asks))
