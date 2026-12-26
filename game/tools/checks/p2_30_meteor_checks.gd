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
	await _check_tap_to_cursor()
	await _check_held_aim()
	await _check_strike_crowd()
	await _check_break()
	await _check_crowd_pays_more()
	await _check_soft_landing()
	await _check_cairn()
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
			rig.mode() == CameraProfile.Mode.CURSOR and aim.is_equal_approx(Vector3.RIGHT)
			and at.x - start.x > 5.0 and absf(at.z - start.z) < 0.5 and is_equal_approx(rig.rotation.y, yaw),
			"mode %d, aim %s, landed %s from %s, yaw %.2f → %.2f" % [rig.mode(), aim, at, start, yaw, rig.rotation.y])
	swarm.set_frozen(false)
	rig.set_cursor_world(null)


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Throws with a tap at a cursor offset from Taln; returns how far he landed.
func _tap_at(offset: Vector3) -> float:
	await _fresh()
	var start: Vector3 = taln.global_position
	taln.loadout.camera_rig.set_cursor_world(start + offset)
	var landed: Array[Vector3] = []
	taln.landed.connect(func(_speed: float, at: Vector3) -> void: landed.append(at))
	_heave().try_cast()
	for i in 400:
		await physics_frame
		if not landed.is_empty():
			break
	taln.loadout.camera_rig.set_cursor_world(null)
	return Vector2(landed[0].x - start.x, landed[0].z - start.z).length() if not landed.is_empty() else -1.0


## Spec v1.13 #12: a tap lands at the cursor, within [min_reach, reach].
func _check_tap_to_cursor() -> void:
	var near: float = await _tap_at(Vector3(5.0, 0.0, 0.0))
	var reach: float = _heave().reach()
	var far: float = await _tap_at(Vector3(30.0, 0.0, 0.0))
	var close: float = await _tap_at(Vector3(0.5, 0.0, 0.0))
	var least: float = Heave.AIM.min_reach
	_check("A tap lands at the cursor 5 m out; a cursor 30 m out lands at reach (%.1f m), one 0.5 m out at the least (%.1f m)" % [reach, least],
			absf(near - 5.0) < 0.5 and absf(far - reach) < 0.5 and absf(close - least) < 0.5,
			"%.2f, %.2f, %.2f m" % [near, far, close])


## Spec v1.13 #12: held, Heave opens the aim view and its arc; past reach the
## throw is the overcharge (+Strain, the arc in Toa'uma's colour); release
## throws along the aim; the view closes and the yaw comes back.
func _check_held_aim() -> void:
	await _fresh()
	var rig: CameraRig = taln.loadout.camera_rig
	var heave: Heave = _heave()
	rig.rotation.y = 0.0
	var start: Vector3 = taln.global_position
	rig.set_cursor_world(start + Vector3(0.0, 0.0, -6.0))
	_press(&"surge_2", true)
	for i in 30:
		await process_frame
	var opened: bool = heave.is_aiming() and rig.aim_view and heave._arc.visible and heave._ring.visible
	var plain_hue: Color = heave._arc_material.albedo_color
	var reach_at_open: float = heave.aim_reach
	# Turn a quarter to the right and reach as far as it goes.
	heave.steer(-PI * 0.5, 100.0)
	await process_frame
	await process_frame
	var over_hue: Color = heave._arc_material.albedo_color
	var view_in: float = rig.aim_weight()
	var strain: float = taln.toauma.strain
	var landed: Array[Vector3] = []
	taln.landed.connect(func(_speed: float, at: Vector3) -> void: landed.append(at))
	_press(&"surge_2", false)
	for i in 600:
		await physics_frame
		if not landed.is_empty():
			break
	for i in 60:
		await process_frame
	var at: Vector3 = landed[0] if not landed.is_empty() else Vector3.INF
	var want: float = heave.max_reach()
	var flown := Vector2(at.x - start.x, at.z - start.z)
	_check("Held, Heave opens the aim view and its arc at the cursor's throw (6 m)",
			opened and absf(reach_at_open - 6.0) < 0.1 and plain_hue == Heave.PALETTE.color(Heave.AIM.plain_role),
			"aiming %s, view %s, reach %.2f, hue %s" % [opened, rig.aim_view, reach_at_open, plain_hue])
	_check("Past reach the arc turns Toa'uma's colour; released there, the throw is the overcharge (+%.0f Strain) and lands %.1f m out along the aim" % [Toauma.LOOP.overcharge_strain, want],
			over_hue == Heave.PALETTE.color(Heave.AIM.overcharge_role) and view_in > 0.5
			and is_equal_approx(taln.toauma.strain - strain, Toauma.LOOP.overcharge_strain)
			and absf(flown.length() - want) < 1.0 and flown.x > want - 1.0,
			"hue %s, view %.2f, Strain +%.2f, flew %s (%.2f m)" % [over_hue, view_in, taln.toauma.strain - strain, flown, flown.length()])
	_check("The aim view closes and the camera's yaw comes back", not rig.aim_view and rig.aim_weight() == 0.0
			and is_equal_approx(rig.rotation.y, 0.0) and not heave.is_aiming(),
			"view %s, weight %.2f, yaw %.2f" % [rig.aim_view, rig.aim_weight(), rig.rotation.y])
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


