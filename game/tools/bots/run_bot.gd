extends SceneTree
## Headless runs with KiteBot playing. Meta state goes to
## user://bot_meta.json, never the player's file. Reports only; tunes nothing.
##
## Station mode (default, P2-05/P2-06): one full station (nine waves) at
## station_index 0 per seed; prints income by source, spending, level-ups and
## their times, kills and kill rate, Agony fills, and the spec §2.4 station 1
## targets beside them.
## Cycle mode (--cycle, P2-08): full stand-in cycles until Held or Closed;
## TelemetryRecorder writes each cycle's file for tools/telemetry_report.gd.
## Each seed is the cycle's seed (the CycleDirector seeds every stream from it).
## Slice mode (--slice, P2-20): full cycles on the Braize slice, one per seed
## per Aspect (--aspect=<id> or all), each played by that Aspect's bot
## (SliceBot and its subclasses); telemetry goes to <dir>/<aspect>
## (default user://telemetry_bot/<aspect>), and the runner prints the
## per-Aspect table across the files it wrote. --limit=<s> caps each cycle's
## play time (default CYCLE_LIMIT_SECONDS). --cycles=<n> (P2-24) plays n
## cycles in a row per seed, keeping MetaState between them (wiped per seed);
## after each, MetaPolicy spends the banked Agony on the between-run screen
## (gates, then caps), and the runner prints the table by cycle index.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/bots/run_bot.gd -- --seeds=1,2,3 [--cycle] [--level-first] [--telemetry-dir=user://telemetry_gate]
##      ... -- --slice --aspect=all --seeds=1,2,3 [--limit=1800] [--cycles=5]

const STATION := "res://scenes/graybox_station.tscn"
const SLICE := "res://scenes/braize_slice.tscn"
## The Aspects --aspect=all plays, in order.
const ASPECTS: Array[StringName] = [&"earthshaper", &"meteor", &"doomhunter_shade", &"doomhunter_bastion",
		&"plaguebringer", &"unaspected"]
const ANALYSIS := preload("res://tools/telemetry_analysis.gd")
const MetaPolicy := preload("res://tools/bots/meta_policy.gd")
## Spec §2.4, station 1: gross income, net for leveling, levels; kill rate (§2.4 note).
const TARGET_GROSS := 1450.0
const TARGET_NET := 940.0
const TARGET_LEVELS := 10.0
const TARGET_KILLS_PER_MIN := 100.0
## Spec §3.2: one fill per ~3 min for a median player; ~3 per full station
## (waves, rooms, breaker) and ~9 per cycle. A waves-only run is shorter.
const FILL_SECONDS := 180.0
const TARGET_FILLS_PER_STATION := 3.0
## Cycle mode gives up on a cycle after this much play (it should end well before).
const CYCLE_LIMIT_SECONDS := 3600.0

var seeds: Array[int] = [1, 2, 3]
## --level-first: the bot variant that won't cast Settle below the next level cost.
var level_first: bool = false
## --cycle: full cycles instead of one station.
var cycle_mode: bool = false
## --telemetry-dir: where cycle files go (default user://telemetry_bot).
var telemetry_dir: String = ""
## --slice: Braize slice cycles per Aspect; --aspect: one id or all; --limit: seconds per cycle.
var slice_mode: bool = false
var aspects: Array[StringName] = []
var limit_seconds: float = CYCLE_LIMIT_SECONDS
## --cycles: slice cycles in a row per seed, meta kept between them (P2-24).
var cycles_per_seed: int = 1
## --collect: the slice bots walk to motes (P2-32). Off by default: the
## first measurements had it dying more for little more income.
static var collect: bool = false


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds.clear()
			for part in arg.trim_prefix("--seeds=").split(","):
				seeds.append(int(part))
		elif arg == "--level-first":
			level_first = true
		elif arg == "--cycle":
			cycle_mode = true
		elif arg.begins_with("--telemetry-dir="):
			telemetry_dir = arg.trim_prefix("--telemetry-dir=")
		elif arg == "--slice":
			slice_mode = true
		elif arg.begins_with("--aspect="):
			var id: String = arg.trim_prefix("--aspect=")
			aspects.assign(ASPECTS if id == "all" else [StringName(id)])
		elif arg.begins_with("--limit="):
			limit_seconds = float(arg.trim_prefix("--limit="))
		elif arg == "--collect":
			collect = true
		elif arg.begins_with("--cycles="):
			cycles_per_seed = maxi(int(arg.trim_prefix("--cycles=")), 1)
	if aspects.is_empty():
		aspects.assign(ASPECTS)
	if slice_mode:
		_run_slice()
	else:
		_run()


