extends SceneTree
## P2-20 (per-Aspect bots on the slice, progression telemetry: the Aspect and
## affinity in the events, tier times, level gaps, the per-Aspect table)
## checks, run headless at a fixed 60 fps. Prints PASS/FAIL per check and
## exits with the number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_20_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const COMMANDER := "res://data/swarm/ash_commander.tres"
const CHECKS_META := "user://checks_meta.json"
const CHECKS_TELEMETRY := "user://checks_telemetry_p2_20"
const RunBot := preload("res://tools/bots/run_bot.gd")
const A := preload("res://tools/telemetry_analysis.gd")
## Seconds of play each Aspect's bot gets.
const BOT_SECONDS := 60.0

var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_analysis()
	print("")
	await _check_telemetry_fields()
	print("")
	await _check_bots()
	await _check_offers_answered()
	await _check_route()
	print("")
	print("MANUAL  run_bot.gd --slice --aspect=all --seeds=1,2,3 end to end, then the report per Aspect; then your playtest of each kit.")
	print("")
	meta.wipe()
	paused = false
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


# --- analysis on synthetic cycles ---------------------------------------------

func _cycle(aspect: String, events: Array, outcome: String = "HELD") -> Dictionary:
	var header: Dictionary = A.FALLBACK.duplicate()
	header.merge({"ev": "cycle_begin", "aspect": aspect}, true)
	var all: Array[Dictionary] = [header]
	for e: Dictionary in events:
		all.append(e)
	var summary: Dictionary = {"ev": "summary", "outcome": outcome, "time": float(events[-1].t) if not events.is_empty() else 0.0}
	all.append(summary)
	return {"path": "synthetic", "events": all, "header": header, "summary": summary, "finished": true}


func _check_analysis() -> void:
	var gaps: Dictionary = A.level_gaps([{"t": 10.0}, {"t": 30.0}, {"t": 70.0}])
	_check("Level gaps: seconds between level-ups from the cycle's start (10, 20, 40: mean 23.3, median 20)",
			gaps.count == 3 and absf(gaps.mean - 70.0 / 3.0) < 0.01 and gaps.median == 20.0, "%s" % gaps)
	var events: Array = [
		{"ev": "region", "t": 0.0, "region": "the_shelf", "tier": 1},
		{"ev": "level", "t": 40.0, "n": 0, "choice": "bulwark", "cost": 54.0},
		{"ev": "siege", "t": 100.0, "region": "the_shelf", "tier": 1},
		{"ev": "breaker_fell", "t": 160.0, "region": "the_shelf", "tier": 1},
		{"ev": "kit_offer", "t": 160.0, "offer": ["palisade", "harrow", "tremor"], "affinity": [true, false, false]},
		{"ev": "kit_take", "t": 162.0, "skill": "palisade", "affinity": true},
		{"ev": "boon_offer", "t": 170.0, "offer": ["standing_stone", "carrier", "long_arc"], "affinity": [true, false, false]},
		{"ev": "boon_take", "t": 171.0, "boon": "carrier", "source": "culture", "affinity": false},
		{"ev": "region", "t": 200.0, "region": "ninefold_descent", "tier": 2},
		{"ev": "level", "t": 240.0, "n": 1, "choice": "bulwark", "cost": 59.0},
	]
	var a: Dictionary = A.analyze(_cycle("earthshaper", events))
	var t1: Dictionary = a.tier_times[0] if not a.tier_times.is_empty() else {}
	_check("analyze: the Aspect, each tier's times (100 s to siege, 60 s siege, 40 s to the next region), offers and takes on and off the Aspect",
			a.aspect == "earthshaper" and a.tier_times.size() == 2 and t1.to_siege == 100.0 and t1.siege == 60.0
			and t1.to_next == 40.0 and a.kit_offered == 3 and a.kit_offered_on == 1 and a.kit_taken_on == 1
			and a.boons_offered == 3 and a.boons_offered_on == 1 and a.boons_taken_off == 1 and a.level_gaps.count == 2,
			"%s; kit %d/%d, taken on %d; bargains %d/%d, off %d" % [a.tier_times, a.kit_offered_on, a.kit_offered,
			a.kit_taken_on, a.boons_offered_on, a.boons_offered, a.boons_taken_off])
	var cycles: Array[Dictionary] = [_cycle("earthshaper", events), _cycle("earthshaper", events, "CLOSED"),
			_cycle("meteor", [{"ev": "region", "t": 0.0, "region": "the_shelf", "tier": 1}, {"ev": "level", "t": 30.0, "n": 0,
			"choice": "heave", "cost": 54.0}])]
	var by: Dictionary = A.aggregate_by_aspect(cycles)
	var es: Dictionary = by.get("earthshaper", {})
	var table: Array[String] = A.aspect_table(by)
	_check("aggregate_by_aspect groups cycles by Aspect: means, kit and bargain takes, tier means, outcomes; the table has a row each",
			by.size() == 2 and es.cycles == 2 and es.mean_levels == 2.0 and es.kit_on == 2 and es.boons_off == 2
			and es.tiers[1].mean_to_siege == 100.0 and es.outcomes == {"HELD": 1, "CLOSED": 1} and table.size() == 3
			and table[1].begins_with("earthshaper") and table[2].begins_with("meteor"), "\n    " + "\n    ".join(table))


