extends "res://tools/checks/p2_41_base.gd"
## Automated checks for what the telemetry writes down about a four-kit run
## (P2-45, spec v1.59): each run in a file of its own that says what he was
## given, when he used it first, whose hand it was in, the waves, the Well, the
## stones, how he went down and how it ended, and how long the frames took.
## Run it alone:
##   Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_45_checks.gd
## Exit code is the number of failed checks.

const LOGS := "user://checks_telemetry_kits"

var telemetry: Telemetry


func _run() -> void:
	telemetry = Telemetry.recorder()
	telemetry.directory = LOGS
	telemetry.enabled = true
	await _check_a_run()
	await _check_left()
	await _check_modes()
	telemetry.enabled = false
	telemetry.directory = Telemetry.DIR
	_clear()


func _clear() -> void:
	for file in DirAccess.get_files_at(LOGS):
		DirAccess.remove_absolute(LOGS.path_join(file))
	DirAccess.remove_absolute(LOGS)


func _lines(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if telemetry._file:
		telemetry._file.flush()
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		out.append(JSON.parse_string(line))
	return out


func _of(lines: Array[Dictionary], ev: String) -> Array[Dictionary]:
	return lines.filter(func(line: Dictionary) -> bool: return line.ev == ev)


func _check_a_run() -> void:
	print("--- a run, from its start to its end")
	await _fresh(&"meteor", false)
	var path: String = telemetry.path
	var meteor: Kit = run.kit(&"meteor")
	# As the start screen does, for the HUD's card.
	run.progress.took.emit(meteor)
	run.progress._give(meteor, &"cairn")
	await _ticks(4)
	meteor.used.emit(&"cairn", true)
	meteor.used.emit(&"cairn", false)
	meteor.used.emit(&"cairn", false)
	run.progress.pick_due.emit([run.kit(&"plague")] as Array[Kit])
	run.progress.take(run.kit(&"plague"))
	await _ticks(4)
	run.wave = 3
	run.wave_sent.emit(3)
	run._hurt_well(4.5)
	run.combo(&"bank", OPEN)
	run.combo(&"bank", OPEN, 0.0)
	camera.set_view(KitCamera.View.OVER)
	paused = true
	OS.delay_msec(1000)
	await _ticks(3)
	paused = false
	# The world is slow in this view: until a snapshot has been written.
	await _until_play(10.2)
	camera.set_view(KitCamera.View.BEHIND)
	taln.health.damage(9999.0, Damage.Type.KINETIC)
	await _seconds(6.0)
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	run.outposts[1].hurt(99999.0, run.outposts[1].global_position)
	await _ticks(4)
	run._end(Cycle.Outcome.HELD)
	await _ticks(4)
	var lines: Array[Dictionary] = _lines(path)
	var begin: Array[Dictionary] = _of(lines, "kit_begin")
	_check("It says once how the run began", begin.size() == 1 and begin[0].first == "meteor" and not begin[0].everything
			and begin[0].kits_most == 2.0 and begin[0].comes == 1.0 and begin[0].many == 2.0, str(begin))
	var came: Array = _of(lines, "came").map(func(one: Dictionary) -> String: return "%s.%s" % [one.kit, one.what])
	_check("It says what he was given, in order, the first kit too", came.slice(0, 3) == ["meteor.kit", "meteor.cairn", "plague.kit"], str(came))
	var first: Array[Dictionary] = _of(lines, "first_use")
	_check("What he used himself is told the first time, what a kit did by itself never",
			first.size() == 1 and first[0].what == "cairn", str(first))
	var hand: Array = _of(lines, "hand").map(func(one: Dictionary) -> String: return one.kit)
	_check("It says when another kit came into his hand", hand == ["meteor", "plague"], str(hand))
	_check("It says how long he looked at the pick", _of(lines, "pick").size() == 1, str(_of(lines, "pick")))
	_check("It says which wave came", _of(lines, "wave").size() == 1 and _of(lines, "wave")[0].wave == 3.0, str(_of(lines, "wave")))
	_check("A combo is told the first time", _of(lines, "combo").size() == 1, str(_of(lines, "combo")))
	_check("He went down and came back", _of(lines, "went_down").size() == 1 and _of(lines, "came_back").size() == 1,
			"%d, %d" % [_of(lines, "went_down").size(), _of(lines, "came_back").size()])
	_check("Both outposts fell, and the breaker opened", _of(lines, "outpost_fell").size() == 2
			and _of(lines, "breaker_opened").size() == 1, str(_of(lines, "outpost_fell")))
	var snaps: Array[Dictionary] = _of(lines, "snapshot")
	var one: Dictionary = snaps[0]
	_check("A snapshot has the wave, the kit in his hand, the view, the Well and the stones", one.wave == 3.0 and one.hand == "plague"
			and one.view == "over" and one.well == 95.5 and one.well_lost == 4.5 and one.stones.size() == 3, str(one))
	_check("And what was used since the last one, by him and by itself", one.uses.get("meteor.cairn", 0.0) == 2.0
			and one.uses.get("meteor.cairn*", 0.0) == 1.0 and snaps[-1].uses.get("meteor.cairn", 0.0) == 0.0, str(one.uses))
	_check("And how long its frames took, without the pause", one.frames.n > 100.0 and one.frames.worst < 900.0
			and one.frames.mean <= one.frames.p99 and one.frames.p99 <= one.frames.worst, str(one.frames))
	var sums: Array[Dictionary] = _of(lines, "summary")
	_check("The summary has the whole book, the downs, the combos and the frames", sums.size() == 1 and sums[0].outcome == "HELD"
			and sums[0].came.size() >= 3 and sums[0].came[1].used >= 0.0 and sums[0].downs == 1.0 and sums[0].combos.bank == 2.0
			and sums[0].frames.n >= one.frames.n and sums[0].view_seconds.over > 9.0 and sums[0].hand_seconds.plague > 9.0, str(sums))


## Until the run has been played this long (s).
func _until_play(seconds: float) -> void:
	var ticks: int = 0
	while Cycle.director().play_time < seconds and ticks < 60 * 60:
		await physics_frame
		ticks += 1


func _check_left() -> void:
	print("--- a run he leaves")
	await _fresh(&"earth", true)
	var path: String = telemetry.path
	await _ticks(10)
	run.queue_free()
	await process_frame
	await process_frame
	var lines: Array[Dictionary] = _lines(path)
	_check("A run he leaves keeps what it had, and says he left", _of(lines, "kit_begin").size() == 1
			and _of(lines, "came").size() == 4 and lines[-1].ev == "abandoned", str(lines[-1]))


## A log says which mode it is from, and where the picture stood still (P2-185).
func _check_modes() -> void:
	print("--- which mode it was, and a picture that stood still")
	await _fresh(&"meteor", true)
	var free: String = telemetry.path
	await _ticks(10)
	OS.delay_msec(200)
	await _ticks(6)
	var lines: Array[Dictionary] = _lines(free)
	_check("A run in free play says so", _of(lines, "kit_begin")[0].get("mode", "") == "free", str(_of(lines, "kit_begin")))
	var froze: Array[Dictionary] = _of(lines, "froze").filter(func(one: Dictionary) -> bool: return one.ms >= 200.0 and one.t > 0.1)
	_check("It says when a picture took so long that he saw it, and what was on", froze.size() == 1 and froze[0].hand == "meteor" and froze[0].has("compiled") and froze[0].has("alive"), str(_of(lines, "froze")))
	KitTree.tuning.on = true
	KitRogue.on = true
	var of := KitCycle.State.new()
	KitRogue.begin(of)
	KitRogue.take_first(of, &"plague")
	KitRogue.go_to(of, &"ferry.usual")
	of.part = KitCycle.Part.FIGHT
	of.gains.append(&"plague.burst")
	await _in(KitCycle.map_of(of), func(menu: KitMenu) -> void: menu.cycle.begin(of))
	var begin: Dictionary = _of(_lines(telemetry.path), "kit_begin")[0]
	_check("One of a Desolation run says how far he is and what he has", begin.get("mode", "") == "desolation" and begin.at == 1.0 and begin.has_kits == "plague" and "plague.burst" in begin.has, str(begin))
	for one in KitTree.stations().stations:
		meta.stations_held.append(one.id)
	meta.tree = {&"meteor.cairn": 1, &"earth.push": 1} as Dictionary[StringName, int]
	var last: KitFinal.State = KitFinal.fresh()
	await _in(KitFinal.place(last).map, func(_menu: KitMenu) -> void: run.story.begin_final(last))
	begin = _of(_lines(telemetry.path), "kit_begin")[0]
	_check("One of the Final Desolation too, with his trees", begin.get("mode", "") == "final" and begin.at == 1.0 and begin.tree.get("earth.push", 0.0) == 1.0, str(begin))
	run._hurt_well(9999.0)
	var asked: Array[Dictionary] = _of(_lines(telemetry.path), "asked")
	paused = false
	_check("And when he was asked", asked.size() == 1 and asked[0].get("for", "") != "", str(asked))
	var gives: StringName = last.asking[0]
	run.story.final.go_on_without(gives)
	_check("And what he gave up", _of(_lines(telemetry.path), "gave_up").map(func(one: Dictionary) -> String: return one.what) == [String(gives)], str(_of(_lines(telemetry.path), "gave_up")))
	meta.wipe()
	await _in(&"stones", func(_menu: KitMenu) -> void: run.story.begin(KitTree.stations().stations[0]))
	begin = _of(_lines(telemetry.path), "kit_begin")[0]
	_check("One of the campaign as well", begin.get("mode", "") == "campaign" and begin.points == 0.0 and not begin.twice, str(begin))
	run.story.chapter.earned.emit(KitTree.Point.HELD)
	_check("With each point as he earns it", _of(_lines(telemetry.path), "point").size() == 1, str(_of(_lines(telemetry.path), "point")))
	KitTree.tuning.on = false
	KitRogue.on = false


## A run on that map, begun like that.
func _in(map: StringName, begins: Callable) -> void:
	paused = false
	Engine.time_scale = 1.0
	run.queue_free()
	await process_frame
	run = (load(KitMapLayout.scene_of(map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	var menu: KitMenu = run.get_node(^"KitMenu")
	await process_frame
	menu._shut()
	begins.call(menu)
	menu._shut()
	await _ticks(6)
