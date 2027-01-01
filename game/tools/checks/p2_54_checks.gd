extends "res://tools/checks/p2_41_base.gd"
## P2-54 (spec v1.69): what Taln and Toa'uma say on his stations. The book and
## its rules, a talk told in pieces while it is quiet, cut short and gone on
## with, also in the next run, calls, the player's say in it, a piece between
## runs, and the memories he gives up.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_54_checks.gd

## Nobody says he wins or loses. Things get lost all the time.
const BANNED: Array[String] = ["win", "won", "lose", "defeat", "defeated", "victory", "game over", "died", "death", "fail", "failed", "player", "level"]
const MOMENTS: Array[String] = ["begin", "fortress", "held", "closed"]

var story_tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var tuning: KitTalkTuning = load("res://data/tuning/kits/kit_talk_tuning.tres")
var said: Array[String] = []
var talks: Array[String] = []


func _run() -> void:
	# How he is by now comes in between (P2-133); it has its own check at the end.
	var part_first: int = tuning.part_first
	tuning.part_first = 1000
	# Which talk is next is looked at without the whole one of each run (_check_runs).
	tuning.wholes = 0
	# Nor do they begin sooner than after any other piece.
	var after_begin: float = tuning.gap_after_begin
	tuning.gap_after_begin = tuning.gap
	_check_book()
	_check_voices()
	_check_kept()
	await _check_talk()
	await _check_next_run()
	await _check_calls()
	await _check_remarks()
	await _check_asides()
	await _check_much()
	await _check_menu()
	await _check_cut()
	await _check_runs(after_begin)
	await _check_more()
	await _check_memories()
	tuning.part_first = part_first
	await _check_parts()
	print("")
	print("MANUAL  Whether the lines can be read in a fight, and whether it is too much or too little.")


func _at(id: StringName, station: KitStation = story_tuning.station(id)) -> void:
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
	Cycle.director().next_seed = 54
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	said.clear()
	talks.clear()
	run.story.spoke.connect(func(who: StringName, text: String) -> void: said.append("%s: %s" % [who, text]))
	run.story.talk.began.connect(func(what: StringName, index: int) -> void: talks.append("%s %d" % [what, index]))
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)


func _line(pool: StringName, piece: int, line: int) -> String:
	return "%s: %s" % KitTalkText.pieces(pool)[piece][line]


## Until it says something begins, or so many seconds.
func _until(what: Callable, most: float) -> bool:
	for i in roundi(most * 60.0):
		if what.call():
			return true
		await physics_frame
	return what.call()


# --- the words -------------------------------------------------------------------

## The four movements of the Narrative Bible, by how many stations he has Held.
func _check_parts() -> void:
	meta.wipe()
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	var got: Array[StringName] = []
	for held in story_tuning.stations.size() + 1:
		meta.stations_held.assign(story_tuning.stations.slice(0, held).map(func(one: KitStation) -> StringName: return one.id))
		if not got.has(talk.part()):
			got.append(talk.part())
	_check("How he is: one after the other, as he Holds more of them", got == KitTalk.PARTS, str(got))
	_check("How he is: each has enough for its runs", KitTalk.PARTS.all(func(pool: StringName) -> bool: return KitTalkText.pieces(pool).size() >= 5), "")
	meta.stations_held.clear()
	var at: Array[int] = _parts_of(talk)
	_check("How he is: not the first thing in a run, then every so often", at == [tuning.part_first, tuning.part_first + tuning.part_every, tuning.part_first + 2 * tuning.part_every], str(at))
	_check("How he is: in the order they are written, on from there in the next run", (meta.talk_used[&"part.duty"] as Array).map(func(i: Variant) -> int: return int(i)) == [0, 1, 2], str(meta.talk_used))
	talk.reset()
	talk._turn = 0
	at = _parts_of(talk)
	_check("How he is: all said, there is none until he is another", at.size() == KitTalkText.pieces(&"part.duty").size() - 3 and talk.part() == &"", str(at))
	meta.stations_held.assign(story_tuning.stations.map(func(one: KitStation) -> StringName: return one.id))
	meta.talk_used[&"part.over"] = range(KitTalkText.pieces(&"part.over").size())
	talk.reset()
	talk._turn = 0
	at = _parts_of(talk)
	_check("How he is: what he says over begins again", at.size() == 3 and (meta.talk_used[&"part.over"] as Array).slice(-3).map(func(i: Variant) -> int: return int(i)) == [0, 1, 2], "%s, %s" % [at, meta.talk_used[&"part.over"]])
	var way := KitMarch.new(run.story, KitMarch.fresh(story_tuning, 0))
	run.story.march = way
	_check("How he is: on the whole way it is that one's to say", talk.part() == &"", "")
	run.story.march = null
	way.free()
	await _at(story_tuning.past[0].id, story_tuning.past[0])
	_check("How he is: nothing of it on Roshar, where it was before all this", run.story.talk.part() == &"" and run.story.talk._aside() == &"", "")


## The pieces of a run, by their number, that were about how he is.
func _parts_of(talk: KitTalk) -> Array[int]:
	var out: Array[int] = []
	for i in 12:
		meta.talk_line = 0
		talk._say_next()
		if talk._name in KitTalk.PARTS:
			out.append(talk._turn)
		talk._name = &""
		talk._lines.clear()
	return out


