extends SceneTree
## Plays whole four-kit runs (P2-41) with KitBot, from the start screen to the
## end screen, and prints how each went. It reports; it never tunes.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/bots/run_kit_bot.gd -- --seeds=1,2,3 [--map=two|three|stones|view|gaps|field|gates|descent|stair|count] [--station=shelf|watch|gates|quiet_field|parting|descent|muster|stair|count|each|eleven|night|ferry|pass|lake|past] [--also=<station,station>|each] [--way[=<1..9>]] [--cycle] [--first=meteor|plague|earth|summon|all|each] [--limit=<s>] [--away] [--beat=<s>] [--skill=<0..1>] [--stay] [--autos=off] [--auto=<kit,kit>] [--held=<n>] [--manners] [--screen] [--heard[=all]] [--record=<file.wav>] [--told] [--talk] [--bets] [--noticed] [--hurt] [--new[=<0|1>]] [--hard=<0|1|2>] [--story [--twice[=<x>]]] [--keeps] [--left[=<runs>]] [--knack=<way,way>|off] [--grounds] [--set=<map|run|story|body|meteor|plague|earth|summon|pillar|remains|knack|noticed|foes|minds|charge|grip|wheel|march|sound|music|auto|bot>.<key>=<value>]
## --map: the map (kit_run_<map>.tscn); two is kit_run.tscn.
## --station: one of his story's stations (P2-51), or each of them, with every station before it Held;
##   its map and its kit go with it. station.<key> in --set changes that station.
## --first: the kit it starts with; all: the row with all four; each: one run per kit and seed.
## --away: nobody at the buttons. He stands where he starts, the kits do what they do by themselves.
## --beat: seconds between two things the bot decides to do (0.45); 1.2 is somebody with slow hands.
## --stay: it keeps the kit it was handed last.
## --autos=off: every kit waits for him.
## --auto=<kit,kit>: only these go on by themselves, to see what one is worth.
## --held: how many runs he has Held before (0), which says how many kits this one has.
## --manners: prints how the kits he has put away got in his way (KitManners).
## --screen: prints what was in the way on the screen (KitScreen): stone before him, the HUD on him and on itself.
## --heard: prints how often a minute each sound was played and how loud at most, and which never,
##   and how loud each part of the music was on average; =all: each sound as it is played.
## --record: keeps what it sounds like, as the engine mixes it. Without --fixed-fps, or it is too fast to hear.
## --told: prints when each new thing came.
## --pace: prints how long nothing went on round him (KitPace).
## --firsts: prints which shaders are seen for the first time in the middle of a run (KitFirsts).
## --new: played by somebody who has only looked at the goal (KitNovice): --new=1 has found out about the held throw.
## --hard: how hard it is set (PlaySettings.hard). Without it easier, as for a player who hasn't chosen.
## --hurt: prints how hurt Taln was: the least Health he had, how long he had less than half, and what took it.
## --thief=kit_duelist|kit_student: one that got away with a plate of his on the run before is out there (P2-163).
## --noticed: prints what stood out in the run, what was counted, and what they talked about at its end (P2-118).
## --bets: prints what Toa'uma bet, how it went, and the best of each thing he bets about (P2-116).
## --talk: prints when Taln and Toa'uma talked, and what about (P2-54).
## --final[=<n>]: the Final Desolation with what all nine stations give him, for at most n places; he always says no.
## --level=<n>: with --cycle, the level of the Desolation run. --plain: without the three modes, as before P2-176.
## --cycle: five Desolations and four holds in a row (P2-173); what he teaches and learns is up to the seed.
## --way: the whole way (P2-81) with all nine Held, from the first place or a later one; what he gives up is up to the seed.
## --also: goes back to that station with all nine Held, and does without this one's thing as well (P2-76).
## --story: plays his story from the first station to the last it has, going again where the Well
##   went dark, with everything kept from run to run; he gives up a memory whenever he can
##   (--keeps: never).
## --twice: with --story or --station, twice as many of them in every chapter (P2-184), or so many times as many.
## --left: what he leaves on a map stays for the next run (P2-94): each seed plays
##   so many runs in a row there (3), and says what he found and used. Without it
##   every run begins on an empty map.
## --knack: he has these of the kits' ways to do something (P2-95, KitKnack) from the start,
##   and picks the rest by the seed; =off: there are none.
## --practice[=<id,id>|each] (P2-147): he practises on these (KitPractice.ALL) with one kit
## after the other, --limit seconds each (60 if none is given), the others put away or, with
## --autos, going on by themselves; prints how many came down and how long one took.
## --onward: the run goes on until the Well closes (P2-144); prints when each Thunderclast
##   came down. Give it a --limit of an hour.
## --grounds: prints how each kit did on each kind of ground.
## --set: a what-if for this run only; map: the layout, after --map. Nothing is saved.

