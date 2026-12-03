extends SceneTree
## P2-22 (kit-shaped income: standing structures gather the motes around
## them for the Earthshaper; blight kills send theirs to the Plaguebringer;
## MoteServer.attract_in_radius) checks, run headless at a fixed 60 fps.
## Prints PASS/FAIL per check and exits with the number of failures. Meta
## state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_22_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## How far from Taln the far things happen: well outside the pickup radius.
const FAR := 25.0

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
	_check_data()
	print("")
	await _check_attract()
	print("")
	await _check_structures(&"earthshaper")
	await _check_structures(&"unaspected")
	await _check_no_structures()
	print("")
	await _check_blight(&"plaguebringer")
	await _check_blight(&"unaspected")
	print("")
	print("MANUAL  rendered capture: motes streaming from a tower's kills to the Earthshaper.")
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


func _fresh(aspect: StringName) -> BraizeSlice:
	meta.set_aspect(aspect)
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	root.add_child(slice)
	(slice.get_node("KitOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("SpawnDirector") as SpawnDirector).paused = true
	(slice.get_node("Awareness") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await (slice.get_node("StationGround") as StationGround).ground_changed
	return slice


func _done(slice: BraizeSlice) -> void:
	paused = false
	slice.queue_free()
	await _frames(2)


func _wall(slice: BraizeSlice, at: Vector3) -> StoneWall:
	var wall := StoneWall.new()
	wall.lifetime_left = 60.0
	(slice.get_node("Structures") as Structures).add(wall, at, 0)
	return wall


func _check_data() -> void:
	var earth: AspectDef = load("res://data/aspects/earthshaper.tres")
	var plague: AspectDef = load("res://data/aspects/plaguebringer.tres")
	var others: Array[AspectDef] = []
	for id in ["meteor", "doomhunter_shade", "doomhunter_bastion", "unaspected"]:
		others.append(load("res://data/aspects/%s.tres" % id))
	_check("Only the Earthshaper gathers at structures (6 m) and only the Plaguebringer at blight kills (2 m)",
			earth.structure_mote_radius == 6.0 and earth.blight_mote_radius == 0.0 and plague.blight_mote_radius == 2.0
			and plague.structure_mote_radius == 0.0 and others.all(func(a: AspectDef) -> bool:
				return a.structure_mote_radius == 0.0 and a.blight_mote_radius == 0.0),
			"earthshaper %.1f / %.1f, plaguebringer %.1f / %.1f" % [earth.structure_mote_radius, earth.blight_mote_radius,
			plague.structure_mote_radius, plague.blight_mote_radius])


func _check_attract() -> void:
	var slice: BraizeSlice = await _fresh(&"unaspected")
	var taln: Taln = slice.get_node("Taln")
	var motes: MoteServer = slice.get_node("MoteServer")
	var at: Vector3 = taln.global_position + Vector3(FAR, 0.0, 0.0)
	var inside: int = motes.spawn(at + Vector3(1.0, 0.0, 0.0), 3.0)
	var outside: int = motes.spawn(at + Vector3(8.0, 0.0, 0.0), 3.0)
	await _ticks(1)
	var sent: int = motes.attract_in_radius(at, 4.0)
	_check("attract_in_radius sends the resting motes inside the radius and leaves the rest",
			sent == 1 and motes.is_mote_flying(inside) and not motes.is_mote_flying(outside),
			"sent %d, inside flying %s, outside flying %s" % [sent, motes.is_mote_flying(inside), motes.is_mote_flying(outside)])
	await _done(slice)


func _check_structures(aspect: StringName) -> void:
	var slice: BraizeSlice = await _fresh(aspect)
	var taln: Taln = slice.get_node("Taln")
	var motes: MoteServer = slice.get_node("MoteServer")
	var wall_at: Vector3 = taln.global_position + Vector3(FAR, 0.0, 0.0)
	_wall(slice, wall_at)
	var near: int = motes.spawn(wall_at + Vector3(0.0, 0.5, 5.0), 3.0)
	var away: int = motes.spawn(wall_at + Vector3(0.0, 0.5, 12.0), 3.0)
	var before: float = taln.investiture.income_by_source.get(&"kill", 0.0)
	await _ticks(180)
	var gained: float = taln.investiture.income_by_source.get(&"kill", 0.0) - before
	if aspect == &"earthshaper":
		_check("Earthshaper: a mote 5 m from a standing wall reaches Taln %.0f m away; one 12 m from it stays" % FAR,
				is_equal_approx(gained, 3.0 * (load("res://data/tuning/region_tuning.tres") as RegionTuning).income_scale) and not motes.is_mote_alive(near) and motes.is_mote_alive(away) and not motes.is_mote_flying(away),
				"gained %.1f, near alive %s, away alive %s" % [gained, motes.is_mote_alive(near), motes.is_mote_alive(away)])
	else:
		_check("%s: the same mote by a wall stays where it fell" % aspect,
				gained == 0.0 and motes.is_mote_alive(near) and not motes.is_mote_flying(near),
				"gained %.1f, near alive %s, flying %s" % [gained, motes.is_mote_alive(near), motes.is_mote_flying(near)])
	await _done(slice)


func _check_no_structures() -> void:
	var slice: BraizeSlice = await _fresh(&"earthshaper")
	var taln: Taln = slice.get_node("Taln")
	var motes: MoteServer = slice.get_node("MoteServer")
	var mote: int = motes.spawn(taln.global_position + Vector3(FAR, 0.5, 0.0), 3.0)
	await _ticks(60)
	_check("Earthshaper with nothing standing gathers nothing", motes.is_mote_alive(mote) and not motes.is_mote_flying(mote),
			"alive %s, flying %s" % [motes.is_mote_alive(mote), motes.is_mote_flying(mote)])
	await _done(slice)


func _check_blight(aspect: StringName) -> void:
	var slice: BraizeSlice = await _fresh(aspect)
	var taln: Taln = slice.get_node("Taln")
	var swarm: SwarmServer = slice.get_node("SwarmServer")
	# The disease kills at once and doesn't spread, so one walker dies of it far away.
	var tuning: SwarmTuning = swarm.tuning.duplicate()
	tuning.blight_incubation = 0.0
	tuning.blight_dps = 100000.0
	tuning.blight_spread_radius = 0.0
	swarm.tuning = tuning
	var at: Vector3 = taln.global_position + Vector3(FAR, 0.0, 0.0)
	swarm.spawn(load(WALKER), at, 1.0, 1.0)
	var blighted: Array[Vector3] = []
	swarm.enemy_blighted.connect(func(_id: StringName, p: Vector3) -> void: blighted.append(p))
	await _ticks(1)
	# Lethal again: the Plaguebringer's Bloom holds the drain to a floor (P2-30); this is about the passive.
	swarm.set_blight_floor(0.0)
	swarm.infect_in_radius(at, 2.0)
	var before: float = taln.investiture.income_by_source.get(&"kill", 0.0)
	await _ticks(180)
	var gained: float = taln.investiture.income_by_source.get(&"kill", 0.0) - before
	if aspect == &"plaguebringer":
		_check("Plaguebringer: a walker the disease kills %.0f m away pays its mote" % FAR,
				blighted.size() == 1 and is_equal_approx(gained, (load("res://data/tuning/region_tuning.tres") as RegionTuning).income_scale), "blight kills %d, gained %.1f" % [blighted.size(), gained])
	else:
		_check("%s: the same blight kill's mote stays where it fell" % aspect,
				blighted.size() == 1 and gained == 0.0, "blight kills %d, gained %.1f" % [blighted.size(), gained])
	await _done(slice)