func _check_book() -> void:
	var book: Dictionary[StringName, Array] = KitTalkText.book()
	var faults: Array[String] = []
	for id: StringName in KitTalkText.TOPICS:
		var about: Dictionary = KitTalkText.TOPICS[id]
		if about.get("runs", false):
			if KitTalkText.pieces(id).size() != 1 or KitTalkText.pieces(id)[0].size() < 10:
				faults.append("%s isn't one whole conversation" % id)
		elif KitTalkText.pieces(id).size() < 2:
			faults.append("%s has nothing to tell" % id)
		if about.has("memory") and KitTalkText.pieces(StringName("after." + id)).is_empty():
			faults.append("nobody tells him about %s afterwards" % id)
		if about.has("memory") and not (about.kit == &"all" or KitText.NAMES.has(about.kit)):
			faults.append("%s goes to no kit" % id)
		if about.has("at") and story_tuning.station(about.at) == null:
			faults.append("%s is told nowhere" % id)
	for station in story_tuning.stations:
		for moment in MOMENTS:
			if KitTalkText.pieces(StringName("%s.%s" % [station.id, moment])).is_empty():
				faults.append("%s.%s is empty" % [station.id, moment])
	for call: StringName in [&"bark.opens", &"bark.rises", KitTalk.DOWN, KitTalk.WELL_LOW, KitTalk.SMALL, &"other", &"after.far"]:
		if KitTalkText.pieces(call).is_empty():
			faults.append("%s is empty" % call)
	for remark: StringName in KitTalk.REMARKS:
		if KitTalkText.pieces(remark).size() < 3:
			faults.append("%s has too few" % remark)
	for kind: StringName in KitText.FOES:
		if KitTalkText.pieces(StringName("bark." + kind)).is_empty():
			faults.append("nobody calls %s" % kind)
	for memory in KitTalkText.memories():
		if KitTalkText.pieces(StringName("back." + memory)).is_empty():
			faults.append("%s comes back without a word" % memory)
	var noticed: Array[StringName] = KitNoticed.ALL.duplicate()
	noticed.append_array(KitText.NAMES.keys())
	for what in noticed:
		if KitTalkText.pieces(KitNoticed.pool_of(what)).is_empty():
			faults.append("nobody has a word about %s" % what)
	_check("Book: every talk, station, call and memory has its words", faults.is_empty(), ", ".join(faults))
	var known: Array[StringName] = [KitBets.FIRST, KitBets.DONE, KitBets.SHOUT, KitBets.NOT, KitBets.POT]
	for bet in KitBets.tuning.bets:
		known.append(StringName("bet." + bet.id))
	for what in noticed:
		known.append(KitNoticed.pool_of(what))
	known.append_array(KitTalkText.TOPICS.keys())
	var strays: Array = book.keys().filter(func(name: StringName) -> bool:
		var parts: PackedStringArray = String(name).split(".")
		return not (known.has(name) or name == &"other" or parts[0] in ["bark", "after", "back", "past", "way", "left", "knack", "land", "light", "roots", "stone", "wear", "short"] or name in [KitTalk.THIEF_TOOK, KitTalk.THIEF_BACK, KitTalk.THIEF_DOWN, KitTalk.THIEF_AWAY] or KitTalk.REMARKS.has(name) or KitTalk.PARTS.has(name) or MOMENTS.has(parts[-1])))
	var pieces: int = 0
	for name in book:
		pieces += book[name].size()
	_check("Book: nothing in it is never said", strays.is_empty() and pieces > 200, "%d pieces; %s" % [pieces, strays])


func _check_voices() -> void:
	var article := RegEx.create_from_string("(?i)(?<!')\\b(the|a|an)\\b(?!')")
	var framing: Array[String] = []
	var articles: Array[String] = []
	var marks: Array[String] = []
	var long: Array[String] = []
	for name in KitTalkText.book():
		for piece: Array in KitTalkText.pieces(name):
			for line: Array in piece:
				for word in BANNED:
					if RegEx.create_from_string("(?i)\\b%s\\b(?!')" % word).search(line[1]):
						framing.append(line[1])
				if line[0] == KitTalkText.TOAUMA and article.search(line[1]):
					articles.append(line[1])
				if (line[1] as String).contains("—") or (line[1] as String).contains(";") or (line[1] as String).contains("Uma") and name != &"way.deep":
					marks.append(line[1])
				if (line[1] as String).length() > 180:
					long.append(line[1])
	_check("Voices: nobody wins or loses", framing.is_empty(), " / ".join(framing))
	var strangers: Array = KitTalkText.book().keys().filter(func(name: StringName) -> bool:
		return KitTalkText.pieces(name).any(func(piece: Array) -> bool: return piece.any(func(line: Array) -> bool: return line[0] == KitTalkText.OTHER)))
	_check("Voices: somebody else has his voice only where that is what it is about", strangers == [&"other"], str(strangers))
	_check("Voices: Toa'uma leaves out his articles", articles.is_empty(), " / ".join(articles))
	_check("Voices: no dashes, and nobody calls him Uma but Taln, far down", marks.is_empty(), " / ".join(marks))
	_check("Voices: no line too long for the screen", long.is_empty(), " / ".join(long))


