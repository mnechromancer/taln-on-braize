extends SceneTree
## Plays the lane map (P2-33) with LaneBot as Meteor, one cycle per seed, and
## prints how each went. It reports; it never tunes. Meta state and telemetry
## go beside the other bots' (user://bot_meta.json, user://telemetry_bot/lanes).
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/bots/run_lane_bot.gd -- --seeds=1,2,3 [--limit=<s>] [--rush] [--unhurt] [--away]
## --away: no player at all, Taln off on the high ground.
## --unhurt: nothing hurts Taln, a floor for how fast a careful player can go.

const MAP := "res://scenes/lane_map.tscn"
## On the high ground beside the court, out of everything's way.
const AWAY := Vector3(40.0, 2.0, -20.0)
const BOT_META := "user://bot_meta.json"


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
	var meta: Meta = Meta.state()
	meta.redirect(BOT_META)
	Telemetry.recorder().directory = "user://telemetry_bot/lanes"
	print("seed  outcome     time   waves  outposts  breakers  Well  Returns  levels  casts")
	for run_seed in seeds:
		meta.wipe()
		meta.set_aspect(&"meteor")
		var run: Dictionary = await _one(run_seed, limit, rush, unhurt, away)
		print("%4d  %-10s %5.0f s  %5d  %8d  %8d  %4d  %7d  %6d  %5d" % [run_seed, run.outcome, run.time, run.waves,
				run.outposts, run.breakers, run.well, run.returns, run.levels, run.casts])
	meta.wipe()
	quit()


func _one(run_seed: int, limit: float, rush: bool, unhurt: bool, away: bool) -> Dictionary:
	var cycle: Cycle = Cycle.director()
	cycle.next_seed = run_seed
	var map: LaneMap = (load(MAP) as PackedScene).instantiate()
	root.add_child(map)
	var taln: Taln = map.get_node("Taln")
	var bot := LaneBot.new()
	bot.rush = rush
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
	await (map.get_node("StationGround") as StationGround).ground_changed
	if away:
		taln.global_position = AWAY
		taln.reset_physics_interpolation()
	while cycle.outcome == Cycle.Outcome.NONE and cycle.play_time < limit:
		await physics_frame
	var out: Dictionary = {"outcome": Cycle.Outcome.keys()[cycle.outcome] if cycle.outcome != Cycle.Outcome.NONE else "unfinished",
			"time": cycle.play_time, "waves": map.wave_index, "breakers": map.regions.size() - map.standing_lanes().size(),
			"outposts": _fallen_outposts(map),
			"well": ceili(maxf(map.heart.hp, 0.0)) if is_instance_valid(map.heart) else 0, "returns": cycle.returns,
			"levels": taln.leveling.levels_taken, "casts": bot.kit_casts}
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