# --- the recorder's new fields --------------------------------------------------

func _check_telemetry_fields() -> void:
	var recorder: Telemetry = Telemetry.recorder()
	recorder.enabled = true
	recorder.directory = CHECKS_TELEMETRY
	meta.set_aspect(&"earthshaper")
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	root.add_child(slice)
	(slice.get_node("KitOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("SpawnDirector") as SpawnDirector).paused = true
	await (slice.get_node("StationGround") as StationGround).ground_changed
	var path: String = recorder.path
	var offers: Array = []
	slice.kit_offered.connect(func(o: Array[SkillDef]) -> void: offers.append(o))
	slice.fell_breaker()
	await _ticks(2)
	if not offers.is_empty():
		slice.take_kit(offers[0][0])
	var boons: Boons = slice.get_node("Boons")
	var boon_offer: Array[BoonDef] = boons.offer()
	if not boon_offer.is_empty():
		boons.take(boon_offer[0])
	await _ticks(2)
	paused = false
	slice.queue_free()
	await _frames(2)
	recorder.enabled = false
	var c: Dictionary = A.read(path)
	var by_ev: Dictionary = {}
	for e: Dictionary in c.events:
		by_ev[e.ev] = e
	var ko: Dictionary = by_ev.get("kit_offer", {})
	var kt: Dictionary = by_ev.get("kit_take", {})
	var bo: Dictionary = by_ev.get("boon_offer", {})
	var bt: Dictionary = by_ev.get("boon_take", {})
	_check("cycle_begin carries the Aspect; kit and bargain offers carry each item's affinity, takes carry theirs",
			c.header.get("aspect", "") == "earthshaper" and (ko.get("affinity", []) as Array).size() == (ko.get("offer", []) as Array).size()
			and ko.get("offer", []).size() == 3 and kt.has("affinity") and (bo.get("affinity", []) as Array).size() == 3
			and bt.has("affinity"), "aspect '%s', kit %s, take %s, bargains %s, take %s" % [c.header.get("aspect", ""),
			ko.get("affinity", []), kt.get("affinity", "-"), bo.get("affinity", []), bt.get("affinity", "-")])
	var a: Dictionary = A.analyze(c)
	_check("analyze reads them back: the Aspect, the Tier I times, the affinity counts", a.aspect == "earthshaper"
			and not a.tier_times.is_empty() and a.tier_times[0].tier == 1 and a.kit_offered == 3
			and a.kit_taken_on + a.kit_taken_off == 1 and a.boons_taken_on + a.boons_taken_off == 1,
			"%s; kit taken %d/%d" % [a.tier_times, a.kit_taken_on, a.kit_taken_off])
	for name in DirAccess.get_files_at(CHECKS_TELEMETRY):
		DirAccess.remove_absolute(CHECKS_TELEMETRY.path_join(name))


# --- the bots -----------------------------------------------------------------

func _check_bots() -> void:
	for aspect: StringName in RunBot.ASPECTS:
		meta.wipe()
		meta.set_aspect(aspect)
		var evidence: Dictionary = {"structures": 0, "launches": 0, "lunges": 0, "infected": 0}
		var setup := func(slice: BraizeSlice, _bot: SliceBot) -> void:
			var taln: Taln = slice.get_node("Taln")
			var swarm: SwarmServer = slice.get_node("SwarmServer")
			(slice.get_node("Structures") as Structures).raised.connect(func(_s: Structure) -> void: evidence.structures += 1)
			taln.launched_by.connect(func(_v: Vector3) -> void: evidence.launches += 1)
			var lunge: SurgeBehavior = taln.loadout.get_behavior(&"lunge") as SurgeBehavior
			if lunge:
				lunge.cast.connect(func(_d: Vector3, _h: int, _t: bool, _e: Toauma.Effect) -> void: evidence.lunges += 1)
				# A commander close by, for the lock and the hunt.
				swarm.spawn(load(COMMANDER), taln.global_position + Vector3(9.0, 0.0, 0.0), 1.0, 1.0)
			var peak := func() -> void: evidence.infected = maxi(evidence.infected, swarm.get_infected_count())
			var tree: SceneTree = slice.get_tree()
			tree.physics_frame.connect(peak)
			slice.tree_exiting.connect(func() -> void: tree.physics_frame.disconnect(peak), CONNECT_ONE_SHOT)
		var run: Dictionary = await RunBot.run_slice_one(self, 7, aspect, BOT_SECONDS, setup)
		var ok: bool = run.play_seconds >= BOT_SECONDS - 0.1 or run.outcome != "unfinished"
		var label: String = "the default bot (Settle)"
		match aspect:
			&"earthshaper":
				ok = ok and evidence.structures >= 1
				label = "raises structures at its cursor"
			&"meteor":
				ok = ok and evidence.launches >= 1
				label = "Heaves itself into the pack"
			&"doomhunter_shade", &"doomhunter_bastion":
				ok = ok and evidence.lunges >= 1
				label = "locks the commander and Lunges at it"
			&"plaguebringer":
				ok = ok and evidence.infected >= 1
				label = "spreads the culture"
			_:
				ok = ok and run.casts >= 1
		_check("%s's bot plays %.0f s of the slice and %s" % [aspect, BOT_SECONDS, label], ok,
				"%s after %.0f s, evidence %s, %d kit casts, %d Settles" % [run.outcome, run.play_seconds, evidence,
				run.kit_casts, run.casts])


func _check_offers_answered() -> void:
	meta.wipe()
	meta.set_aspect(&"unaspected")
	var seen: Dictionary = {"slots_before": 0, "slots_after": 0, "boons": 0}
	var setup := func(slice: BraizeSlice, _bot: SliceBot) -> void:
		var taln: Taln = slice.get_node("Taln")
		var swarm: SwarmServer = slice.get_node("SwarmServer")
		(slice.get_node("SpawnDirector") as SpawnDirector).paused = true
		seen.slots_before = taln.loadout.slots.size()
		slice.fell_breaker()
		for i in 90:
			await slice.get_tree().process_frame
		seen.slots_after = taln.loadout.slots.size()
		var slot: int = swarm.spawn(load(COMMANDER), taln.global_position + Vector3(20.0, 0.0, 0.0), 1.0, 1.0)
		await slice.get_tree().physics_frame
		swarm.apply_damage_in_radius(swarm.get_enemy_position(slot), 0.5, 99999.0, Damage.Type.KINETIC)
		for i in 90:
			await slice.get_tree().process_frame
		seen.boons = (slice.get_node("Boons") as Boons).owned.size()
	var run: Dictionary = await RunBot.run_slice_one(self, 3, &"unaspected", 5.0, setup)
	_check("The bot takes the breaker drop's first skill and a commander's first bargain, and play goes on",
			seen.slots_after == seen.slots_before + 1 and seen.boons == 1 and run.kit_takes == 1 and run.boon_takes == 1,
			"slots %d → %d, bargains %d, takes %d / %d" % [seen.slots_before, seen.slots_after, seen.boons, run.kit_takes,
			run.boon_takes])


func _check_route() -> void:
	meta.wipe()
	meta.set_aspect(&"unaspected")
	var reached: Array[float] = [-1.0]
	var setup := func(slice: BraizeSlice, _bot: SliceBot) -> void:
		(slice.get_node("SpawnDirector") as SpawnDirector).paused = true
		slice.siege_began.connect(func(_r: Region) -> void:
			if reached[0] < 0.0:
				reached[0] = Cycle.director().play_time)
	await RunBot.run_slice_one(self, 5, &"unaspected", 120.0, setup)
	_check("With the spawner paused, the bot walks to the Tier I breaker site and starts its siege within 120 s",
			reached[0] >= 0.0 and reached[0] < 120.0, "siege at %.1f s" % reached[0])