func _check_kept() -> void:
	meta.wipe()
	meta.mark_station(&"shelf", true)
	meta.tell(&"horse", 3)
	meta.talk_topic = &"horse"
	meta.stop_telling(2)
	KitTalk.pick(&"shelf.held")
	meta.set_talk_much(1)
	meta.give_memory(&"roof")
	meta.redirect(meta.path)
	_check("Kept: what was told, where they stopped, what he gave up, in the file", meta.talk_told == {&"horse": 3} and meta.talk_topic == &"horse"
			and meta.talk_line == 2 and meta.talk_used.get(&"shelf.held") == [0] and meta.talk_much == 1 and meta.memories_given == [&"roof"]
			and meta.memories_due == 0, "%s %s" % [meta.talk_told, meta.talk_used])
	meta.begin_story_again()
	_check("Kept: begun again, nothing was told, and the player's choice stays", meta.talk_told.is_empty() and meta.memories_given.is_empty() and meta.talk_much == 1, "")
	var seen: Array[int] = []
	var most: int = KitTalkText.pieces(KitTalk.SMALL).size()
	for i in most * 2:
		seen.append(KitTalk.pick(KitTalk.SMALL))
	var twice: bool = false
	for i in range(1, seen.size()):
		twice = twice or seen[i] == seen[i - 1]
	_check("Kept: no piece twice before all were said, and never twice in a row", seen.slice(0, most).all(func(i: int) -> bool: return seen.slice(0, most).count(i) == 1) and not twice, str(seen))
	meta.wipe()


# --- telling ---------------------------------------------------------------------

func _check_talk() -> void:
	meta.wipe()
	await _at(&"shelf")
	await _until(func() -> bool: return not talks.is_empty(), story_tuning.begin_after + 1.0)
	_check("Talk: first what they say about the place", talks == ["shelf.begin 0"] and said == [_line(&"shelf.begin", 0, 0)], str(said))
	await _until(func() -> bool: return talks.size() > 1, 30.0)
	_check("Talk: then, in a quiet moment, the horse", talks[-1] == "horse 0" and said[-1] == _line(&"horse", 0, 0), str(talks))
	var talk: KitTalk = run.story.talk
	var stays: float = talk._left
	_check("Talk: a line stays as long as it takes to read", absf(stays - tuning.seconds(KitTalkText.pieces(&"horse")[0][0][1])) < 0.1, "%.1f s" % stays)
	await _until(func() -> bool: return said[-1] == _line(&"horse", 0, 2), 20.0)
	# They come.
	for i in tuning.stops_at + 2:
		_put(run.walker, taln.global_position + Vector3(cos(i) * 9.0, 0, sin(i) * 9.0), false)
	await _ticks(3)
	_check("Talk: at the last line they have told it, whoever comes", not talk.is_talking() and meta.talk_told.get(&"horse") == 1 and meta.talk_line == 0, str(meta.talk_told))
	var after: StringName = talk.topic()
	meta.talk_topic = after
	_check("Talk: the next piece is out of another one, and the one after that about the horse again", after == &"shout" and talk.topic() == &"horse", "%s, %s" % [after, talk.topic()])
	meta.talk_told = {&"horse": 2, &"shout": 1}
	meta.talk_topic = &"horse"
	_check("Talk: two at once and no more", talk.topic() == &"shout" and talk.open_talks() == ([&"horse", &"shout"] as Array[StringName]), "%s of %s" % [talk.topic(), talk.open_talks()])
	talk.tuning.at_once = 3
	_check("Talk: with three, of the others it is the one they told least of", talk.topic() == &"roof" and talk.open_talks() == ([&"horse", &"shout", &"roof"] as Array[StringName]), "%s of %s" % [talk.topic(), talk.open_talks()])
	talk.tuning.at_once = 2
	meta.talk_told = {&"horse": 1}
	meta.talk_topic = after
	var lines: int = said.size()
	taln.since_hurt = 99.0
	taln.process_mode = Node.PROCESS_MODE_DISABLED
	taln.global_position += Vector3.UP * 0.01
	await _seconds(1.0)
	_check("Talk: nobody says anything with them on him", said.size() == lines, str(said.slice(lines)))
	taln.process_mode = Node.PROCESS_MODE_INHERIT
	_quiet(taln.home)
	await _until(func() -> bool: return talks[-1] == "horse 1", 30.0)
	await _ticks(2)
	for i in tuning.stops_at + 2:
		_put(run.walker, taln.global_position + Vector3(cos(i) * 9.0, 0, sin(i) * 9.0), false)
	await _ticks(3)
	_check("Talk: cut short, they know where they were", not talk.is_talking() and meta.talk_line == 1 and meta.talk_told.get(&"horse") == 1, "line %d" % meta.talk_line)
	_quiet(taln.home)
	lines = said.size()
	await _until(func() -> bool: return said.size() > lines, 30.0)
	_check("Talk: soon after they go on at the next line, also where there was no time to read the last", said.slice(lines) == [_line(&"horse", 1, 1)] and talk._lines.size() == 1, str(said.slice(lines)))
	await _seconds(talk._left - 0.2)
	talk.stop()
	var hud: KitHud = run.get_node(^"KitHud")
	hud._spoken_left = -99.0
	lines = said.size()
	await _until(func() -> bool: return said.size() > lines, 30.0)
	_check("Talk: with the one before over it", said.slice(lines) == [_line(&"horse", 1, 2)]
			and hud._before.visible and hud._before.text.contains(KitTalkText.pieces(&"horse")[1][1][1]), "%s, %s" % [said.slice(lines), hud._before.text])
	meta.talk_line = 1
	meta.talk_told[&"horse"] = 1
	meta.talk_topic = &"horse"
	talk._name = &""
	talk._lines.clear()
	talk._gap = 0.0
	talk._stopped_at = -INF
	talk._cuts = 1
	lines = said.size()
	await _until(func() -> bool: return said.size() >= lines + 3, 30.0)
	_check("Talk: and later they ask where they were", said.slice(lines) == ["taln: " + KitTalkText.WHERE_WAS_I, "toauma: Horse.", _line(&"horse", 1, 0)], str(said.slice(lines)))