const BOT_META := "user://bot_meta.json"
## A tick this long is one he would see, in ms.
const HITCH := 30.0
const KITS: Array[StringName] = [&"meteor", &"plague", &"earth", &"summon"]
const TUNING := {"story": "res://data/tuning/kits/kit_story_tuning.tres", "run": "res://data/tuning/kits/kit_run_tuning.tres", "body": "res://data/tuning/kits/kit_body_tuning.tres",
		"meteor": "res://data/tuning/kits/kit_meteor_tuning.tres", "plague": "res://data/tuning/kits/kit_plague_tuning.tres",
		"earth": "res://data/tuning/kits/kit_earth_tuning.tres", "summon": "res://data/tuning/kits/kit_summon_tuning.tres",
		"pillar": "res://data/tuning/kits/kit_pillar_tuning.tres",
		"remains": "res://data/tuning/kits/kit_remains_tuning.tres", "ranks": "res://data/tuning/kits/kit_ranks_tuning.tres", "knack": "res://data/tuning/kits/kit_knack_tuning.tres", "bets": "res://data/tuning/kits/kit_bets_tuning.tres", "noticed": "res://data/tuning/kits/kit_noticed_tuning.tres", "minds": "res://data/tuning/kits/kit_minds_tuning.tres", "thief": "res://data/tuning/kits/kit_thief_tuning.tres",
		"charge": "res://data/tuning/kits/kit_charge_tuning.tres",
		"grip": "res://data/tuning/kits/kit_grip_tuning.tres",
		"wheel": "res://data/tuning/kits/kit_wheel_tuning.tres",
		"march": "res://data/tuning/kits/kit_march_tuning.tres",
		"cycle": "res://data/tuning/kits/kit_cycle_tuning.tres",
		"fused": "res://data/tuning/kits/kit_fused_tuning.tres",
		"onward": "res://data/tuning/kits/kit_onward_tuning.tres",
		"answer": "res://data/tuning/kits/kit_answer_tuning.tres",
		"sound": "res://data/tuning/kits/kit_sound_tuning.tres", "music": "res://data/tuning/kits/kit_music_tuning.tres",
		"foes": "res://data/tuning/kits/kit_foes_tuning.tres", "auto": "res://data/tuning/kits/kit_auto_tuning.tres"}