## Slice mode: every seed for every Aspect, then the per-Aspect table.
func _run_slice() -> void:
	await physics_frame
	Meta.state().redirect("user://bot_meta.json")
	var base: String = telemetry_dir if telemetry_dir != "" else "user://telemetry_bot"
	var files: Array[String] = []
	var runs: Array[Dictionary] = []
	var entries: Array[Dictionary] = []
	var meta_events: Array[Dictionary] = []
	var policy := MetaPolicy.new()
	for aspect in aspects:
		var dir: String = base.path_join(String(aspect))
		Telemetry.recorder().directory = dir
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(Telemetry.META_FILE)))
		var def: AspectDef = null
		for a: AspectDef in Cycle.director().tuning.aspects:
			if a.id == aspect:
				def = a
		for seed in seeds:
			Meta.state().wipe()
			Meta.state().set_aspect(aspect)
			for c in cycles_per_seed:
				# One cycle per seed keeps the seed; a run of cycles numbers them seed*100 + 1, 2, ...
				var cycle_seed: int = seed if cycles_per_seed == 1 else seed * 100 + c + 1
				var spent: Dictionary = {}
				var after := func(slice: BraizeSlice) -> void:
					if cycles_per_seed > 1 and def:
						spent.merge(policy.act(slice.get_node("BetweenRunScreen"), def))
				var run: Dictionary = await run_slice_one(self, cycle_seed, aspect, limit_seconds, Callable(), after)
				run["index"] = c + 1
				runs.append(run)
				if run.telemetry != "":
					files.append(run.telemetry)
					entries.append({"index": c + 1, "cycle": ANALYSIS.read(run.telemetry)})
				print("%s seed %d%s: %s after %d:%02d; tier %d; %d presses, %d kit takes, %d bargains, %d Returns, %d kit casts%s"
						% [aspect, seed, " cycle %d" % (c + 1) if cycles_per_seed > 1 else "", run.outcome,
						int(run.play_seconds) / 60, int(run.play_seconds) % 60, run.tier, run.levels, run.kit_takes,
						run.boon_takes, run.returns, run.kit_casts,
						"; then caps +%d, gates %s, %d Agony left" % [spent.get("caps", 0), spent.get("gates", []),
						Meta.state().banked_agony] if cycles_per_seed > 1 else ""])
		var meta_path: String = dir.path_join(Telemetry.META_FILE)
		if FileAccess.file_exists(meta_path):
			for e in ANALYSIS.read_meta(meta_path):
				e["aspect"] = String(aspect)
				meta_events.append(e)
	var cycles: Array[Dictionary] = []
	for path in files:
		cycles.append(ANALYSIS.read(path))
	print("")
	print("By Aspect (%d cycles; telemetry under %s):" % [cycles.size(), ProjectSettings.globalize_path(base)])
	var by_aspect: Dictionary = ANALYSIS.aggregate_by_aspect(cycles)
	for line in ANALYSIS.aspect_table(by_aspect) + [""] + ANALYSIS.pace_table(by_aspect) + [""] + ANALYSIS.break_table(by_aspect):
		print(line)
	if cycles_per_seed > 1:
		print("")
		print("By cycle index (meta kept across each seed's cycles):")
		for line in ANALYSIS.cycle_index_table(ANALYSIS.aggregate_by_cycle_index(entries, meta_events)):
			print(line)
	quit()