func _check_next_run() -> void:
	# He leaves with the piece half told.
	await _until(func() -> bool: return said[-1] == _line(&"horse", 1, 1), 20.0)
	run.story.talk.stop()
	var line: int = meta.talk_line
	await _at(&"shelf")
	await _until(func() -> bool: return said.has("taln: " + KitTalkText.WHERE_WAS_I), 40.0)
	await _until(func() -> bool: return said.has(_line(&"horse", 1, 2)), 20.0)
	_check("Next run: they go on where he left", line == 2 and talks.has("horse 1") and said.has(_line(&"horse", 1, 2)) and not said.has(_line(&"horse", 0, 0)), str(said))
	_check("Next run: another line about the place", talks[0] == "shelf.begin 1", str(talks))
	# A station has a talk of its own.
	for i in 9:
		meta.tell(&"horse", KitTalkText.pieces(&"horse").size())
	meta.stations_held.assign([&"shelf"])
	await _at(&"watch")
	_check("Next run: at the Long Watch they talk about going up", run.story.talk.open_talks().has(&"day"), str(run.story.talk.open_talks()))
	for id: StringName in KitTalkText.TOPICS:
		meta.tell(id, KitTalkText.pieces(id).size())
	_check("Next run: with everything told there is no talk", run.story.talk.topic() == &"", "")


func _check_calls() -> void:
	meta.wipe()
	await _at(&"shelf")
	await _until(func() -> bool: return talks.size() > 1, 30.0)
	run.breaker_opened.emit()
	await _seconds(tuning.call_after + 0.2)
	_check("Calls: what happens cuts in on a talk", talks[-1] == "bark.opens 0" and meta.talk_line >= 1, str(talks))
	run.foes.met.emit(&"kit_duelist")
	await _seconds(tuning.call_after + 2.0)
	_check("Calls: not one on top of the other", not talks.has("bark.kit_duelist 0"), str(talks))
	await _seconds(tuning.call_gap)
	run.foes.met.emit(&"kit_duelist")
	await _seconds(tuning.call_after + 0.2)
	_check("Calls: later there is another", talks[-1] == "bark.kit_duelist 0", str(talks))
	meta.talk_used[&"bark.kit_duelist"] = range(KitTalkText.pieces(&"bark.kit_duelist").size())
	run.story.talk._last_call.clear()
	run.story.talk._since_call = INF
	_check("Calls: what to do about a Duelist he is told each way once", not run.story.talk.call_out(&"bark.kit_duelist"), "")
	# The Student: not when it comes, only once it knows the kit in his hand.
	var before: int = talks.size()
	run.story.talk._since_call = 99.0
	run.foes.met.emit(&"kit_student")
	run.foes.shut.emit(&"summon" if run.hand.id != &"summon" else &"earth")
	await _seconds(tuning.call_after + 0.5)
	var silent: bool = talks.size() == before
	run.foes.shut.emit(run.hand.id)
	await _until(func() -> bool: return talks[-1].begins_with("bark.kit_student"), 8.0)
	_check("Calls: about the Student once it has learned what is in his hand", silent and talks[-1].begins_with("bark.kit_student"), str(talks.slice(before)))
	await _seconds(tuning.call_gap)
	run.story.talk.stop()
	run.story.talk._since_call = INF
	run.well_health = run.tuning.well_health * (tuning.well_low - 0.02)
	await _seconds(tuning.call_after + 0.2)
	var low: int = talks.count("bark.well_low 0")
	run.story.talk._since_call = INF
	run.story.talk._last_call.clear()
	await _seconds(3.0)
	_check("Calls: the Well is low, once a run", low == 1 and talks.count("bark.well_low 1") == 0, str(talks))


