extends "res://tools/checks/p2_41_base.gd"
## P2-118 (spec v2.32): what they talk about after a run, if something in it was
## unlike his other runs. What counts for each of them, how far it has to stand
## out, where they never do, that it isn't the same twice, what a beaten best says
## on the end screen, and what is kept.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_118_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var tuning: KitNoticedTuning = load("res://data/tuning/kits/kit_noticed_tuning.tres")
var noticed: KitNoticed


func _run() -> void:
	tuning.on = true
	_check_words()
	await _check_who()
	await _check_each()
	await _check_other_runs()
	await _check_which()
	await _check_where()
	await _check_best()
	await _check_kept()
	tuning.on = false
	print("\nMANUAL  Whether what they say after a run fits what he remembers of it.")


func _at(id: StringName, held: Array[StringName] = [&"shelf"]) -> void:
	Meta.state().stations_held.assign(held)
	var station: KitStation = load(STATIONS % id)
	paused = false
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
	noticed = run.noticed
	Cycle.director().next_seed = 118
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station)
	await _ticks(4)
	for kit in run.kits:
		kit.owned = true
	_quiet(taln.home)
	noticed.begin()
	# An ordinary run: he took something, and the Well stands somewhere in the middle.
	noticed.took[&"none"] = tuning.unhurt * 3.0
	run.well_health = run.tuning.well_health * 0.6


## His others were like this.
func _others() -> void:
	Meta.state().usual_runs = tuning.runs_known
	Meta.state().usual.assign({KitNoticed.SECONDS: 300.0, KitNoticed.TOOK: tuning.unhurt * 3.0, KitNoticed.RAMS: 5.0, KitNoticed.UNDER: 6.0, KitNoticed.CROWD: 12.0, KitNoticed.ELITES: 2.0})
	Cycle.director().play_time = 300.0


## What stood out, the run over now.
func _over(held: bool = true) -> Array:
	noticed.finish(held)
	return noticed.stands_out.keys()


func _check_words() -> void:
	var bare: Array[StringName] = []
	var wrong: Array[String] = []
	var every: Array[StringName] = [KitNoticed.DOWN, KitNoticed.DUELIST, KitNoticed.BRUTE, KitNoticed.SLINGER, KitNoticed.THEY, KitNoticed.FORT,
			KitNoticed.CLEAN, KitNoticed.CLOSE, KitNoticed.WHOLE, KitNoticed.ONE_SIDE, KitNoticed.CROWD, KitNoticed.NEAR, KitNoticed.RAMS, KitNoticed.UNDER,
			KitNoticed.LONG, KitNoticed.QUICK, KitNoticed.TOTAL, KitNoticed.AGAIN, KitNoticed.ELITES, KitNoticed.BOTH, KitNoticed.ON_IT, &"meteor", &"plague", &"earth", &"summon"]
	for what in every:
		var pieces: Array = KitTalkText.pieces(KitNoticed.pool_of(what))
		if pieces.is_empty():
			bare.append(what)
		for piece: Array in pieces:
			for line: Array in piece:
				if (line[1] as String).contains("{n}") and not what in [KitNoticed.CROWD, KitNoticed.TOTAL]:
					wrong.append(line[1])
	_check("Words: for everything that can stand out", bare.is_empty(), "%s" % [bare])
	_check("Words: a number only where there is one", wrong.is_empty(), "%s" % [wrong])
	_check("Words: the big round numbers as he says them", tuning.totals.map(KitText.thousands) == ["one thousand", "two and half thousand", "five thousand", "ten thousand",
			"twenty thousand", "fifty thousand", "hundred thousand"], "%s" % [tuning.totals.map(KitText.thousands)])