## The map it plays on (KitMapLayout.id).
var map: StringName = KitMapLayout.FIRST
## His story's stations to play, if any, and the one being played.
var stations: Array[KitStation] = []
var station: KitStation
## What else he does without there, back at a station he has Held (P2-76): any of
## these, one run each. Empty: his first time there.
var alsos: Array[KitStation] = []
var also: KitStation
## The whole way (P2-81): the place it begins at, from 1; 0: it isn't played.
var way_from: int = 0
var way: KitMarch.State
## The cycle of Desolations (P2-173): all of it, as often as --cycle says.
var cycles: bool = false
## The Final Desolation, as far as this many places (P2-177), and the one he is in. And the
## level of a Desolation run (P2-178).
var finals: int = 0
var last: KitFinal.State = null
var level: int = 0
var policy: ModePolicy
var part: KitCycle.State
var story: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var limit: float = 900.0
var away: bool = false
var told: bool = false
var bets: bool = false
var tells_noticed: bool = false
var tells_hurt: bool = false
## --new[=<0|1>]: somebody who has only looked at the goal (KitNovice); -1: the bot.
var novice: int = -1
## --hard=0|1|2: easier (what a player begins with), as it was made, harder (PlaySettings.hard).
var hard: int = 0
var thief_kind: StringName = &""
var talk: bool = false
var whole_story: bool = false
## Every chapter with twice as many of them, or so many times as many (P2-184).
var twice: bool = false
var keeps: bool = false
## How many runs in a row on one map, with what he left in the one before.
var in_a_row: int = 1
## Runs at one station before the bot gives up on it.
const MOST_RUNS := 5
## A run in free play goes on until the Well closes (KitOnward).
var onward: bool = false
## Whom he practises on, and whether the kits he has put away help (KitPractice).
var practises: Array[StringName] = []
var autos: bool = false
var grounds: bool = false
var manners: bool = false
var paces: bool = false
var tells_firsts: bool = false
var screen: bool = false
var hears: bool = false
var log_heard: bool = false
var record: String = ""
## By sound: how often it was played in all runs, and the loudest.
var heard: Dictionary[StringName, int] = {}
var loudest: Dictionary[StringName, float] = {}
var heard_for: float = 0.0
## By part of the music: how loud it was, over all looks at it, and how many those were.
var music: Dictionary[StringName, float] = {}
var music_looks: int = 0
var held_before: int = 0
## Which of the kits' two ways he has from the start.
var knacks: Array[StringName] = []
## How often each way did something in this run, and what the lights went out for.
var used_ways: Dictionary[StringName, int] = {}
var went_for: Dictionary[StringName, int] = {}
## The kits that may go on by themselves; all, if empty.
var alone: Array[StringName] = []
var habits: Dictionary[StringName, Variant] = {}
## Held here so what --set changes outlasts the call that changes it.
var held: Array[Resource] = []
var failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var seeds: Array[int] = [1, 2, 3]
	var firsts: Array[StringName] = [&"meteor"]
	for arg: String in OS.get_cmdline_user_args():
		var value: String = arg.get_slice("=", 1)
		if arg.begins_with("--seeds="):
			seeds.assign(Array(value.split(",")).map(func(part: String) -> int: return int(part)))
		elif arg.begins_with("--first="):
			firsts.assign(KITS if value == "each" else [StringName(value)])
		elif arg.begins_with("--station="):
			for one in story.stations + story.past:
				if value == "past" and story.past.has(one):
					stations.append(one)
				elif value == "each" and story.past.has(one):
					continue
				elif value == "each" or value == String(one.id):
					stations.append(one)
		elif arg.begins_with("--also="):
			alsos = story.stations.filter(func(one: KitStation) -> bool: return value == "each" or value.split(",").has(String(one.id)))
		elif arg.begins_with("--map="):
			map = StringName(value)
		elif arg.begins_with("--limit="):
			limit = float(value)
		elif arg == "--away":
			away = true
		elif arg.begins_with("--beat="):
			habits[&"beat"] = float(value)
		elif arg.begins_with("--skill="):
			habits[&"skill"] = float(value)
		elif arg == "--stay":
			habits[&"changes_every"] = 0.0
		elif arg == "--autos=off":
			habits[&"autos"] = false
		elif arg.begins_with("--auto="):
			alone.assign(Array(value.split(",")).map(func(part: String) -> StringName: return StringName(part)))
		elif arg == "--knack=off":
			KitKnack.tuning.on = false
		elif arg.begins_with("--knack="):
			knacks.assign(Array(value.split(",")).map(func(part: String) -> StringName: return StringName(part)))
		elif arg.begins_with("--held="):
			held_before = int(value)
		elif arg == "--onward":
			onward = true
		elif arg == "--practice" or arg.begins_with("--practice="):
			practises.assign(KitPractice.ALL if value in ["each", "--practice"] else Array(value.split(",")).map(func(part: String) -> StringName: return StringName(part)))
		elif arg == "--autos":
			autos = true
		elif arg == "--grounds":
			grounds = true
		elif arg == "--manners":
			manners = true
		elif arg == "--pace":
			paces = true
		elif arg == "--firsts":
			tells_firsts = true
		elif arg == "--screen":
			screen = true
			# As big as people play it: a window without a head is 64 pixels wide.
			root.size = Vector2i(1280, 720)
		elif arg == "--heard" or arg == "--heard=all":
			hears = true
			log_heard = value == "all"
		elif arg.begins_with("--record="):
			record = arg.trim_prefix("--record=")
			Engine.max_fps = 60
			AudioServer.add_bus_effect(0, AudioEffectRecord.new())
			(AudioServer.get_bus_effect(0, 0) as AudioEffectRecord).set_recording_active(true)
		elif arg == "--told":
			told = true
		elif arg == "--bets":
			bets = true
		elif arg == "--noticed":
			tells_noticed = true
		elif arg == "--new" or arg.begins_with("--new="):
			novice = int(arg.get_slice("=", 1)) if arg.contains("=") else 0
		elif arg.begins_with("--hard="):
			hard = clampi(int(arg.get_slice("=", 1)), 0, 2)
		elif arg == "--hurt":
			tells_hurt = true
		elif arg.begins_with("--thief="):
			thief_kind = StringName(arg.get_slice("=", 1))
		elif arg == "--talk":
			talk = true
		elif arg == "--story":
			whole_story = true
		elif arg == "--twice" or arg.begins_with("--twice="):
			twice = true
			if arg.contains("="):
				# --twice=2,1.5: and so many times the Health for their stones.
				KitTree.tuning.twice = float(value.get_slice(",", 0))
				KitTree.tuning.twice_stones = float(value.get_slice(",", 1)) if value.contains(",") else 1.0
		elif arg == "--cycle":
			cycles = true
		elif arg.begins_with("--level="):
			level = int(value)
		elif arg.begins_with("--final"):
			finals = maxi(1, int(value)) if arg.contains("=") else 40
		elif arg == "--plain":
			# As it was before there were three modes (P2-176).
			KitTree.tuning.on = false
			KitRogue.on = false
		elif arg.begins_with("--way"):
			way_from = maxi(1, int(value)) if arg.contains("=") else 1
		elif arg == "--keeps":
			keeps = true
		elif arg.begins_with("--left"):
			in_a_row = maxi(1, int(value)) if arg.contains("=") else 3
		elif arg.begins_with("--set="):
			_set_number(arg.trim_prefix("--set="))
	var meta: MetaState = Meta.state()
	meta.redirect(BOT_META)
	PlaySettings.redirect("user://bot_settings.json")
	PlaySettings.hard = hard
	if talk or bets or whole_story or tells_noticed:
		Meta.talk_first = KitTalk.Much.ALL
	KitLandView.on = false
	Telemetry.recorder().directory = "user://telemetry_bot/kits"
	print("start    seed  how     time  wave  kills  Well  downs  falls at        opens  rises  kits at          new things  closest  combos  a minute  most  tick ms (99%)")
	if not practises.is_empty():
		for id in practises:
			for run_seed in seeds:
				await _practise(id, run_seed)
		quit()
		return
	if way_from > 0:
		firsts.clear()
		for run_seed in seeds:
			await _whole_way(run_seed)
	if whole_story:
		firsts.clear()
		for run_seed in seeds:
			await _whole_story(run_seed)
	if finals > 0:
		firsts.clear()
		for run_seed in seeds:
			await _whole_final(run_seed)
	if cycles:
		firsts.clear()
		for run_seed in seeds:
			await _whole_cycle(run_seed)
	for one in stations:
		station = one
		map = one.map
		print(one.id)
		for run_seed in seeds:
			meta.wipe()
			meta.twice = twice
			for before in story.stations:
				if before == one and alsos.is_empty():
					break
				meta.stations_held.append(before.id)
			policy = ModePolicy.new(run_seed)
			if KitTree.tuning.on:
				var has := KitStory.new()
				print("      buys %s; %d points" % [policy.spend(has.kits_held()), KitTree.points_all()])
				has.free()
			if alsos.is_empty():
				for i in in_a_row:
					# The same station again, as if he hadn't Held it.
					meta.stations_held.erase(one.id)
					await _one(one.kit, run_seed * 100 + i if in_a_row > 1 else run_seed)
			for other in alsos:
				if other == one or other.rule in KitStory.ONLY_THERE \
						or (one.rule in KitStory.THE_SAME and other.rule in KitStory.THE_SAME):
					continue
				also = other
				printraw("+", other.id, " ")
				await _one(one.kit, run_seed)
	if not stations.is_empty():
		firsts.clear()
	for first in firsts:
		for run_seed in seeds:
			meta.wipe()
			meta.kit_runs_held = held_before
			meta.goes_on = onward
			for i in in_a_row:
				await _one(first, run_seed * 100 + i if in_a_row > 1 else run_seed)
	meta.wipe()
	if hears:
		_print_heard()
	if not record.is_empty():
		var tape := AudioServer.get_bus_effect(0, 0) as AudioEffectRecord
		tape.set_recording_active(false)
		tape.get_recording().save_to_wav(record)
	quit(failed)