## One slice cycle as aspect, played by its bot until the cycle ends or
## limit seconds of play pass. Static so the P2-20 checks can run a bot too.
## after (P2-24) is called with the slice once the cycle is over, before it's freed.
static func run_slice_one(tree: SceneTree, seed: int, aspect: StringName, limit: float,
		setup: Callable = Callable(), after: Callable = Callable()) -> Dictionary:
	var cycle: Cycle = Cycle.director()
	cycle.next_seed = seed
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	tree.root.add_child(slice)
	var taln: Taln = slice.get_node("Taln")
	var bot: SliceBot = make_bot(aspect)
	bot.slice = slice
	bot.taln = taln
	bot.swarm = slice.get_node("SwarmServer")
	bot.ground = slice.get_node("StationGround")
	bot.camera_rig = slice.get_node("CameraRig")
	bot.menu = slice.get_node("LevelUpMenu")
	bot.well = slice.get_node("Well")
	bot.catalysis = slice.get_node("Catalysis")
	bot.sequence = slice.get_node("ReturnSequence")
	bot.kit_menu = slice.get_node("KitOfferMenu")
	bot.boon_menu = slice.get_node("BoonOfferMenu")
	bot.awareness = slice.get_node("Awareness")
	bot.motes = slice.get_node("MoteServer")
	bot.collects = collect
	slice.add_child(bot)
	await (slice.get_node("StationGround") as StationGround).ground_changed
	var telemetry: String = Telemetry.recorder().path if Telemetry.recorder().enabled else ""
	if setup.is_valid():
		await setup.call(slice, bot)
	var done: Array[bool] = [false]
	var outcome: Array[String] = ["unfinished"]
	var on_end := func(o: Cycle.Outcome, _s: Dictionary) -> void:
		done[0] = true
		outcome[0] = Cycle.Outcome.keys()[o]
	cycle.cycle_ended.connect(on_end, CONNECT_ONE_SHOT)
	while not done[0] and cycle.play_time < limit:
		await tree.physics_frame
	if cycle.cycle_ended.is_connected(on_end):
		cycle.cycle_ended.disconnect(on_end)
	var run: Dictionary = {"seed": seed, "aspect": aspect, "outcome": outcome[0], "play_seconds": cycle.play_time,
			"tier": slice.current.tier if slice.current else 0, "levels": taln.leveling.levels_taken,
			"kit_takes": bot.kit_takes, "boon_takes": bot.boon_takes, "returns": cycle.returns, "kit_casts": bot.kit_casts,
			"casts": bot.casts, "telemetry": telemetry}
	if after.is_valid():
		await after.call(slice)
	tree.paused = false
	slice.queue_free()
	await tree.physics_frame
	return run


## The bot that plays aspect.
static func make_bot(aspect: StringName) -> SliceBot:
	match aspect:
		&"earthshaper":
			return EarthshaperBot.new()
		&"meteor":
			return MeteorBot.new()
		&"doomhunter_shade", &"doomhunter_bastion":
			var bot := DoomhunterBot.new()
			bot.stealth = aspect == &"doomhunter_shade"
			return bot
		&"plaguebringer":
			return PlaguebringerBot.new()
	return SliceBot.new()


func _run() -> void:
	await physics_frame
	Meta.state().redirect("user://bot_meta.json")
	# The bot kites with Stroke + Settle: the gate build's kit (P2-11 gave Earthshaper its own).
	Cycle.director().tuning.default_aspect = load("res://data/aspects/gate_build.tres")
	# Bot files stay out of the playtest folder (the report's default).
	Telemetry.recorder().directory = telemetry_dir if telemetry_dir != "" else "user://telemetry_bot"
	var runs: Array[Dictionary] = []
	for seed in seeds:
		# Every seed starts from a first-ever meta state, so seeds compare.
		Meta.state().wipe()
		runs.append(await _run_one(seed))
	if cycle_mode:
		_report_cycles(runs)
	else:
		_report(runs)
	quit()