## What happens to him: now and then a word about it, and never over what he needs to hear.
func _check_remarks() -> void:
	meta.wipe()
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	await _until(func() -> bool: return talks.size() > 0 and not talk.is_talking(), 30.0)
	var wait: float = tuning.call_after + 0.3
	run.pillars.settled.emit(tuning.pillar_least - 1)
	run.crushed.emit(tuning.nine_least - 1)
	run.landed_hard.emit(Vector3.ZERO, 20.0, tuning.crowd_least - 1)
	await _seconds(wait)
	var few: int = talks.filter(func(one: String) -> bool: return one.begins_with("bark.")).size()
	var told: Array[String] = []
	for one: Callable in [func() -> void: run.pillars.settled.emit(tuning.pillar_least),
			func() -> void: run.crushed.emit(tuning.nine_least),
			func() -> void: run.landed_hard.emit(Vector3.ZERO, 20.0, tuning.crowd_least),
			func() -> void: run.summon().bound.emit(),
			func() -> void:
				taln.health.current = taln.health.tuning.max_health * tuning.hurt_low * 0.9
				taln.health.damaged.emit(1.0, Damage.Type.KINETIC)]:
		talk.stop()
		talk._since_remark = INF
		one.call()
		await _seconds(wait)
		told.append(talks[-1].get_slice(" ", 0))
	_check("Remarks: a pillar, one of the nine, a crowd, a giant, badly hurt: each has its own, and small things none",
			few == 0 and told == ["bark.pillar", "bark.nine", "bark.crowd", "bark.giant", "bark.hurt"], "%d, %s" % [few, told])
	talk.stop()
	run.pillars.settled.emit(20)
	await _seconds(wait)
	var soon: int = talks.filter(func(one: String) -> bool: return one.begins_with("bark.pillar")).size() - 1
	talk._since_remark = INF
	talk._since_call = 0.0
	run.pillars.settled.emit(20)
	await _seconds(wait)
	var after_a_call: int = talks.filter(func(one: String) -> bool: return one.begins_with("bark.pillar")).size()
	for i in 6:
		talk.stop()
		talk._since_remark = INF
		talk._since_call = INF
		run.pillars.settled.emit(20)
		await _seconds(wait)
	var pillars: Array = talks.filter(func(one: String) -> bool: return one.begins_with("bark.pillar"))
	_check("Remarks: not one after the other, not on top of a call, and only so many about the same thing in a run", soon == 0 and after_a_call == 1
			and pillars.size() == tuning.remarks_most and pillars[0] != pillars[1], "%d, %d, %s" % [soon, after_a_call, pillars])
	talk.stop()
	talk._since_remark = INF
	talk._since_call = INF
	run.crushed.emit(9)
	await _seconds(wait)
	run.breaker_opened.emit()
	await _seconds(wait)
	_check("Remarks: a call he needs cuts one short", talks[-2].begins_with("bark.nine") and talks[-1].begins_with("bark.opens"), str(talks.slice(-3)))
	# From under the map onto a stone, with some of them near.
	var stone: KitStone = run.get_node(^"Map").get_children().filter(func(one: KitStone) -> bool: return one.radius > 0.0 and one.height > KitRun.HIGH)[0]
	var foot: Vector3 = stone.global_position
	for i in tuning.perch_least + 2:
		swarm.spawn(run.walker, foot + Vector3(cos(i * 1.0) * 6.0, 0.0, sin(i * 1.0) * 6.0), 1.0, 1.0)
	taln.reset_body(foot + Vector3(0.0, 0.0, stone.radius + 1.5))
	await _ticks(3)
	taln.go_under()
	await _ticks(30)
	taln.global_position = Vector3(foot.x, 0.0, foot.z)
	talk.stop()
	talk._due.clear()
	talk._since_remark = INF
	talk._since_call = INF
	var up: bool = taln.rise()
	await _seconds(wait)
	_check("Remarks: up on a stone with them below", up and talks[-1].begins_with("bark.perch"), str(talks.slice(-3)))
	# All of them said, they keep quiet about it for some runs (P2-107).
	meta.talk_used[KitTalk.GIANT] = range(KitTalkText.pieces(KitTalk.GIANT).size())
	var again: Array[bool] = []
	for i in tuning.remarks_rest + 1:
		for turn in 2:
			talk._due.clear()
			talk._since_remark = INF
			talk._since_call = INF
			again.append(talk.remark(KitTalk.GIANT, true))
		talk._quiet_about.clear()
	_check("Remarks: one that is used up isn't said word for word again before so many runs", again.find(true) == tuning.remarks_rest * 2 and again.count(true) >= 1, str(again))
	run.story.talk.reset()


func _check_asides() -> void:
	meta.wipe()
	for id: StringName in [&"shelf", &"watch", &"gates", &"quiet_field"]:
		meta.mark_station(id, true)
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	var early: Array[StringName] = _asides(talk)
	meta.give_memory(&"horse")
	var one: Array[StringName] = _asides(talk)
	for id: StringName in [&"roof", &"bread", &"sword", &"nale", &"rain"]:
		meta.give_memory(id)
	var far: Array[StringName] = _asides(talk)
	_check("Asides: first only small things", early == [KitTalk.SMALL], str(early))
	meta.talk_used.clear()
	talk._turn = 1
	_check("Asides: and before anything else in his very next run", talk._aside() == &"after.rain", talk._aside())
	_check("Asides: with a memory given up Toa'uma tells him about it", one.has(&"after.horse") and not one.has(&"other"), str(one))
	_check("Asides: with more of them gone, somebody else speaks too, and he loses his way", far.has(&"other") and far.has(&"after.far") and far.has(&"after.rain"), str(far))


func _asides(talk: KitTalk) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in range(1, 60):
		talk._turn = i
		var pool: StringName = talk._aside()
		if pool != &"" and not out.has(pool):
			out.append(pool)
		# The first about something he has just given up comes before all else, once.
		if String(pool).begins_with("after.") and (meta.talk_used.get(pool, []) as Array).is_empty() and KitTalkText.pieces(pool).size() > 1:
			meta.talk_used[pool] = [0]
	return out


