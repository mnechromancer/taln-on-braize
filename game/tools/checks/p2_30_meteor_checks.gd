extends SceneTree
## P2-30 (Meteor on the shared loop: the landing is the break) checks, run
## headless against the Braize slice at a fixed 60 fps. Prints PASS/FAIL per
## check and exits with the number of failures. Meta state goes to
## user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_30_meteor_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)
## Walkers are packed inside this radius of the landing, well within the strike.
const CROWD_RADIUS := 3.0

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var ground: StationGround
var cycle: Cycle
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(&"meteor")
	cycle = Cycle.director()
	_check_data()
	print("")
	await _check_cursor_aim()
	await _check_strike_crowd()
	await _check_break()
	await _check_crowd_pays_more()
	await _check_soft_landing()
	await _check_no_shared_loop()
	print("")
	print("MANUAL  The landing ring and the Honor payout ring reading at the pixel render need a rendered recording.")
	print("")
	if is_instance_valid(station):
		station.queue_free()
	meta.wipe()
	paused = false
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


# --- helpers ---------------------------------------------------------------

func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _fresh() -> void:
	paused = false
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	swarm = station.get_node("SwarmServer")
	ground = station.get_node("StationGround")
	(station.get_node("SpawnDirector") as SpawnDirector).paused = true
	await ground.ground_changed
	taln.global_position = Vector3(OPEN.x, ground.get_surface_height_at(OPEN.x, OPEN.z), OPEN.z)
	taln.velocity = Vector3.ZERO
	await _ticks(3)


func _impact() -> Impact:
	return taln.loadout.get_behavior(&"impact")


func _heave() -> Heave:
	return taln.loadout.get_behavior(&"heave")


## Heaves Taln into a frozen crowd of count ash walkers packed around where
## he lands, then lets the break's window close. Returns
## {landed_at, closes: [[at, kills, bonus]], collected: [values], hits,
## ring_shown, ring_at, drop_gap (the bonus's distance from Taln as it drops)}.
func _land_among(count: int) -> Dictionary:
	var ash: SwarmType = load(ASH_WALKER)
	var land_at: Vector3 = taln.global_position + _heave().aim_direction() * 9.0
	for k in count:
		# A sunflower disc: even packing for any count.
		var r: float = CROWD_RADIUS * sqrt((k + 0.5) / count)
		var a: float = k * 2.39996
		swarm.spawn(ash, land_at + Vector3(cos(a) * r, 0.0, sin(a) * r), 1.0, 1.0)
	swarm.set_frozen(true)
	var out: Dictionary = {"landed_at": Vector3.ZERO, "closes": [], "collected": [], "hits": -1, "landed": false,
			"ring_shown": false, "ring_at": Vector3.INF, "drop_gap": -1.0, "drop": Vector3.INF}
	taln.loadout.breaks.closed.connect(func(at: Vector3, kills: int, bonus: float) -> void:
		out.closes.append([at, kills, bonus])
		out.drop = taln.loadout.breaks.bonus_drop_at(at)
		out.drop_gap = Vector2(out.drop.x - taln.global_position.x, out.drop.z - taln.global_position.z).length())
	(station.get_node("MoteServer") as MoteServer).mote_collected.connect(func(value: float, _tag: int) -> void:
		out.collected.append(value))
	_impact().impacted.connect(func(_speed: float, hits: int) -> void: out.hits = hits)
	var on_landed := func(_speed: float, at: Vector3) -> void:
		if not out.landed:
			out.landed = true
			out.landed_at = at
	taln.landed.connect(on_landed)
	_heave().try_cast()
	for i in 400:
		await physics_frame
		if out.landed:
			break
	swarm.set_frozen(false)
	# The break window (0.3 s), then the motes' flight to Taln; watch for the payout ring.
	var ring: FlashRing = _impact().get_node("PayoutFlash")
	for i in 60:
		await physics_frame
		if ring.visible and not out.ring_shown:
			out.ring_shown = true
			out.ring_at = ring.global_position
	return out


func _has_value(values: Array, value: float) -> bool:
	return values.any(func(v: float) -> bool: return absf(v - value) < 0.001)


# --- data --------------------------------------------------------------------

func _check_data() -> void:
	var meteor: AspectDef = load("res://data/aspects/meteor.tres")
	var p: Dictionary = (load("res://data/skills/impact.tres") as SkillDef).params_for(1)
	_check("Meteor plays the shared loop; Impact reaches 0.1 m further per enemy under it, at most 1.5 m",
			meteor.shared_loop and p.crowd_radius_per_enemy == 0.1 and p.crowd_radius_max == 1.5,
			"shared_loop %s, %s / %s" % [meteor.shared_loop, p.crowd_radius_per_enemy, p.crowd_radius_max])


# --- the break ---------------------------------------------------------------

## Spec v1.13 #11: Meteor frames with the cursor camera; Heave flies at the
## cursor (not pulled toward a crowd elsewhere), and the camera doesn't turn.
func _check_cursor_aim() -> void:
	await _fresh()
	var rig: CameraRig = taln.loadout.camera_rig
	rig.rotation.y = 0.0
	var ash: SwarmType = load(ASH_WALKER)
	var ahead: Vector3 = taln.global_position + Vector3.FORWARD * 9.0
	for k in 8:
		swarm.spawn(ash, ahead + Vector3(cos(k * 0.785), 0.0, sin(k * 0.785)) * 1.5, 1.0, 1.0)
	swarm.set_frozen(true)
	var start: Vector3 = taln.global_position
	rig.set_cursor_world(start + Vector3.RIGHT * 9.0)
	var aim: Vector3 = _heave().aim_direction()
	var yaw: float = rig.rotation.y
	var landed: Array[Vector3] = []
	taln.landed.connect(func(_speed: float, at: Vector3) -> void: landed.append(at))
	_heave().try_cast()
	for i in 400:
		await physics_frame
		if not landed.is_empty():
			break
	var at: Vector3 = landed[0] if not landed.is_empty() else Vector3.INF
	_check("Meteor's camera is the cursor camera; Heave flies at the cursor though a crowd waits ahead, and the camera doesn't turn",
			rig.mode() == CameraProfile.Mode.OVERHEAD_CURSOR and aim.is_equal_approx(Vector3.RIGHT)
			and at.x - start.x > 5.0 and absf(at.z - start.z) < 0.5 and is_equal_approx(rig.rotation.y, yaw),
			"mode %d, aim %s, landed %s from %s, yaw %.2f → %.2f" % [rig.mode(), aim, at, start, yaw, rig.rotation.y])
	swarm.set_frozen(false)
	rig.set_cursor_world(null)