## Every file there is belongs to a sound somebody should hear at some time.
func _print_heard() -> void:
	var minutes: float = maxf(heard_for / 60.0, 0.1)
	var cues: Array = heard.keys()
	cues.sort_custom(func(a: StringName, b: StringName) -> bool: return heard[a] > heard[b])
	print("heard in %.1f minutes, by sound: how often a minute, and how loud at most (dB)" % minutes)
	for cue: StringName in cues:
		print("  %-12s %6.1f   %5.1f" % [cue, heard[cue] / minutes, linear_to_db(maxf(loudest[cue], 0.0001))])
	var never: Array[String] = []
	for cue: StringName in KitSounds.TUNING.levels:
		if not heard.has(cue):
			never.append(cue)
	print("not played: ", ", ".join(never))
	print("music, how loud each part was on average: ", ", ".join(KitMusic.parts().map(func(part: StringName) -> String:
		return "%s %.2f" % [part, music.get(part, 0.0) / maxi(music_looks, 1)])))


## So long on one of them with each kit.
func _practise(id: StringName, run_seed: int) -> void:
	var out: Array[String] = []
	for kit in KITS:
		Meta.state().wipe()
		var on: StringName = KitPractice.map_for(id, KitMapLayout.of(map), [KitMapLayout.FIRST, &"three", &"round"] as Array[StringName])
		Cycle.director().next_seed = run_seed
		var run: KitRun = (load(KitMapLayout.scene_of(on)) as PackedScene).instantiate()
		root.add_child(run)
		await process_frame
		(run.get_node(^"KitMenu") as KitMenu)._shut()
		var bot := KitBot.new()
		for habit in habits:
			bot.set(habit, habits[habit])
		bot.set_up(run, run_seed)
		bot.picks.assign([kit])
		run.practice.begin(id)
		run.take_kit(run.kit(kit))
		for one in run.kits:
			one.auto_on = autos
		run.add_child(bot)
		var took: Array[float] = []
		var others: Array[int] = [0, 0]
		run.practice.down.connect(func(_what: StringName, seconds: float, _best: bool) -> void:
			if is_finite(seconds):
				took.append(seconds)
			else:
				others[0] += 1)
		run.taln().went_down.connect(func() -> void: others[1] += 1)
		for i in roundi((limit if limit < 900.0 else 60.0) * 60.0):
			await physics_frame
			# He stays with this one.
			if run.hand and run.hand.id != kit:
				run.take_kit(run.kit(kit))
		took.sort()
		out.append("%s %d down, %s, %d got in, he fell %d times" % [kit, took.size(), "%.1f s (%.1f to %.1f)" % [took[took.size() / 2], took[0], took[-1]] if not took.is_empty() else "-", others[0], others[1]])
		run.queue_free()
		await process_frame
	print("%-12s %4d  %s" % [id, run_seed, "\n                   ".join(out)])


## Every station there is, one run after the other, as a player would go through them.
func _whole_story(run_seed: int) -> void:
	var meta: Meta = Meta.state()
	meta.wipe()
	meta.twice = twice
	var story := KitStory.new()
	var runs: int = 0
	var tries: int = 0
	while not story.open_stations().is_empty() and tries < MOST_RUNS:
		# Which of two is up to the seed.
		var open: Array[KitStation] = story.open_stations()
		station = open[(run_seed + runs) % open.size()]
		map = station.map
		print(station.id, "   given up: ", ", ".join(meta.memories_given))
		policy = ModePolicy.new(run_seed)
		if KitTree.tuning.on:
			print("      buys %s; %d points" % [policy.spend(story.kits_held()), KitTree.points_all()])
		await _one(station.kit, run_seed * 100 + runs)
		runs += 1
		tries = 0 if meta.stations_held.has(station.id) else tries + 1
	print("story: %d of %d stations Held in %d runs; told: %s; given up: %s" % [meta.stations_held.size(), story.tuning.stations.size(), runs,
			meta.talk_told, ", ".join(meta.memories_given)])
	story.free()


## All nine in a row with one Well, as far as he gets.
func _whole_way(run_seed: int) -> void:
	var meta: Meta = Meta.state()
	meta.wipe()
	meta.stations_held.assign(story.stations.map(func(one: KitStation) -> StringName: return one.id))
	way = KitMarch.fresh(story, way_from - 1)
	way.dice = run_seed
	way.well = 1.0
	var picks := RandomNumberGenerator.new()
	picks.seed = run_seed
	var wells: Array[String] = []
	while true:
		var at: KitStation = story.stations[way.at]
		var before: int = way.at
		map = at.map
		printraw("%-12s" % at.id)
		KitMarch.chosen = way
		await _one(at.kit if at.kit != &"" else &"all", run_seed * 100 + way.at)
		wells.append(str(roundi(way.well * 100.0)))
		if way.at == before or way.at >= story.stations.size():
			break
		KitMarch.give_up(way, picks.randi() % way.offer.size())
	print("way: seed %d, %d of %d in %d:%02d, down %d times, the Well after each %s; without %s; harder %s" % [run_seed, way.at, story.stations.size(), int(way.seconds) / 60, int(way.seconds) % 60,
			way.downs, " ".join(wells), ", ".join(way.without), ", ".join(way.gains)])
	way = null