## Each kind of them, by the picture that comes with its blow.
func _check_who() -> void:
	await _at(&"watch")
	_check("Who: an ordinary run, nothing stands out", _over().is_empty() and noticed.pool() == &"", "%s" % [_over()])
	taln.take_blow(3.0, taln.global_position + Vector3.RIGHT, Damage.Type.KINETIC, &"kit_duelist")
	_check("Who: a blow is counted under whose it was", is_equal_approx(noticed.took.get(&"kit_duelist", 0.0), 3.0), "%s" % noticed.took)
	await _seconds(1.0)
	taln.take_blow(9999.0, taln.global_position, Damage.Type.KINETIC, &"kit_duelist")
	await _ticks(2)
	_check("Who: and so is going down", noticed.downs_by.get(&"kit_duelist", 0) == 1, "%s" % noticed.downs_by)
	noticed.took[&"none"] = 10.0
	_check("Who: the most of all he took was the Duelist's", _over().has(KitNoticed.DUELIST), "%s" % [noticed.stands_out])
	# The small ones touch him, and so does a big one with fists.
	for type: SwarmType in [run.walker, run.brute]:
		await _at(&"watch")
		var by: Array[StringName] = []
		taln.struck.connect(func(_amount: float, _from: Vector3) -> void: by.append(taln.struck_by))
		_put(type, taln.global_position + Vector3(1.0, 0.0, 0.0), false)
		for i in 240:
			if not by.is_empty():
				break
			await _ticks(1)
		_check("Who: %s struck him, and it says so" % type.id, by.has(run.brute.id if type == run.brute else &"they"), "%s" % [by])
	await _at(&"watch")
	var threw: Array[StringName] = []
	taln.struck.connect(func(_amount: float, _from: Vector3) -> void: threw.append(taln.struck_by))
	run._on_enemy_threw(taln.global_position + Vector3(0.0, 0.0, -12.0), taln.global_position)
	await _seconds(3.0)
	_check("Who: a stone out of a sling is a slinger's", threw.has(run.slinger.id) and KitIcons.has(run.slinger.id) and KitIcons.has(run.brute.id), "%s" % [threw])


func _check_each() -> void:
	await _at(&"watch")
	run.got_in = 3
	taln.downs = tuning.downs
	_check("Each: down so often, and somebody got in", _over().has(KitNoticed.DOWN), "%s" % noticed.stands_out)
	run.got_in = 0
	_check("Each: nobody got in, and nobody says so", not _over().has(KitNoticed.DOWN), "")
	taln.downs = 0
	noticed.took.clear()
	_check("Each: never down and hardly a blow", _over().has(KitNoticed.CLEAN), "%s" % noticed.stands_out)
	noticed.took[&"they"] = tuning.unhurt * 3.0
	var goes: Array[Array] = [
		[KitNoticed.RAMS, func() -> void: noticed.rams = 12],
		[KitNoticed.UNDER, func() -> void: noticed.unders = 12],
		[KitNoticed.CROWD, func() -> void: run.landed_hard.emit(Vector3.ZERO, 30.0, 30)],
		[KitNoticed.NEAR, func() -> void: noticed.near = tuning.near * 0.5],
		[KitNoticed.ELITES, func() -> void: noticed.elites = 5],
		[KitNoticed.BOTH, func() -> void: noticed.both = true],
		[KitNoticed.ON_IT, func() -> void: noticed.rides = 7],
		[KitNoticed.CLOSE, func() -> void: run.well_health = run.tuning.well_health * tuning.close * 0.5],
		[KitNoticed.WHOLE, func() -> void: run.well_health = run.tuning.well_health],
		[KitNoticed.LONG, func() -> void: Cycle.director().play_time = 300.0 * tuning.longer + 5.0],
		[KitNoticed.QUICK, func() -> void: Cycle.director().play_time = 300.0 * tuning.shorter - 5.0],
		[&"plague", func() -> void: noticed.in_hand = {&"plague": 90.0, &"meteor": 10.0}],
	]
	var alone: Array[String] = []
	for one: Array in goes:
		noticed.begin()
		_others()
		noticed.took[&"none"] = tuning.unhurt * 3.0
		run.well_health = run.tuning.well_health * 0.6
		(one[1] as Callable).call()
		var out: Array = _over()
		out.erase(KitNoticed.ONE_SIDE)
		if out != [one[0]]:
			alone.append("%s: %s" % [one[0], out])
	_check("Each: what stood out is what they get to talk about, and nothing else", alone.is_empty(), "%s" % [alone])
	_check("Each: on one road they all came from one side", run.layout.roads.size() == 1 or not noticed.stands_out.has(KitNoticed.ONE_SIDE), "")
	noticed.near = 1.0
	run.well_health = 0.0
	_check("Each: with the Well dark nobody says it was close", not _over(false).has(KitNoticed.NEAR) and not noticed.stands_out.has(KitNoticed.CLOSE), "%s" % noticed.stands_out)
	var before: int = noticed.unders
	taln.went_under.emit()
	for fast: float in [1.0, -1.0]:
		for bounced: bool in [false, true]:
			for stone: Object in [run.outposts[0], null]:
				taln.met_stone.emit(tuning.ram_speed + fast, Vector3.RIGHT, stone, bounced)
	_check("Each: it counts by itself, stones only if he was fast and it wasn't on purpose", noticed.unders == before + 1 and noticed.rams == 1, "%d, %d" % [noticed.unders, noticed.rams])
	await _at(&"watch")
	await _seconds(1.0)
	_check("Each: and how long each kit is in his hand", noticed.in_hand.get(run.hand.id, 0.0) > 0.8, "%s" % noticed.in_hand)