func _check_much() -> void:
	meta.wipe()
	meta.set_talk_much(KitTalk.Much.CALLS)
	await _at(&"shelf")
	await _seconds(20.0)
	var silent: bool = said.is_empty()
	run.breaker_opened.emit()
	await _seconds(2.0)
	_check("Choice: only calls", silent and talks == ["short.opens 0"] and run.story.talk.tell_a_piece().is_empty(), str(talks))
	meta.set_talk_much(KitTalk.Much.NOTHING)
	run.story.talk._since_call = INF
	run.breaker_rose.emit()
	await _seconds(3.0)
	_check("Choice: or nothing at all", talks == ["short.opens 0"], str(talks))
	var pause: PauseMenu = run.find_children("*", "PauseMenu", true, false)[0]
	pause.open()
	pause.press(&"talk")
	_check("Choice: the pause menu has it", meta.talk_much == KitTalk.Much.ALL and pause.is_open and pause.row_texts().has(KitText.TALK_ROWS[0]), str(pause.row_texts()))
	pause.close()


# --- between runs, and what he gives up ------------------------------------------

func _press(menu: KitMenu, row: int) -> void:
	menu._held = 0.0
	menu.press(row)


func _screen(menu: KitMenu) -> String:
	var texts: Array[String] = []
	for label: Label in menu.find_children("*", "Label", true, false):
		texts.append(label.text)
	return " | ".join(texts)


func _end(held: bool) -> KitMenu:
	if held:
		for stone in run.outposts:
			stone.hurt(99999.0, stone.global_position)
		run.breaker.hurt(99999.0, run.breaker.global_position)
	else:
		run._hurt_well(9999.0)
	var menu: KitMenu = run.get_node(^"KitMenu")
	await _until(func() -> bool: return menu.asks == &"end", 12.0)
	return menu


func _check_menu() -> void:
	# The one before would begin a talk in the empty file.
	run.queue_free()
	await process_frame
	meta.wipe()
	KitMenu._told_at = 0
	# Else its card, the first time it gets up, cuts off what they tell.
	meta.know_kit_hint(&"walks")
	await _at(&"shelf")
	var menu: KitMenu = await _end(true)
	var end: String = _screen(menu)
	_check("Screens: at the end they talk to each other", end.contains(KitTalkText.pieces(&"shelf.held")[0][0][1]) and end.contains(KitTalkText.pieces(&"shelf.held")[0][-1][1]), end)
	var told: int = meta.talk_told.get(&"horse", 0)
	_press(menu, 0)
	var first: String = _screen(menu)
	menu.ask_story()
	_check("Screens: a piece of the horse before the next run, and the same if he looks again", menu.asks == &"story" and meta.talk_told.get(&"horse") == told + 1
			and first.contains(KitTalkText.pieces(&"horse")[told][0][1]) and _screen(menu) == first, first)
	paused = false


## Cut short in a run, on the screen after it comes a piece of the other talk, and in
## the next run they go on where they were and nobody says a line again as if it were
## new (P2-110).
func _check_cut() -> void:
	run.queue_free()
	await process_frame
	meta.wipe()
	meta.know_kit_hint(&"walks")
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	talk._say(&"horse", 1, 0)
	meta.talk_topic = &"horse"
	meta.talk_told[&"horse"] = 1
	talk.stop()
	var line: int = meta.talk_line
	var piece: Array = talk.tell_a_piece()
	_check("Cut: on the screen it's a piece of the other one", line == 1 and not KitTalkText.pieces(&"horse").has(piece) and not piece.is_empty()
			and meta.talk_topic == &"horse" and meta.talk_line == 1 and meta.talk_told[&"horse"] == 1, str(piece))
	await _at(&"shelf")
	talk = run.story.talk
	talk.heard.clear()
	talk._say(&"horse", 1, meta.talk_line)
	_check("Cut: in the next run he asks where he was", talk.heard[0][0][1] == KitTalkText.WHERE_WAS_I, str(talk.heard))
	talk.stop()
	talk.heard.clear()
	talk._cuts = 5
	talk._stopped_at = -INF
	talk._say(&"crack", 0, 2)
	var first: String = talk.heard[0][0][1]
	_check("Cut: whoever says it again says so", (KitTalkText.AGAIN[KitTalkText.TALN] + KitTalkText.AGAIN[KitTalkText.TOAUMA]).has(first), first)
	talk.stop()