## Five Desolations and the four holds between them, with what a person would pick: a kit
## and lessons by the seed.
func _whole_cycle(run_seed: int) -> void:
	Meta.state().wipe()
	part = KitCycle.fresh(run_seed)
	var picks := RandomNumberGenerator.new()
	picks.seed = run_seed
	var said: Array[String] = []
	policy = ModePolicy.new(run_seed)
	if KitRogue.on:
		Meta.state().cycle_level = level
		KitRogue.begin(part, level)
	while not part.part in [KitCycle.Part.DONE, KitCycle.Part.OVER]:
		match part.part:
			KitCycle.Part.KIT:
				KitRogue.take_first(part, policy.one_of(KitRogue.first_kits(part)))
			KitCycle.Part.GETS:
				KitRogue.take(part, policy.one_of(part.gets))
			KitCycle.Part.NEXT:
				KitRogue.go_to(part, policy.one_of(part.next))
				said.append("to %s (%s)" % [part.route[-1], part.twist])
			KitCycle.Part.TEACH:
				while KitCycle.wants_kit(part):
					var left: Array[StringName] = KITS.filter(func(kit: StringName) -> bool: return not part.kits.has(kit))
					KitCycle.take_kit(part, left[picks.randi() % left.size()])
				while part.part == KitCycle.Part.TEACH:
					KitCycle.teach(part, KitCycle.LESSONS[picks.randi() % KitCycle.LESSONS.size()])
			KitCycle.Part.AFTER:
				while part.forgets > 0:
					KitCycle.let_go(part, part.lessons.keys()[picks.randi() % part.lessons.size()])
				said.append("%d of %d live (%d%%), %s" % [part.people, part.before, roundi(part.stood * 100.0), ", ".join(part.downed.map(func(id: StringName) -> String: return id.trim_prefix("fused_")))])
				KitCycle.after(part)
			KitCycle.Part.WAY:
				KitCycle.learn(part, part.offer[picks.randi() % part.offer.size()])
			KitCycle.Part.YEARS:
				said.append("held %d s, %d years, %d people" % [part.held[-1], part.years[-1], part.people])
				KitCycle.next_return(part)
			_:
				map = KitCycle.map_of(part)
				printraw("%-12s" % ("hold" if part.part == KitCycle.Part.HOLD else String(part.place())))
				var was: KitCycle.Part = part.part
				KitCycle.chosen = part
				await _one(part.kits[0], run_seed * 100 + part.at)
				print("      kits %s, got %s, knows %s, ways %s; Fused came %s, down %s; Well %d%%, got in %d, used %s, lights %s %s" % [part.kits, part.gains, part.lessons, part.ways, came, downed, shown_well, got_in, used_ways, went_for, "" if part.part != was else "NOT OVER"])
				print("      so far %s" % [KitWorth.to_save(part.worth)])
				if part.part == was:
					break
	said.append("%d live at the end" % part.people)
	print("cycle: seed %d in %d:%02d, down %d times: %s" % [run_seed, int(part.seconds) / 60, int(part.seconds) % 60, part.downs, "; ".join(said)])
	part = null


## Braize without an end, with what the nine stations give him and every question answered
## with no.
func _whole_final(run_seed: int) -> void:
	var meta: Meta = Meta.state()
	meta.wipe()
	meta.stations_held.assign(story.stations.map(func(one: KitStation) -> StringName: return one.id))
	policy = ModePolicy.new(run_seed)
	print("bought ", policy.spend(KitTree.KITS))
	last = KitFinal.fresh()
	last.dice = run_seed
	var wells: Array[String] = []
	while last.legs < finals:
		var before: int = last.legs
		var lost: int = last.lost.size()
		map = KitFinal.place(last).map
		printraw("%-12s" % KitFinal.place(last).id)
		KitFinal.chosen = last
		await _one(&"all", run_seed * 100 + last.legs)
		wells.append("%d%s" % [roundi(last.well * 100.0), " (%d no)" % (last.lost.size() - lost) if last.lost.size() > lost else ""])
		if last.legs == before:
			break
		KitFinal.take(last, policy.one_of(last.offer))
	print("final: seed %d, %d years, %d places in %d:%02d, down %d times, %d down; the Well after each %s; gave up %s; got %s" % [run_seed, last.years(), last.legs,
			int(last.seconds) / 60, int(last.seconds) % 60, last.downs, last.kills, " ".join(wells), last.lost, last.gains])
	print("      did %s" % [KitWorth.to_save(last.worth)])
	last = null


var came: Dictionary[StringName, int] = {}
var downed: Dictionary[StringName, int] = {}
var shown_well: int = 0
var got_in: int = 0


