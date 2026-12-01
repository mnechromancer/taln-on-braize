extends SceneTree
## P2-21 (pace telemetry: Invest presses split into level-ups and
## Consolidates, presses per region, spending by reason, mote value lost,
## commander income apart, each Return's region; the pace table) checks, run
## headless at a fixed 60 fps. Prints PASS/FAIL per check and exits with the
## number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_21_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const COMMANDER := "res://data/swarm/ash_commander.tres"
const CHECKS_META := "user://checks_meta.json"
const CHECKS_TELEMETRY := "user://checks_telemetry_p2_21"
const A := preload("res://tools/telemetry_analysis.gd")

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
	_check_split()
	_check_pace_table()
	print("")
	await _check_recorder()
	print("")
	print("MANUAL  run_bot.gd --slice --aspect=all --seeds=1,2,3 for the baseline pace table.")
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

func _cycle(aspect: String, events: Array) -> Dictionary:
	var header: Dictionary = A.FALLBACK.duplicate()
	header.merge({"ev": "cycle_begin", "aspect": aspect}, true)
	var all: Array[Dictionary] = [header]
	for e: Dictionary in events:
		all.append(e)
	var summary: Dictionary = {"ev": "summary", "outcome": "CLOSED", "time": float(events[-1].t)}
	all.append(summary)
	return {"path": "synthetic", "events": all, "header": header, "summary": summary, "finished": true}


## Tier I: two level-ups and a Consolidate; Tier II: one Consolidate.
func _events() -> Array:
	return [
		{"ev": "region", "t": 0.0, "region": "the_shelf", "tier": 1, "station": 0},
		{"ev": "income", "t": 1.0, "by": {"kill": 10.0, "commander": 27.0}, "lost": 4.0, "station": 0},
		{"ev": "spend", "t": 5.0, "amount": 25.0, "reason": "surge"},
		{"ev": "level", "t": 10.0, "n": 0, "choice": "bulwark", "cost": 54.0, "station": 0},
		{"ev": "spend", "t": 10.0, "amount": 54.0, "reason": "level"},
		{"ev": "level", "t": 20.0, "n": 1, "choice": "sentinel", "cost": 59.0, "station": 0},
		{"ev": "level", "t": 30.0, "n": 2, "choice": "consolidate", "cost": 65.0, "station": 0},
		{"ev": "return", "t": 40.0, "n": 1, "closing": false, "station": 0, "region": "the_shelf", "into": 40.0},
		{"ev": "reform", "t": 45.0},
		{"ev": "station", "t": 60.0, "index": 1},
		{"ev": "region", "t": 60.0, "region": "ninefold_descent", "tier": 2, "station": 1},
		{"ev": "income", "t": 61.0, "by": {"kill": 5.0}, "lost": 2.0, "station": 1},
		{"ev": "level", "t": 70.0, "n": 3, "choice": "consolidate", "cost": 72.0, "station": 1},
	]


func _check_split() -> void:
	var a: Dictionary = A.analyze(_cycle("earthshaper", _events()))
	_check("analyze splits Invest presses: 2 level-ups and 2 Consolidates; per station 3 and 1 presses, 1 and 1 Consolidates",
			a.real_levels == 2 and a.consolidates == 2 and a.levels.size() == 4 and a.stations[0].levels == 3
			and a.stations[1].levels == 1 and a.stations[0].consolidates == 1 and a.stations[1].consolidates == 1,
			"real %d, consolidates %d, stations %d/%d" % [a.real_levels, a.consolidates, a.stations[0].levels, a.stations[1].levels])
	_check("analyze sums spending by reason, mote value lost (6, per station 4 and 2), commander income apart, and Returns by region",
			a.spent == {"surge": 25.0, "level": 54.0} and a.lost == 6.0 and a.stations[0].lost == 4.0
			and a.stations[1].lost == 2.0 and a.stations[0].income.get("commander", 0.0) == 27.0
			and a.stations[0].gross == 37.0 and a.returns.size() == 1 and a.returns[0].region == "the_shelf"
			and a.returns[0].into == 40.0, "spent %s, lost %.0f, income %s, returns %s" % [a.spent, a.lost,
			a.stations[0].income, a.returns])