func _check_other_runs() -> void:
	var state: Meta = Meta.state()
	state.wipe()
	await _at(&"watch")
	Cycle.director().play_time = 300.0
	noticed.unders = 40
	_over()
	_check("Others: the first runs only teach what they are like", state.usual_runs == 1 and state.usual[KitNoticed.SECONDS] == 300.0 and state.usual[KitNoticed.UNDER] == 40.0 and noticed.stands_out.is_empty(), "%s" % noticed.stands_out)
	for i in tuning.runs_known - 1:
		_over()
	_check("Others: what is usual for him isn't told", not _over().has(KitNoticed.UNDER), "%s" % noticed.stands_out)
	noticed.unders = 70
	_check("Others: more than that is", _over().has(KitNoticed.UNDER), "%s" % noticed.stands_out)
	_others()
	state.usual[KitNoticed.UNDER] = 1.0
	noticed.unders = tuning.more[KitNoticed.UNDER] - 1
	_check("Others: few stay few, however rare they are", not _over().has(KitNoticed.UNDER), "%s" % noticed.stands_out)
	_others()
	noticed.took.clear()
	noticed.took[&"they"] = tuning.unhurt * 3.0 * tuning.unhurt_share - 1.0
	_check("Others: he took a lot less than he does", _over().has(KitNoticed.CLEAN), "%s" % noticed.stands_out)
	_others()
	Cycle.director().play_time = 300.0 * tuning.shorter - 5.0
	_check("Others: quick, but the Well is dark: nobody calls that easy", not _over(false).has(KitNoticed.QUICK), "%s" % noticed.stands_out)
	_others()
	Cycle.director().play_time = 300.0
	state.stations_closed[&"watch"] = tuning.closed - 1
	_check("Others: closed there again, and there is another one to go to", run.story.open_stations().size() > 1 and _over(false).has(KitNoticed.AGAIN), "%s" % noticed.stands_out)
	state.broken_ever = tuning.totals[0] - 10
	run.kills = 20
	_check("Others: the thousandth", _over().has(KitNoticed.TOTAL) and state.broken_ever == tuning.totals[0] + 10, "%d" % state.broken_ever)
	_check("Others: and the number is in what they say", _said(KitNoticed.TOTAL).contains("ne thousand"), _said(KitNoticed.TOTAL))
	_check("Others: once", not _over().has(KitNoticed.TOTAL), "")


## One line of what they say about it, whichever piece comes.
func _said(what: StringName) -> String:
	noticed.stands_out = {what: 2.0}
	Meta.state().noticed_last = &""
	Meta.state().talk_used.erase(KitNoticed.pool_of(what))
	var words: Array = run.story.talk.last_words(true)
	return " / ".join(words.map(func(line: Array) -> String: return line[1]))


func _check_which() -> void:
	var state: Meta = Meta.state()
	state.wipe()
	await _at(&"watch", [&"shelf", &"watch"])
	noticed.most[KitNoticed.CROWD] = 31
	var words: String = _said(KitNoticed.CROWD)
	_check("Which: they say how many", words.contains("hirty-one"), words)
	noticed.stands_out = {KitNoticed.CROWD: 2.0}
	_check("Which: not the same after the next one", noticed.pool() == &"" and state.noticed_last == KitNoticed.CROWD, "")
	noticed.stands_out = {KitNoticed.RAMS: 1.0, KitNoticed.UNDER: 2.0}
	_check("Which: the one that stood out farther", noticed.pool() == KitNoticed.pool_of(KitNoticed.UNDER), "")
	state.noticed_last = &""
	state.talk_used.clear()
	noticed.stands_out = {KitNoticed.RAMS: 1.5}
	var pieces: int = KitTalkText.pieces(KitNoticed.pool_of(KitNoticed.RAMS)).size()
	for i in pieces:
		run.story.talk.last_words(true)
		state.noticed_last = &""
	_check("Which: all of it said, and they talk about the station again", noticed.pool() == &"" and KitTalkText.pieces(&"watch.held").has(run.story.talk.last_words(true)), "")
	await _at(&"watch")
	taln.downs = 0
	_others()
	noticed.unders = 10
	_over()
	_check("Which: Held for the first time, the station comes first", noticed.is_first and noticed.stands_out.has(KitNoticed.UNDER) and noticed.pool() == &"", "%s" % noticed.stands_out)
	_others()
	noticed.unders = 40
	_over()
	_check("Which: unless it stands out by far", noticed.pool() == KitNoticed.pool_of(KitNoticed.UNDER), "%s" % noticed.stands_out)