## Spec v1.16 #1: Meteor's Set. A tap raises a lure stone at the cursor, no
## farther than a tap of Heave reaches; the crowd bunches on it and a Heave
## at the same cursor lands on the bunch.
func _check_cairn() -> void:
	await _fresh()
	var cairn: Cairn = taln.loadout.get_behavior(&"cairn")
	var def: SkillDef = load("res://data/skills/cairn.tres")
	var p: Dictionary = def.params_for(1)
	_check("Cairn is a Set Surge on an 8 s cooldown: a lure 9 m out at most (Heave's level-1 reach), pulling 8 m for 5 s, one at a time",
			def.role == SkillDef.Role.SET and def.kind == SkillDef.Kind.SURGE and def.cooldown == 8.0 and p.distance == 9.0
			and p.distance == _heave().reach() and p.pull_radius == 8.0 and p.lifetime == 5.0 and p.max == 1
			and def.level_params.size() == 9, "%s, reach %.1f" % [p, _heave().reach()])
	if cairn == null:
		_check("Meteor holds Cairn", false, "none")
		return
	var stones: Array = []
	cairn.called.connect(func(s: LureStone) -> void: stones.append(s))
	var start: Vector3 = taln.global_position
	var at: Vector3 = start + Vector3(7.0, 0.0, 0.0)
	at.y = ground.get_surface_height_at(at.x, at.z)
	var rig: CameraRig = taln.loadout.camera_rig
	rig.set_cursor_world(at)
	await _frames(1)
	var cast: bool = cairn.try_cast()
	await _ticks(2)
	var stone: LureStone = stones[0] if not stones.is_empty() else null
	if stone == null:
		_check("Cairn raises a lure at the cursor", false, "cast %s" % cast)
		return
	var off: float = Vector2(stone.global_position.x - at.x, stone.global_position.z - at.z).length()
	var walkers: Array[int] = []
	for k in 8:
		var w: Vector3 = at + Vector3(0.0, 0.0, -5.0).rotated(Vector3.UP, k * TAU / 8.0)
		w.y = ground.get_surface_height_at(w.x, w.z)
		walkers.append(swarm.spawn(load(ASH_WALKER), w, 100.0, 1.0))
	await _ticks(120)
	var bunched: int = 0
	for slot in walkers:
		var e: Vector3 = swarm.get_enemy_position(slot)
		if Vector2(e.x - stone.global_position.x, e.z - stone.global_position.z).length() < 2.5:
			bunched += 1
	_check("A tap raises it at the cursor 7 m out, and the walkers around it bunch on it within 2 s instead of chasing Taln",
			cast and off < 0.05 and bunched >= 6, "%.2f m off the cursor, %d of 8 bunched" % [off, bunched])
	var hits: Array[int] = []
	_impact().impacted.connect(func(_speed: float, n: int) -> void: hits.append(n))
	var landed: Array[Vector3] = []
	taln.landed.connect(func(_speed: float, l: Vector3) -> void: landed.append(l))
	_heave().try_cast()
	for i in 400:
		await physics_frame
		if not landed.is_empty():
			break
	await _ticks(3)
	rig.set_cursor_world(null)
	var on: float = Vector2(landed[0].x - at.x, landed[0].z - at.z).length() if not landed.is_empty() else -1.0
	_check("A Heave at the same cursor lands on the bunch and Impact strikes it", on >= 0.0 and on < 1.5
			and not hits.is_empty() and hits[0] >= 6, "landed %.2f m from the Cairn, struck %s" % [on, hits])


func _check_no_shared_loop() -> void:
	var meteor: AspectDef = cycle.aspect()
	meteor.shared_loop = false
	# Off the shared loop a Heave goes through Toa'uma, who can throw it long or
	# wide of the crowd (seed 272082240 does). This seed's roll has no side effect.
	cycle.next_seed = 1
	await _fresh()
	var out: Dictionary = await _land_among(8)
	meteor.shared_loop = true
	var close: Array = out.closes[0] if out.closes.size() == 1 else [Vector3.INF, -1, -1.0]
	_check("Off the shared loop the landing still counts its kills but drops no bonus and pops no ring",
			not taln.loadout.breaks.pays and out.closes.size() == 1 and close[1] == 8 and close[2] == 0.0
			and not _has_value(out.collected, BreakPayout.bonus_for(8)) and not out.ring_shown,
			"pays %s, closes %s, collected %s" % [taln.loadout.breaks.pays, out.closes, out.collected])