## what is <map|run|body|kit|bot>.<key>=<value>, the value written as GDScript would.
func _set_number(what: String) -> void:
	var owner_name: String = what.get_slice(".", 0)
	var key: String = what.trim_prefix(owner_name + ".").get_slice("=", 0)
	var value: Variant = str_to_var(what.get_slice("=", 1))
	if owner_name == "station":
		for one in stations:
			one.set(key, value)
		return
	if owner_name == "bot":
		habits[key] = value
		return
	var path: String = "res://data/map/kits/%s.tres" % map if owner_name == "map" else TUNING[owner_name]
	var resource: Resource = load(path)
	if not key in resource:
		push_error("No number named %s in %s." % [key, path])
		return
	resource.set(key, value)
	held.append(resource)


func _one(first: StringName, run_seed: int) -> void:
	if thief_kind != &"" and Meta.state().thief.is_empty():
		Meta.state().thief = {"kind": String(thief_kind), "name": KitThief.tuning.names[thief_kind][0], "times": 1}
	var cycle: Cycle = Cycle.director()
	cycle.next_seed = run_seed
	var run: KitRun = (load(KitMapLayout.scene_of(map)) as PackedScene).instantiate()
	root.add_child(run)
	var menu: KitMenu = run.get_node(^"KitMenu")
	var bot: KitBot = KitNovice.new() if novice >= 0 else KitBot.new()
	if novice > 0:
		(bot as KitNovice).knows = novice
	if policy == null:
		policy = ModePolicy.new(run_seed)
	bot.policy = policy
	for habit in habits:
		bot.set(habit, habits[habit])
	bot.set_up(run, run_seed)
	# The others in an order of this seed's own.
	bot.picks.assign(KITS)
	for i in range(bot.picks.size() - 1, 0, -1):
		var j: int = bot.rng.randi() % (i + 1)
		var kept: StringName = bot.picks[i]
		bot.picks[i] = bot.picks[j]
		bot.picks[j] = kept
	if not away:
		run.add_child(bot)

	var falls: Array[String] = []
	var kits_at: Array[String] = []
	var times: Array[float] = []
	var at := {"opens": "-", "rises": "-"}
	var lines: Array[String] = []
	var new_thing := func(what: String) -> void:
		times.append(cycle.play_time)
		lines.append("      %4d s  %s" % [cycle.play_time, what])
	run.outpost_fell.connect(func(_stone: KitFoeStone) -> void: falls.append(str(int(cycle.play_time))))
	var hurt := {"least": 100.0, "low": 0.0, "by": {}, "dips": 0, "is_low": false}
	if tells_hurt:
		run.taln().struck.connect(func(amount: float, _from: Vector3) -> void:
			hurt.by[run.taln().struck_by] = hurt.by.get(run.taln().struck_by, 0.0) + amount)
	run.breaker_opened.connect(func() -> void: at.opens = str(int(cycle.play_time)))
	run.breaker_there.connect(func() -> void: print("      it is at the Well after %d s, with %.0f of its Health, the Well at %.0f" % [int(cycle.play_time), run.breaker.hp, run.well_health]))
	run.ended.connect(func(_how: Cycle.Outcome) -> void:
		if run.ride.rides > 0:
			print("      up on the Thunderclast %d times, %.0f s of it" % [run.ride.rides, run.ride.seconds])
		if run.answer.steps > 0:
			print("      %.2f times as many of them, since it went well before" % run.answer.crowd()))
	run.breaker_rose.connect(func() -> void: at.rises = str(int(cycle.play_time)))
	run.progress.learned.connect(func(kit: Kit, ability: StringName) -> void: new_thing.call("%s: %s" % [kit.id, ability]))
	run.progress.stepped.connect(func(kit: Kit) -> void: new_thing.call("%s hits harder" % kit.id))
	run.progress.hinted.connect(func(text: String) -> void: new_thing.call("told: " + text))
	# Where it goes on: when each Thunderclast came down, which one it was, and the Well then.
	var clasts: Array[String] = []
	run.onward.one_down.connect(func(_many: int) -> void: clasts.append("%s %d s, wave %d, Well %d" % [run.breaker.icon().trim_prefix("thunderclast").trim_prefix("_") if run.breaker.icon() != &"thunderclast" else "throws", cycle.play_time, run.wave, run.well_health]))
	var said_after: Array[StringName] = []
	run.story.talk.shown.connect(func(pool: StringName, _index: int) -> void:
		if run.over:
			said_after.append(pool))
	var wagers: Array[String] = []
	var wager := func(how: String, bet: KitBet) -> void:
		wagers.append("%d s %s %s %d (best %.1f)" % [cycle.play_time, how, bet.id, run.bets.many, run.bets.best.get(bet.id, 0.0)])
	run.bets.asked.connect(func(bet: KitBet, _many: int) -> void: wager.call("bets", bet))
	run.bets.was_done.connect(func(bet: KitBet) -> void: wager.call("done", bet))
	run.bets.ran_out.connect(func(bet: KitBet) -> void: wager.call("not", bet))
	run.bets.came_to_nothing.connect(func(bet: KitBet) -> void: wager.call("nobody came", bet))
	run.bets.bellowed.connect(func(_at: Vector3, radius: float, hits: int) -> void:
		wagers.append("%d s shouts %.1f m, %d of them" % [cycle.play_time, radius, hits]))
	if hears:
		run.sounds.played.connect(func(cue: StringName, gain: float, pitch: float) -> void:
			heard[cue] = heard.get(cue, 0) + 1
			loudest[cue] = maxf(loudest.get(cue, 0.0), gain)
			if log_heard:
				print("PLAYED %.3f %s %.4f %.3f" % [run.sounds._clock, cue, gain, pitch]))
	var listen := func() -> void:
		music_looks += 1
		for part in KitMusic.parts():
			music[part] = music.get(part, 0.0) + run.music.level(part)
	if hears:
		physics_frame.connect(listen)
	var found: Array[String] = []
	var used: Array[String] = []
	run.remains.used.connect(func(what: StringName) -> void: used.append(what))
	var spoken: Array[String] = []
	run.story.talk.began.connect(func(what: StringName, index: int) -> void:
		var from: int = run.story.talk._said
		spoken.append("%d %s %d%s" % [cycle.play_time, what, index, "~0" if from == 0 and run.story.talk._lead > 0 else "" if from == 0 else ("+%d" if not run.story.talk.picks_up.is_empty() else "~%d") % from]))
	run.story.talk.stopped.connect(func(what: StringName, _index: int, line: int) -> void: spoken.append("%d stopped %s at line %d" % [cycle.play_time, what, line]))
	run.story.talk.shown.connect(func(what: StringName, index: int) -> void: spoken.append("%d %s %d=" % [cycle.play_time, what, index]))
	run.progress.took.connect(func(kit: Kit) -> void:
		new_thing.call("takes " + kit.id)
		kits_at.append(str(int(cycle.play_time))))

	# The start screen, answered as a person would.
	for i in 40:
		await process_frame
	while not record.is_empty() and menu._held > 0.0:
		await process_frame
	if menu.asks != &"start" and way == null and part == null and last == null:
		push_error("No start screen.")
		failed += 1
	if way or part or last:
		pass
	elif station and KitTree.tuning.on:
		if also:
			menu.ask_also(station)
			menu._held = 0.0
			menu.press(run.story.things_for(station).find(also))
		else:
			menu._shut()
			menu._go_to_station(station)
	elif station and story.past.has(station):
		menu.press(1)
		menu._held = 0.0
		menu.press(int(KitCycle.TUNING.on) * KitMenu.FIRST_PAST + story.past.find(station))
	elif station:
		menu.press(0)
		menu._held = 0.0
		if also:
			menu.ask_also(station)
			menu._held = 0.0
			menu.press(run.story.things_for(station).find(also))
		else:
			menu.press(run.story.open_stations().find(station))
	else:
		# With the three modes the kits have a screen of their own and come first there.
		var before: int = KitMenu.FIRST_KIT
		if KitTree.tuning.on:
			menu.ask_free()
			menu._held = 0.0
			before = 0
		menu.press(before + (KITS.find(first) if first != &"all" else KITS.size()))
	await process_frame
	if run.hand == null or (first != &"all" and way == null and part == null and last == null and not station and run.hand.id != first):
		push_error("The run didn't begin.")
		failed += 1
		run.queue_free()
		return

	found.assign(run.remains.things.map(func(one: KitRemains.Thing) -> String: return one.what))

	var watch := KitManners.new()
	run.add_child(watch)
	watch.set_up(run)
	var pace: KitPace
	if paces:
		pace = KitPace.new()
		run.add_child(pace)
		pace.set_up(run)
	var firsts: KitFirsts
	if tells_firsts:
		firsts = KitFirsts.new()
		run.add_child(firsts)
		firsts.set_up(run)
	var look: KitScreen
	if screen:
		look = KitScreen.new()
		run.add_child(look)
		look.set_up(run)
	for kit in run.kits:
		kit.auto_on = alone.is_empty() or kit.id in alone
		for knack: StringName in KitKnack.OF[kit.id]:
			if knacks.has(knack):
				kit.knack = knack
		for way: StringName in KitKnack.LEARNED[kit.id]:
			if knacks.has(way):
				kit.ways.append(way)
		kit.did.connect(func(way: StringName) -> void: used_ways[way] = used_ways.get(way, 0) + 1)
	bot.knacks = knacks
	used_ways.clear()
	went_for.clear()
	run.fused.light_went.connect(func(_one: KitFused.One, art: int, _left: int) -> void: went_for[KitFused.ARTS[art]] = went_for.get(KitFused.ARTS[art], 0) + 1)
	var most: int = 0
	var ticks: Array[float] = []
	# The longest waits between two ticks, by when they came.
	var hitches: Array[Dictionary] = []
	var since: int = Time.get_ticks_usec()
	while not ((menu.asks in [&"end", &"without", &"final_gets"] or menu.asks.begins_with("cycle"))) and cycle.play_time < limit:
		await physics_frame
		if tells_hurt and not run.over:
			var share: float = 100.0 * run.taln().health.current / run.taln().tuning.max_health
			hurt.least = minf(hurt.least, share)
			hurt.low += 1.0 / 60.0 if share < 50.0 else 0.0
			if share < 30.0 and not hurt.is_low:
				hurt.dips += 1
			hurt.is_low = share < (45.0 if hurt.is_low else 30.0)
		if away and menu.asks == &"next":
			menu.press(0)
		var now: int = Time.get_ticks_usec()
		if not paused:
			most = maxi(most, run.swarm().get_alive_count())
			ticks.append((now - since) / 1000.0)
			if ticks.back() > HITCH:
				hitches.append({"at": cycle.play_time, "ms": ticks.back()})
		since = now
	ticks.sort()
	var closest: float = INF
	for i in range(1, times.size()):
		closest = minf(closest, times[i] - times[i - 1])
	var pressed: int = 0
	for button in bot.presses:
		pressed += bot.presses[button]
	var how: String = "time"
	came = run.fused.came.duplicate()
	downed = run.fused.downed.duplicate()
	shown_well = roundi(run.well_health)
	got_in = run.got_in
	if (menu.asks in [&"end", &"without", &"final_gets"] or menu.asks.begins_with("cycle")):
		how = "held" if cycle.outcome == Cycle.Outcome.HELD else "closed"
	print("%-8s %4d  %-6s %5d  %4d  %5d  %4d  %5d  %-14s  %5s  %5s  %-15s  %10d  %7s  %6d  %8d  %4d  %.1f (%.1f)" % [first, run_seed, how,
			cycle.play_time, run.wave, run.kills, run.well_health, run.taln().downs, " ".join(falls), at.opens, at.rises,
			" ".join(kits_at), times.size(), "-" if closest == INF else str(int(closest)), run.combos.size(),
			pressed / maxf(cycle.play_time / 60.0, 0.1), most, ticks[ticks.size() / 2], ticks[int(ticks.size() * 0.99)]])
	if not bot.bought.is_empty():
		print("      bought on the way: ", bot.bought)
	if run.onward.on:
		print("      %d down: %s; steps %s" % [run.onward.fell, "; ".join(clasts), " ".join(run.kits.map(func(kit: Kit) -> String: return str(kit.steps())))])
	if bot.banks:
		print("      throws %d, by way of a stone %d, came off it %d; %d pillars down on %d" % [bot.throws, bot.banked, bot.came_off, run.pillars.count, run.pillars.under])
	if bot.climbs:
		print("      up on something %d of %d s as Plaguebringer" % [bot.up_high, bot.as_plague])
	if run.habit:
		print("      %s %d times: got him %d, ended %s" % [run.habit.called(), run.habit.runs, run.habit.over_him, run.habit.ends])
	if run.story.past:
		print("      ", ", ".join(run.story.past.facts().map(func(fact: Array) -> String: return fact[1])))
	if in_a_row > 1:
		print("      found there: %s; used: %s" % [", ".join(found), ", ".join(used)])
	if grounds:
		for key in run.by_ground:
			var one: KitRun.OnGround = run.by_ground[key]
			print("      %-15s %4d s  %3d kills a minute  %3d damage a minute" % [key, one.seconds,
					one.kills * 60.0 / maxf(one.seconds, 1.0), one.hurt * 60.0 / maxf(one.seconds, 1.0)])
	# A closed run asks for nothing but another one, which would run beside the next.
	if whole_story and menu.asks == &"end" and how == "held":
		menu._held = 0.0
		menu.press(0)
		menu._held = 0.0
		if menu.asks == &"memory":
			menu.press(menu._rows.size() - 1 if keeps else 0)
	# With what they say on the screen before the next run.
	if talk:
		print("      talk: ", ", ".join(spoken))
	if tells_noticed:
		var it: KitNoticed = run.noticed
		print("      stood out: %s%s; said %s" % ["(first time) " if it.is_first else "", it.stands_out, ", ".join(said_after)])
		print("      counted: took %s, down %s, under %d, into stones %d, elites %d, most %s, near %.0f m, %d s of %d, beaten %s" % [it.took, it.downs_by, it.unders, it.rams, it.elites,
				it.most, it.near, cycle.play_time, Meta.state().usual.get(KitNoticed.SECONDS, 0.0), it.beaten])
	if bets:
		print("      bets: ", "; ".join(wagers))
		print("      best: ", ", ".join(run.bets.best.keys().map(func(id: StringName) -> String: return "%s %.1f" % [id, run.bets.best[id]])))
	if tells_hurt:
		var by: Array = hurt.by.keys()
		by.sort_custom(func(a: StringName, b: StringName) -> bool: return hurt.by[a] > hurt.by[b])
		print("      hurt: least %d%%, under half for %d s, under a third %d times, took %d a minute: %s" % [hurt.least, hurt.low, hurt.dips,
				hurt.by.values().reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) * 60.0 / maxf(cycle.play_time, 1.0),
				", ".join(by.slice(0, 6).map(func(id: StringName) -> String: return "%s %d" % [id, hurt.by[id]]))])
		print("      minds: %d jumped, %d hit him, %d times some came for him" % [run.minds.jumps, run.minds.hits, run.minds.packs])
		var thief: KitThief = run.thief
		if thief.has_taken or thief.called != &"" or not thief.told().is_empty():
			print("      thief: %s, %s; %s" % [KitText.THIEVES.get(thief.called, "not here yet"), "took a plate on this run" if thief.has_taken else "came with one",
					"away with it" if thief.got_away else "he has it back" if thief.has_given else "neither"])
		var his: SummonKit = run.summon()
		if his.raised > 0:
			print("      army: %d called, %d fell, %d stood before him or the Well, %d mended by a lantern, %d stepped aside" % [
					his.raised, his.lost, his.ranks.many_covered, his.ranks.many_mended, his.ranks.many_ducked])
	if paces:
		print(pace.line())
	if tells_firsts:
		print(firsts.line())
	if manners:
		print(watch.line())
	if screen:
		print(look.line())
	heard_for += cycle.play_time
	if hears:
		physics_frame.disconnect(listen)
	if told:
		for line in lines:
			print(line)
		print("      together: ", run.combos)
		print("      buttons: ", bot.presses)
		print("      with a trade: came ", run.foes.came, ", fell ", run.foes.fell)
		print("      long ticks: ", " ".join(hitches.map(func(one: Dictionary) -> String: return "%d s %d ms" % [one.at, one.ms])))
	if away:
		bot.free()
	paused = false
	run.queue_free()
	await process_frame
	await process_frame
	Engine.time_scale = 1.0