func _run_one(seed: int) -> Dictionary:
	var cycle: Cycle = Cycle.director()
	cycle.next_seed = seed
	var station: GrayboxStation = (load(STATION) as PackedScene).instantiate()
	root.add_child(station)
	var taln: Taln = station.get_node("Taln")
	var spawner: SpawnDirector = station.get_node("SpawnDirector")
	var swarm: SwarmServer = station.get_node("SwarmServer")
	spawner.paused = true
	var bot := KiteBot.new()
	bot.taln = taln
	bot.swarm = swarm
	bot.ground = station.get_node("StationGround")
	bot.camera_rig = station.get_node("CameraRig")
	bot.menu = station.get_node("LevelUpMenu")
	bot.well = station.get_node("Well")
	bot.catalysis = station.get_node("Catalysis")
	bot.sequence = station.get_node("ReturnSequence")
	bot.level_first = level_first
	station.add_child(bot)
	await (station.get_node("StationGround") as StationGround).ground_changed

	var levels: Array = []
	var clock: Array[float] = [0.0]
	taln.leveling.leveled.connect(func(n: int, skill: SkillDef, cost: float) -> void:
		levels.append([clock[0], n, skill.id if skill else &"consolidate", cost]))
	var done: Array[bool] = [false]
	var outcome: Array[String] = ["unfinished"]
	cycle.cycle_ended.connect(func(o: Cycle.Outcome, _s: Dictionary) -> void:
		done[0] = true
		outcome[0] = Cycle.Outcome.keys()[o], CONNECT_ONE_SHOT)
	if not cycle_mode:
		spawner.waves_done.connect(func() -> void: done[0] = true, CONNECT_ONE_SHOT)
	spawner.paused = false
	while not done[0] and cycle.play_time < CYCLE_LIMIT_SECONDS:
		await physics_frame
		clock[0] = cycle.play_time
	spawner.paused = true
	var run: Dictionary = {
		"seed": seed,
		"seconds": spawner.tuning.wave_length * spawner.tuning.waves if not cycle_mode else cycle.play_time,
		"play_seconds": cycle.play_time,
		"outcome": outcome[0],
		"kills": station.kills,
		"income": taln.investiture.income_by_source.duplicate(),
		"spent": taln.investiture.spent_by_reason.duplicate(),
		"held": taln.investiture.current,
		"levels": levels,
		"returns": cycle.returns,
		"motes_lost": station.motes_lost,
		"strain": taln.toauma.strain,
		"fills": (station.get_node("Catalysis") as Catalysis).history.map(func(h: Dictionary) -> String: return h.choice),
		"agony": taln.agony.gained_by_source.duplicate(),
		"station_reached": station.station_index() + 1,
		"bot": {"casts": bot.casts, "draws": bot.draws, "invests": bot.invests, "pool_s": bot.pool_seconds},
	}
	paused = false
	station.queue_free()
	await physics_frame
	return run


func _report_cycles(runs: Array[Dictionary]) -> void:
	print("")
	print("Economy bot%s: full stand-in cycles, %d seed(s)" % [" (level-first variant)" if level_first else "", runs.size()])
	for run in runs:
		var gross: float = 0.0
		for source: StringName in run.income:
			gross += run.income[source]
		print("seed %d: %s at station %d after %d:%02d; %d Returns, %d level-ups, %d fills (%s), %d kills, income %.0f"
				% [run.seed, run.outcome, run.station_reached, int(run.play_seconds) / 60, int(run.play_seconds) % 60,
				run.returns, run.levels.size(), run.fills.size(), ", ".join(run.fills), run.kills, gross])
	print("Telemetry files are in %s; tools/telemetry_report.gd reads them." % ProjectSettings.globalize_path(
			Telemetry.recorder().directory))


