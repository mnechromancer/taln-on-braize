extends SceneTree
## Plays the lane map (P2-33) with LaneBot as Meteor, one cycle per seed, and
## prints how each went. It reports; it never tunes. Meta state and telemetry
## go beside the other bots' (user://bot_meta.json, user://telemetry_bot/lanes).
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/bots/run_lane_bot.gd -- --seeds=1,2,3 [--limit=<s>] [--rush] [--unhurt] [--away] [--build=all|tower,wall,mend] [--given=all|tower,wall,mend] [--crowd=<x>] [--set=<lane|setup|walker|runner|slinger|brute|bot>.<key>=<value>]
## --crowd: every wave x times as big, to see where a run tips over.
## --set: a what-if for this run only: a number of lane_tuning.tres,
## setup_tuning.tres or an enemy, or one of the bot's own habits. Nothing is saved.
## --build: it raises and mends setups of those kinds.
## --given: setups of those kinds stand at level 2 from the start, unearned,
## to see what they are worth apart from the time building takes.
## --away: no player at all, Taln off on the high ground.
## --unhurt: nothing hurts Taln, a floor for how fast a careful player can go.

const MAP := "res://scenes/lane_map.tscn"
## On the high ground beside the court, out of everything's way.
const AWAY := Vector3(40.0, 2.0, -20.0)
const BUILDS := {"tower": SetupSpot.Kind.TOWER, "wall": SetupSpot.Kind.WALL, "mend": SetupSpot.Kind.MEND}
const BOT_META := "user://bot_meta.json"
const TUNING := {"lane": "res://data/tuning/lane_tuning.tres", "setup": "res://data/tuning/setup_tuning.tres",
		"walker": "res://data/swarm/ash_walker.tres", "runner": "res://data/swarm/runner.tres",
		"slinger": "res://data/swarm/slinger.tres", "brute": "res://data/swarm/brute.tres"}

## Held here so what --crowd and --set change outlasts the call that changes it.
var tuning: LaneTuning
var held: Array[Resource] = []
## Kinds of setup that stand from the start.
var given: Array[int] = []
## The bot's habits as --set asks for them.
var habits: Dictionary[StringName, Variant] = {}


func _init() -> void:
	_run()


func _run() -> void:
	for i in 2:
		await process_frame
	var seeds: Array[int] = [1, 2, 3]
	var limit: float = 1500.0
	var rush: bool = false
	var unhurt: bool = false
	var away: bool = false
	var builds: Array[int] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds.clear()
			for part: String in arg.trim_prefix("--seeds=").split(","):
				seeds.append(int(part))
		elif arg.begins_with("--limit="):
			limit = float(arg.trim_prefix("--limit="))
		elif arg == "--rush":
			rush = true
		elif arg == "--unhurt":
			unhurt = true
		elif arg == "--away":
			away = true
		elif arg.begins_with("--crowd="):
			_crowd(float(arg.trim_prefix("--crowd=")))
		elif arg.begins_with("--set="):
			_set_number(arg.trim_prefix("--set="))
		elif arg.begins_with("--build="):
			builds = _kinds(arg.trim_prefix("--build="))
		elif arg.begins_with("--given="):
			given = _kinds(arg.trim_prefix("--given="))
	var meta: Meta = Meta.state()
	meta.redirect(BOT_META)
	Telemetry.recorder().directory = "user://telemetry_bot/lanes"
	print("seed  outcome     time   waves  outposts  breakers  Well  Returns  levels  casts  raised")
	for run_seed in seeds:
		meta.wipe()
		meta.set_aspect(&"meteor")
		var run: Dictionary = await _one(run_seed, limit, rush, unhurt, away, builds)
		print("%4d  %-10s %5.0f s  %5d  %8d  %8d  %4d  %7d  %6d  %5d  %6d" % [run_seed, run.outcome, run.time, run.waves,
				run.outposts, run.breakers, run.well, run.returns, run.levels, run.casts, run.raised])
	meta.wipe()
	quit()