## He comes to some stations many times (P2-80): once their own is used up they
## say something that is right anywhere, and nothing twice before all of it.
## A whole conversation (P2-164): it goes on until something cuts it, wherever that is.
func _check_runs(after_begin: float) -> void:
	meta.wipe()
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	var id: StringName = &"thanks"
	var piece: Array = KitTalkText.pieces(id)[0]
	var whole: Array = range(piece.size()).map(func(i: int) -> String: return _line(id, 0, i))
	talk.stop()
	talk._name = &""
	talk._due.clear()
	said.clear()
	_quiet(taln.home)
	talk._say(id, 0, 0)
	meta.talk_topic = id
	await _until(func() -> bool: return said.size() >= 5, 40.0)
	_check("Whole talk: line after line, more than any piece has", said.slice(0, 5) == whole.slice(0, 5), str(said))
	for i in tuning.stops_at + 2:
		_put(run.walker, taln.global_position + Vector3(cos(i) * 9.0, 0, sin(i) * 9.0), false)
	await _ticks(3)
	var at: int = meta.talk_line
	_check("Whole talk: whoever comes cuts it where it is", not talk.is_talking() and at >= 5 and not meta.talk_told.has(id), "line %d" % at)
	_quiet(taln.home)
	var lines: int = said.size()
	await _until(func() -> bool: return said.size() > lines, 30.0)
	_check("Whole talk: soon after they go on with the next line, not with another talk", said[-1] == whole[at] and talk._name == id, "%s, not %s" % [said[-1], whole[at]])
	talk.stop()
	at = meta.talk_line
	talk._stopped_at = -INF
	lines = said.size()
	await _until(func() -> bool: return said.size() >= lines + 2, 40.0)
	_check("Whole talk: much later somebody says that he goes on, and they are at it %d lines before" % tuning.runs_back,
			KitTalkText.AGAIN[piece[at - tuning.runs_back][0]].has(said[lines].get_slice(": ", 1)) and said[lines + 1] == whole[at - tuning.runs_back], str(said.slice(lines)))
	talk._cuts = tuning.cuts_most
	for i in tuning.stops_at + 2:
		_put(run.walker, taln.global_position + Vector3(cos(i) * 9.0, 0, sin(i) * 9.0), false)
	await _ticks(3)
	_check("Whole talk: it may be cut more often than a piece", not talk.is_talking() and tuning.runs_cuts > tuning.cuts_most, "")
	var shown: Array = talk.tell_a_piece()
	_check("Whole talk: between two runs there is a piece of another one", not shown.is_empty() and shown.size() < 6 and meta.talk_topic != id or meta.talk_line > 0, "%s, %s" % [shown, meta.talk_topic])
	_check("Whole talk: which doesn't take its place", meta.talk_line == 0 or meta.talk_topic == id, "%s at %d" % [meta.talk_topic, meta.talk_line])
	meta.wipe()
	talk.reset()
	var short: Array[String] = []
	for one: StringName in KitTalkText.TOPICS:
		if KitTalk.runs_on(one):
			var all: Array = KitTalkText.pieces(one)[0]
			for from in range(1, all.size()):
				var back: int = talk._back_to(one, all, from)
				if back > maxi(from - tuning.runs_back, 0) or (back > 0 and (all[back][1] as String).split(" ").size() < 4):
					short.append("%s %d: %s" % [one, from, all[back][1]])
	_check("Whole talk: wherever it was cut, the line they go on with is one he can make something of", short.is_empty() and tuning.runs_words >= 4, ", ".join(short).left(300))
	tuning.gap_after_begin = after_begin
	for name: StringName in [&"shelf.begin", &"shelf.fortress"]:
		talk._name = name
		talk._finish()
		_check("Whole talk: %s" % ("they begin soon after what they say first" if name == &"shelf.begin" else "after anything else they wait"),
				is_equal_approx(talk._gap, after_begin if name == &"shelf.begin" else tuning.gap) and after_begin < 0.5 * tuning.gap, "%.1f" % talk._gap)
	tuning.wholes = 1
	var first: Array = talk.open_talks()
	talk._wholes = 1
	_check("Whole talk: one in each run", first.has(&"horse") and first.any(KitTalk.runs_on) and not talk.open_talks().any(KitTalk.runs_on), "%s, %s" % [first, talk.open_talks()])
	talk._wholes = 0
	talk._say(id, 0, 0)
	while talk.is_talking():
		talk._next_line()
	_check("Whole talk: once told it counts for this run", talk._wholes == 1 and KitTalk.is_told(id), "%d" % talk._wholes)
	meta.wipe()
	talk.reset()
	var went: Array[StringName] = []
	for i in 4:
		var now: StringName = talk.topic()
		went.append(now)
		talk._name = now
		meta.talk_topic = now
		talk._index = meta.talk_told.get(now, 0)
		talk._finish()
	_check("Whole talk: a run goes a whole one, the station's own, what he can give up, one of the others", went == ([&"thanks", &"shout", &"horse", went[3]] as Array[StringName])
			and not KitTalkText.TOPICS[went[3]].has("memory") and not KitTalk.runs_on(went[3]), str(went))
	# In the next run, by how much else they have told since.
	talk.reset()
	meta.talk_told = {&"thanks": 1, &"shout": tuning.whole_after - 1}
	var early: StringName = talk.topic()
	meta.talk_told[&"horse"] = 1
	_check("Whole talk: another one once they have told so much of the others", not KitTalk.runs_on(early) and talk.topic() == &"behind", "%s, then %s" % [early, talk.topic()])
	meta.wipe()
	talk.reset()
	meta.talk_topic = talk.topic()
	meta.stop_telling(3)
	talk.tell_a_piece()
	_check("Whole talk: cut at the end of a run, on the screen is a piece of what he can give up, and they go on in the next", meta.talk_told.get(&"horse", 0) == 1 and talk.topic() == &"thanks" and meta.talk_line == 3,
			"%s, %s at %d" % [meta.talk_told, talk.topic(), meta.talk_line])
	meta.talk_told = {&"horse": 1, &"sword": 1}
	meta.talk_topic = &""
	meta.talk_line = 0
	talk.tell_a_piece()
	_check("Whole talk: on the screen it is what he can give up soonest", meta.talk_told == {&"horse": 2, &"sword": 1}, str(meta.talk_told))
	for one: StringName in KitTalkText.TOPICS:
		if KitTalk.runs_on(one):
			meta.tell(one, 1)
	talk.reset()
	meta.talk_topic = &""
	_check("Whole talk: with none left what he can give up comes first again", talk.topic() == &"horse", String(talk.topic()))
	tuning.wholes = 0
	meta.wipe()