func _check_strike_crowd() -> void:
	await _fresh()
	var impact: Impact = _impact()
	var alone: Vector2 = impact.strike_for(13.0)
	var five: Vector2 = impact.strike_for(13.0, 5)
	var horde: Vector2 = impact.strike_for(13.0, 100)
	_check("A landing into a crowd reaches further: 4.4 m alone at 13 m/s, 4.9 m over 5 enemies, capped at +1.5 m; damage unchanged",
			is_equal_approx(alone.y, 4.4) and is_equal_approx(five.y, 4.9) and is_equal_approx(horde.y, 5.9)
			and alone.x == five.x and five.x == horde.x, "%s, %s, %s" % [alone, five, horde])


func _check_break() -> void:
	await _fresh()
	var out: Dictionary = await _land_among(8)
	var close: Array = out.closes[0] if out.closes.size() == 1 else [Vector3.INF, -1, -1.0]
	var bonus: float = BreakPayout.bonus_for(8)
	var miss: float = (close[0] as Vector3).distance_to(out.landed_at)
	_check("A Heave landing among 8 ash walkers opens one break that counts all 8 kills",
			out.landed and out.hits == 8 and out.closes.size() == 1 and close[1] == 8,
			"landed %s, %d struck, closes %s" % [out.landed, out.hits, out.closes])
	# The landing is under Taln's feet, so the bonus drops just beyond his pickup
	# radius (spec v1.13 #9) and is collected when he steps to it.
	var reach: float = (station.get_node("MoteServer") as MoteServer).tuning.pickup_radius
	var gap_ok: bool = absf(out.drop_gap - (reach + BreakPayout.TUNING.break_bonus_clearance)) < 0.05
	var seen: bool = not _has_value(out.collected, bonus)
	taln.global_position = Vector3(out.drop.x, taln.global_position.y, out.drop.z)
	for i in 60:
		await physics_frame
	_check("Its bonus mote (BreakPayout.bonus_for(8) = %.2f) is counted at the landing, drops just beyond Taln's pickup radius, and pays him when he steps to it" % bonus,
			out.closes.size() == 1 and miss < 0.01 and is_equal_approx(close[2], bonus) and gap_ok and seen
			and _has_value(out.collected, bonus),
			"%.3f m from the landing, dropped %.2f m from Taln, uncollected before the step %s, bonus %.2f, collected %s"
			% [miss, out.drop_gap, seen, close[2], out.collected])
	var ring_at: Vector3 = out.ring_at
	_check("The payout ring pops at the landing when the bonus drops",
			out.ring_shown and Vector2(ring_at.x - out.landed_at.x, ring_at.z - out.landed_at.z).length() < 0.01,
			"shown %s at %s" % [out.ring_shown, ring_at])


func _check_crowd_pays_more() -> void:
	await _fresh()
	var small: Dictionary = await _land_among(4)
	await _fresh()
	var big: Dictionary = await _land_among(16)
	var per_small: float = small.closes[0][2] / small.closes[0][1] if small.closes.size() == 1 and small.closes[0][1] > 0 else 0.0
	var per_big: float = big.closes[0][2] / big.closes[0][1] if big.closes.size() == 1 and big.closes[0][1] > 0 else 0.0
	_check("A bigger crowd pays more per kill: 16 caught pay more each than 4",
			small.closes.size() == 1 and big.closes.size() == 1 and small.closes[0][1] == 4 and big.closes[0][1] == 16
			and per_big > per_small and is_equal_approx(big.closes[0][2], BreakPayout.bonus_for(16)),
			"4: %s (%.2f each), 16: %s (%.2f each)" % [small.closes, per_small, big.closes, per_big])


func _check_soft_landing() -> void:
	await _fresh()
	var closes: Array = []
	taln.loadout.breaks.closed.connect(func(at: Vector3, kills: int, bonus: float) -> void:
		closes.append([at, kills, bonus]))
	taln.launch(Vector3(0.0, 4.0, 0.0))
	await _ticks(120)
	_check("A landing too soft to strike (under 6 m/s) is no break", closes.is_empty() and not taln.airborne,
			"closes %s" % [closes])


func _check_no_shared_loop() -> void:
	var meteor: AspectDef = cycle.aspect()
	meteor.shared_loop = false
	await _fresh()
	var out: Dictionary = await _land_among(8)
	meteor.shared_loop = true
	var close: Array = out.closes[0] if out.closes.size() == 1 else [Vector3.INF, -1, -1.0]
	_check("Off the shared loop the landing still counts its kills but drops no bonus and pops no ring",
			not taln.loadout.breaks.pays and out.closes.size() == 1 and close[1] == 8 and close[2] == 0.0
			and not _has_value(out.collected, BreakPayout.bonus_for(8)) and not out.ring_shown,
			"pays %s, closes %s, collected %s" % [taln.loadout.breaks.pays, out.closes, out.collected])