func _kinds(names: String) -> Array[int]:
	var kinds: Array[int] = []
	for kind: String in BUILDS:
		if names == "all" or kind in names.split(","):
			kinds.append(BUILDS[kind])
	return kinds


## what is <lane|setup|bot>.<key>=<value>, the value written as GDScript would.
func _set_number(what: String) -> void:
	var owner_name: String = what.get_slice(".", 0)
	var key: String = what.trim_prefix(owner_name + ".").get_slice("=", 0)
	var value: Variant = str_to_var(what.get_slice("=", 1))
	if owner_name == "bot":
		habits[key] = value
		return
	var resource: Resource = load(TUNING[owner_name])
	if not key in resource:
		push_error("No number named %s in %s." % [key, TUNING[owner_name]])
		return
	var now: Variant = resource.get(key)
	if now is Array:
		var typed: Array = (now as Array).duplicate()
		typed.assign(value)
		value = typed
	resource.set(key, value)
	held.append(resource)


func _crowd(times: float) -> void:
	tuning = load("res://data/tuning/lane_tuning.tres")
	tuning.wave_size = roundi(tuning.wave_size * times)
	tuning.wave_growth *= times
	var plan: Array[Dictionary] = []
	for wave: Dictionary in tuning.wave_plan:
		var scaled: Dictionary = {}
		for id: StringName in wave:
			scaled[id] = maxi(roundi(wave[id] * times), 1)
		plan.append(scaled)
	tuning.wave_plan = plan


func _one(run_seed: int, limit: float, rush: bool, unhurt: bool, away: bool, builds: Array[int]) -> Dictionary:
	var cycle: Cycle = Cycle.director()
	cycle.next_seed = run_seed
	var map: LaneMap = (load(MAP) as PackedScene).instantiate()
	root.add_child(map)
	var taln: Taln = map.get_node("Taln")
	var bot := LaneBot.new()
	bot.rush = rush
	bot.builds = builds
	for habit in habits:
		bot.set(habit, habits[habit])
	bot.slice = map
	bot.taln = taln
	bot.swarm = map.get_node("SwarmServer")
	bot.ground = map.get_node("StationGround")
	bot.camera_rig = map.get_node("CameraRig")
	bot.menu = map.get_node("LevelUpMenu")
	bot.well = map.get_node("Well")
	bot.catalysis = map.get_node("Catalysis")
	bot.sequence = map.get_node("ReturnSequence")
	bot.kit_menu = map.get_node("KitOfferMenu")
	bot.boon_menu = map.get_node("BoonOfferMenu")
	if not away:
		map.add_child(bot)
	if unhurt:
		taln.health.set_invulnerable(&"bot", true)
	var raised: Array[int] = [0]
	for spot in map.spots:
		spot.raised.connect(func(_spot: SetupSpot) -> void: raised[0] += 1)
	await (map.get_node("StationGround") as StationGround).ground_changed
	for spot in map.spots:
		if spot.kind in given:
			for i in 2:
				spot._raise(i + 1)
	if away:
		taln.global_position = AWAY
		taln.reset_physics_interpolation()
	while cycle.outcome == Cycle.Outcome.NONE and cycle.play_time < limit:
		await physics_frame
	var out: Dictionary = {"outcome": Cycle.Outcome.keys()[cycle.outcome] if cycle.outcome != Cycle.Outcome.NONE else "unfinished",
			"time": cycle.play_time, "waves": map.wave_index, "breakers": map.regions.size() - map.standing_lanes().size(),
			"outposts": _fallen_outposts(map),
			"well": ceili(maxf(map.heart.hp, 0.0)) if is_instance_valid(map.heart) else 0, "returns": cycle.returns,
			"levels": taln.leveling.levels_taken, "casts": bot.kit_casts, "raised": raised[0]}
	if away:
		bot.free()
	paused = false
	Engine.time_scale = 1.0
	map.queue_free()
	await physics_frame
	return out


func _fallen_outposts(map: LaneMap) -> int:
	var fallen: int = 0
	for lane in map.regions:
		for outpost: LaneOutpost in map.outposts[lane]:
			fallen += 0 if outpost.is_standing() else 1
	return fallen