func _check_pace_table() -> void:
	var cycles: Array[Dictionary] = [_cycle("earthshaper", _events()), _cycle("earthshaper", _events().slice(0, 9))]
	var by: Dictionary = A.aggregate_by_aspect(cycles)
	var es: Dictionary = by.get("earthshaper", {})
	# Cycle 1: 3 presses in Tier I, 1 in Tier II; cycle 2 (cut before Tier II): 3 in Tier I.
	_check("aggregate_by_aspect: presses per region reached (7 over 3 = 2.3; Tier I 3.0, Tier II 1.0), real and Consolidate means, spend, lost, Returns",
			es.cycles == 2 and absf(es.presses_per_region - 7.0 / 3.0) < 0.01 and es.mean_presses[1] == 3.0
			and es.mean_presses[2] == 1.0 and es.mean_real_levels == 2.0 and es.mean_consolidates == 1.5
			and es.mean_spent.surge == 25.0 and es.mean_lost == 5.0 and es.mean_returns == 1.0,
			"per region %.2f, by tier %s, real %.1f, consol %.1f, spent %s, lost %.1f" % [es.get("presses_per_region", -1.0),
			es.get("mean_presses", {}), es.get("mean_real_levels", -1.0), es.get("mean_consolidates", -1.0),
			es.get("mean_spent", {}), es.get("mean_lost", -1.0)])
	# Per 10 minutes (v1.10 #15): 7 presses over 70 + 45 s; Tier I 6 over 60 + 45 s, Tier II 1 over 10 s.
	var by_tier: Dictionary = es.get("presses_per_10min_by_tier", {})
	_check("aggregate_by_aspect: presses per 10 minutes of play (7 over 115 s = 36.5; Tier I 34.3, Tier II 60.0)",
			absf(es.get("presses_per_10min", -1.0) - 7.0 / (115.0 / 600.0)) < 0.01
			and absf(by_tier.get(1, -1.0) - 6.0 / (105.0 / 600.0)) < 0.01 and absf(by_tier.get(2, -1.0) - 60.0) < 0.01,
			"per 10 min %.2f, by tier %s" % [es.get("presses_per_10min", -1.0), by_tier])
	var table: Array[String] = A.pace_table(by)
	_check("pace_table: a header and a row per Aspect, with presses per 10 minutes against the ~9 target, by tier, and per region",
			table.size() == 2 and table[0].contains("presses/10min") and table[1].begins_with("earthshaper")
			and table[1].contains("36.5 vs ~9") and table[1].contains("34.3 / 60.0 / -") and table[1].contains("2.3"),
			"\n    " + "\n    ".join(table))


# --- the recorder ------------------------------------------------------------

func _check_recorder() -> void:
	var recorder: Telemetry = Telemetry.recorder()
	recorder.enabled = true
	recorder.directory = CHECKS_TELEMETRY
	meta.set_aspect(&"earthshaper")
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	root.add_child(slice)
	(slice.get_node("KitOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("SpawnDirector") as SpawnDirector).paused = true
	(slice.get_node("Awareness") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await (slice.get_node("StationGround") as StationGround).ground_changed
	var path: String = recorder.path
	var taln: Taln = slice.get_node("Taln")
	var swarm: SwarmServer = slice.get_node("SwarmServer")
	var motes: MoteServer = slice.get_node("MoteServer")
	motes.tuning = motes.tuning.duplicate()
	motes.tuning.lifetime = 0.5
	# A commander killed beside Taln: its mote lands inside the pickup radius.
	var slot: int = swarm.spawn(load(COMMANDER), taln.global_position + Vector3(1.0, 0.0, 0.0), 1.0, 1.0)
	await _ticks(2)
	swarm.apply_damage_in_radius(swarm.get_enemy_position(slot), 1.0, 100000.0, Damage.Type.KINETIC)
	# A mote far away sinks before Taln could reach it.
	motes.spawn(taln.global_position + Vector3(60.0, 0.0, 0.0), 5.0, SwarmType.MOTE_TAG_SWARM)
	await _ticks(150)
	taln.health.damage(100000.0, Damage.Type.KINETIC, true)
	await _ticks(5)
	paused = false
	slice.queue_free()
	await _frames(2)
	recorder.enabled = false
	var c: Dictionary = A.read(path)
	var commander: float = 0.0
	var lost: float = 0.0
	var ret: Dictionary = {}
	for e: Dictionary in c.events:
		if e.ev == "income":
			commander += float((e.by as Dictionary).get("commander", 0.0))
			lost += float(e.get("lost", 0.0))
		elif e.ev == "return":
			ret = e
	_check("The recorder logs a commander's mote as commander income (27 x the slice's income scale at Tier I) and a sunk mote as lost (5)",
			is_equal_approx(commander, 27.0 * (load("res://data/tuning/region_tuning.tres") as RegionTuning).income_scale) and lost == 5.0, "commander %.1f, lost %.1f" % [commander, lost])
	_check("A Return names its region and the seconds since Taln entered it",
			ret.get("region", "") == "the_shelf" and float(ret.get("into", -1.0)) >= 2.0,
			"%s" % ret)
	for name in DirAccess.get_files_at(CHECKS_TELEMETRY):
		DirAccess.remove_absolute(CHECKS_TELEMETRY.path_join(name))