func _check_where() -> void:
	var spoke: Array[StringName] = []
	for one: StringName in [&"count", &"stair", &"shelf"]:
		Meta.state().wipe()
		await _at(one)
		_others()
		noticed.unders = 40
		noticed.in_hand = {&"plague": 90.0}
		_over()
		if not noticed.stands_out.is_empty():
			spoke.append(one)
		if one == &"stair":
			_check("Where: nothing about a kit where they have no names", not noticed.stands_out.has(&"plague"), "%s" % noticed.stands_out)
	_check("Where: not where nobody counts", spoke == ([&"stair", &"shelf"] as Array[StringName]), "%s" % [spoke])
	await _fresh()
	_others()
	run.noticed.unders = 40
	run.noticed.finish(true)
	_check("Where: not in free play, where they don't talk", run.noticed.stands_out.is_empty(), "")


func _check_best() -> void:
	var state: Meta = Meta.state()
	state.wipe()
	await _at(&"watch")
	var menu: KitMenu = run.get_node(^"KitMenu")
	var many: int = tuning.least[KitNoticed.CROWD]
	run.landed_hard.emit(Vector3.ZERO, 30.0, many - 1)
	_over()
	_check("Best: few are nothing to write down", state.most_ever.is_empty() and noticed.beaten.is_empty(), "%s" % state.most_ever)
	run.landed_hard.emit(Vector3.ZERO, 30.0, many + 4)
	run.landed_hard.emit(Vector3.ZERO, 30.0, many)
	_over()
	_check("Best: the first one has nothing to beat", state.most_ever.get(KitNoticed.CROWD, 0) == many + 4 and noticed.beaten.is_empty(), "%s" % state.most_ever)
	noticed.begin()
	run.landed_hard.emit(Vector3.ZERO, 30.0, many + 9)
	run.wall_crushed.emit(2)
	_over()
	_check("Best: more than ever, and the end screen says so", noticed.beaten == ({KitNoticed.CROWD: many + 9} as Dictionary[StringName, int])
			and menu.end_best().any(func(one: Array) -> bool: return one[1] == KitText.END_MOST[KitNoticed.CROWD] % (many + 9)), "%s" % noticed.beaten)
	_check("Best: each has its picture and its words", tuning.least.keys().all(func(what: StringName) -> bool: return KitIcons.has(KitMenu.BEST_ICONS[what]) and KitText.END_MOST.has(what)), "")
	run.story.is_trying = true
	noticed.begin()
	run.landed_hard.emit(Vector3.ZERO, 30.0, many + 40)
	var timed: int = state.usual_runs
	_over()
	_check("Best: nothing is kept where he only tries a station", state.most_ever[KitNoticed.CROWD] == many + 9 and state.usual_runs == timed, "%s" % state.most_ever)
	run.story.is_trying = false


func _check_kept() -> void:
	var state: Meta = Meta.state()
	state.wipe()
	state.most_ever[KitNoticed.CRUSH] = 14
	state.broken_ever = 1234
	state.noticed_last = KitNoticed.LONG
	state.learn_usual({KitNoticed.SECONDS: 200.0, KitNoticed.UNDER: 4.0})
	state.learn_usual({KitNoticed.SECONDS: 300.0, KitNoticed.UNDER: 8.0})
	state.load_state()
	_check("Kept: all of it, by the file", state.most_ever == ({KitNoticed.CRUSH: 14} as Dictionary[StringName, int]) and state.broken_ever == 1234 and state.noticed_last == KitNoticed.LONG
			and state.usual_runs == 2 and is_equal_approx(state.usual[KitNoticed.SECONDS], 250.0) and is_equal_approx(state.usual[KitNoticed.UNDER], 6.0), "%s, %d, %s" % [state.most_ever, state.broken_ever, state.usual])
	state.begin_story_again()
	_check("Kept: his story begun again knows none of it", state.most_ever.is_empty() and state.broken_ever == 0 and state.usual_runs == 0 and state.usual.is_empty() and state.noticed_last == &"", "")