func _check_more() -> void:
	meta.wipe()
	await _at(&"gates")
	var own: Array = KitTalkText.pieces(&"gates.held")
	var more: Array = KitTalkText.pieces(&"more.held")
	var heard: Array = []
	for i in own.size() + more.size():
		heard.append(run.story.talk.last_words(true))
	var twice: Array = heard.filter(func(piece: Array) -> bool: return heard.count(piece) > 1)
	_check("More: the station's own first, then what is right anywhere, and nothing twice", heard.slice(0, own.size()) == own and heard.all(func(piece: Array) -> bool: return own.has(piece) or more.has(piece))
			and twice.is_empty() and more.size() > 5, "%d of its own, %d more" % [own.size(), more.size()])
	var last: Array = heard[-1]
	_check("More: all of it used, they begin again with its own", own.has(run.story.talk.last_words(true)) and run.story.talk.last_words(true) != last, "")
	await _at(&"eleven")
	for i in KitTalkText.pieces(&"eleven.held").size() + 2:
		if more.has(run.story.talk.last_words(true)):
			more = []
	_check("More: none of it on Roshar", not more.is_empty(), "")


func _check_memories() -> void:
	meta.wipe()
	await _at(&"shelf")
	_check("Memories: nothing to give up at first", run.story.talk.memories_to_give().is_empty() and run.meteor().step == 0, "")
	for id: StringName in [&"horse", &"roof", &"sword", &"bread", &"name"]:
		meta.tell(id, KitTalkText.pieces(id).size())
	var early: Array[StringName] = run.story.talk.memories_to_give()
	var menu: KitMenu = await _end(true)
	_press(menu, 0)
	_check("Memories: after a station Held for the first time, three he has told, and not his name", early.is_empty() and menu.asks == &"memory"
			and menu.option_texts().size() == 5 and menu.option_texts()[3].contains(KitText.SAID_TITLE) and menu.option_texts()[0].contains("The gray horse") and not _all(menu).contains("His name"), _all(menu))
	_check("Memories: what he would press without looking keeps them", menu._rows[-1].has_focus() and menu.option_texts()[-1].contains(KitText.GIVE_NONE), "")
	# P2-131: what he gives away stands beside its row.
	var beside := func() -> String:
		return "" if menu._beside_it == null else "|".join(menu._beside_it.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text))
	var first: String = (KitTalkText.pieces(&"horse")[0][0] as Array)[-1]
	_check("Memories: nothing stands beside the row that keeps them", beside.call() == "", beside.call())
	menu._rows[0].grab_focus()
	for i in 3:
		await process_frame
	_check("Memories: beside a memory's row stands how he told it, no more than fits", (beside.call() as String).contains(first)
			and KitMenu.beginning_of(&"horse").size() <= KitMenu.TOLD_MOST and menu._beside_it.get_combined_minimum_size().y < 700.0, beside.call())
	menu._rows[1].mouse_entered.emit()
	_check("Memories: and with the mouse over another that one", not (beside.call() as String).contains(first) and beside.call() != "", beside.call())
	_press(menu, 0)
	_check("Memories: given up, it is gone from the list, and he has chosen", meta.memories_given == [&"horse"] and menu.asks == &"story" and meta.memories_due == 0
			and _screen(menu).contains(KitText.GIVEN % "The gray horse"), _screen(menu))
	meta.stations_held.assign([&"shelf"])
	await _at(&"watch")
	_check("Memories: his kit hits harder for it, and only his", run.meteor().step == 1 and run.plague().step == 0, "")
	menu = await _end(false)
	_check("Memories: none for a run he didn't Hold", run.story.talk.memories_to_give().is_empty(), "")
	meta.mark_station(&"watch", true)
	meta.give_memory(&"")
	_check("Memories: kept, he isn't asked twice", meta.memories_due == 0 and meta.memories_given.size() == 1, "")
	meta.give_memory(&"name")
	_check("Memories: his name is for all four", KitTalk.steps_of(&"meteor") == 2 and KitTalk.steps_of(&"earth") == 1, "")
	meta.wipe()
	await _at(&"shelf")
	var enough: int = KitTalkText.TOPICS[&"horse"].enough
	meta.tell(&"horse", enough - 1)
	var short: bool = KitTalk.is_known(&"horse")
	meta.tell(&"horse", enough)
	menu = await _end(true)
	_press(menu, 0)
	_check("Memories: he can give one up before all of it is told, and the row says so", not short and enough < KitTalkText.pieces(&"horse").size() and menu.asks == &"memory"
			and menu.option_texts().size() == 3 and _screen(menu).contains(KitText.GIVE_NOT_ALL), _screen(menu))
	_press(menu, 0)
	_check("Memories: he doesn't go on with it then", not KitTalk.is_left(&"horse") and not run.story.talk.open_talks().has(&"horse"), str(run.story.talk.open_talks()))
	meta.take_memory_back(&"horse")
	_check("Memories: he does once he knows it again", KitTalk.is_left(&"horse") and run.story.talk.open_talks().has(&"horse"), str(run.story.talk.open_talks()))
	run.story.talk.tuning.memories_on = false
	meta.memories_due = 1
	_check("Memories: switched off, he keeps them all", run.story.talk.memories_to_give().is_empty(), "")
	run.story.talk.tuning.memories_on = true
	paused = false


func _all(menu: KitMenu) -> String:
	return " | ".join(menu.option_texts())