func _report(runs: Array[Dictionary]) -> void:
	print("")
	print("Economy bot%s: station 1 (v = 1), nine waves, %d seed(s)" % [" (level-first variant)" if level_first else "",
			runs.size()])
	var sources: Array[StringName] = [&"kill", &"elite", &"ambient", &"pool", &"draw"]
	var totals: Dictionary = {"gross": 0.0, "levels": 0.0, "kills_pm": 0.0, "level_spend": 0.0, "surge": 0.0, "fills": 0.0}
	for run in runs:
		var income: Dictionary = run.income
		var gross: float = 0.0
		for s in sources:
			gross += income.get(s, 0.0)
		var minutes: float = run.seconds / 60.0
		var spent: Dictionary = run.spent
		print("")
		print("seed %d: %d kills (%.0f/min), %d level-ups, %d Returns, Strain %.2f at the end" % [run.seed,
				run.kills, run.kills / minutes, run.levels.size(), run.returns, run.strain])
		var parts: Array[String] = []
		for s in sources:
			parts.append("%s %.0f" % [s, income.get(s, 0.0)])
		print("  income %.0f gross: %s" % [gross, ", ".join(parts)])
		print("  spent: levels %.0f, Surges %.0f; held at the end %.0f; motes lost %.0f" % [spent.get(&"level", 0.0),
				spent.get(&"surge", 0.0), run.held, run.motes_lost])
		var times: Array[String] = []
		for level: Array in run.levels:
			times.append("%.0fs:%s" % [level[0], String(level[2]).left(6)])
		print("  level-ups at %s" % ", ".join(times))
		print("  bot: %d Settles, %d Draws, %.0f s standing in pools" % [run.bot.casts, run.bot.draws, run.bot.pool_s])
		var agony_parts: Array[String] = []
		for source: StringName in run.agony:
			agony_parts.append("%s %.0f" % [source, run.agony[source]])
		print("  Agony fills %d: %s; Agony gained by source: %s" % [run.fills.size(), ", ".join(run.fills),
				", ".join(agony_parts)])
		totals.fills += run.fills.size()
		totals.gross += gross
		totals.levels += run.levels.size()
		totals.kills_pm += run.kills / minutes
		totals.level_spend += spent.get(&"level", 0.0)
		totals.surge += spent.get(&"surge", 0.0)
	var n: float = runs.size()
	print("")
	print("Mean over %d seed(s) vs spec §2.4 station 1:" % runs.size())
	print("  gross income  %.0f vs ~%.0f  (%+.0f%%)" % [totals.gross / n, TARGET_GROSS, _pct(totals.gross / n, TARGET_GROSS)])
	print("  spent on levels %.0f vs ~%.0f net for leveling  (%+.0f%%)" % [totals.level_spend / n, TARGET_NET,
			_pct(totals.level_spend / n, TARGET_NET)])
	print("  level-ups     %.1f vs ~%.0f  (%+.0f%%)" % [totals.levels / n, TARGET_LEVELS, _pct(totals.levels / n, TARGET_LEVELS)])
	print("  kill rate     %.0f/min vs ~%.0f/min  (%+.0f%%)" % [totals.kills_pm / n, TARGET_KILLS_PER_MIN,
			_pct(totals.kills_pm / n, TARGET_KILLS_PER_MIN)])
	var paced: float = runs[0].seconds / FILL_SECONDS
	print("  Agony fills   %.1f vs ~%.0f per full station (%+.0f%%), or %.2f at one per ~3 min over these %.0f s of waves (%+.0f%%)"
			% [totals.fills / n, TARGET_FILLS_PER_STATION, _pct(totals.fills / n, TARGET_FILLS_PER_STATION), paced,
			runs[0].seconds, _pct(totals.fills / n, paced)])
	print("  Surge share of spending %.0f%% (spec assumes ~35%% of income on Surges)" % (100.0 * totals.surge
			/ maxf(totals.surge + totals.level_spend, 1.0)))
	var file := FileAccess.open("user://bot_report.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(runs, "\t"))
	print("  runs saved to %s" % ProjectSettings.globalize_path("user://bot_report.json"))


func _pct(value: float, target: float) -> float:
	return 100.0 * (value - target) / target
