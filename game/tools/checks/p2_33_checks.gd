extends SceneTree
## P2-33 (the lane map: three lanes, waves to the Well, the Well's Health,
## breakers worn by holding, Meteor's charged shot and the landing's weight)
## checks, run headless against scenes/lane_map.tscn at a fixed 60 fps.
## Prints PASS/FAIL per check and exits with the number of failures. Meta
## state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_33_checks.gd

const MAP := "res://scenes/lane_map.tscn"
const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## On the high ground between the middle and east lanes, out of every wave's way.
const HIGH := Vector3(20.0, 2.0, -20.0)
## Open lane floor in the middle lane.
const LANE_FLOOR := Vector3(0.0, 0.0, -10.0)

var map: LaneMap
var taln: Taln
var swarm: SwarmServer
var ground: StationGround
var tuning: LaneTuning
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
	await _check_scene()
	await _check_waves()
	await _check_well()
	await _check_closed()
	await _check_aggro()
	await _check_breakers()
	await _check_break_cut()
	await _check_charged_shot()
	await _check_landing_weight()
	await _check_slice_unchanged()
	print("")
	print("MANUAL  The lanes, the high ground, the Well's heart and the crater reading at the pixel render; the charged shot's feel in the hand; the hit-stop's length.")
	print("")
	if is_instance_valid(map):
		map.queue_free()
	meta.wipe()
	paused = false
	Engine.time_scale = 1.0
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


func _seconds(seconds: float) -> void:
	await _ticks(roundi(seconds * 60.0))


## A fresh lane map with Taln put at at.
func _fresh(at: Vector3 = HIGH) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await _frames(1)
	map = (load(MAP) as PackedScene).instantiate()
	root.add_child(map)
	taln = map.get_node("Taln")
	swarm = map.get_node("SwarmServer")
	ground = map.get_node("StationGround")
	tuning = map.lane_tuning
	await ground.ground_changed
	_put(at)
	await _ticks(3)


func _put(at: Vector3) -> void:
	taln.global_position = at
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _heave() -> Heave:
	return taln.loadout.get_behavior(&"heave")


func _impact() -> Impact:
	return taln.loadout.get_behavior(&"impact")


func _near(at: Vector3, radius: float) -> int:
	return swarm.query_count_in_radius(at, radius)


## Holds Heave for seconds past the hold threshold with the cursor dz ahead
## (north), releases, and waits for the landing. Returns {reach, landed,
## speed, at, progress}.
func _charged_throw(seconds: float, dz: float = -6.0) -> Dictionary:
	var rig: CameraRig = taln.loadout.camera_rig
	var start: Vector3 = taln.global_position
	rig.set_cursor_world(start + Vector3(0.0, 0.0, dz))
	var out: Dictionary = {"reach": 0.0, "landed": false, "speed": 0.0, "at": Vector3.INF, "progress": 0.0,
			"aiming": false, "view": false, "start": start}
	var on_landed := func(speed: float, at: Vector3) -> void:
		if not out.landed:
			out.landed = true
			out.speed = speed
			out.at = at
	_press(&"surge_2", true)
	for i in 600:
		await process_frame
		if _heave().is_aiming():
			break
	out.aiming = _heave().is_aiming()
	out.view = rig.aim_view
	await _seconds(seconds)
	await process_frame
	out.reach = _heave().aim_reach
	out.progress = _heave().charge_progress()
	out.wide = rig.wide_view
	out.wide_weight = rig.wide_weight()
	out.size = rig.view_camera().size
	taln.landed.connect(on_landed)
	_press(&"surge_2", false)
	for i in 600:
		await physics_frame
		if out.landed:
			break
	taln.landed.disconnect(on_landed)
	return out


# --- the scene ----------------------------------------------------------------

func _check_scene() -> void:
	await _fresh()
	var names: Array[String] = []
	for lane in map.regions:
		names.append(lane.display_name)
	_check("The lane map has three lanes, west to east, each with a breaker site, and no Awareness node",
			map.regions.size() == 3 and names == ["West Run", "Middle Run", "East Run"]
			and map.get_node_or_null("Awareness") == null and map.standing_lanes().size() == 3,
			"lanes %s, Awareness %s" % [names, map.get_node_or_null("Awareness")])
	_check("The Well's heart stands at %.0f Health and the swarm is pointed at it" % tuning.well_hp,
			is_instance_valid(map.heart) and is_equal_approx(map.heart.hp, tuning.well_hp)
			and swarm.is_using_awareness() and swarm.is_known()
			and swarm.get_goal_position().distance_to(map.well_position) < 0.01,
			"hp %.0f, goal %s" % [map.heart.hp, swarm.get_goal_position()])
	_check("The high ground blocks the swarm and the lanes are open", ground.is_blocked_at(HIGH.x, HIGH.z)
			and not ground.is_blocked_at(LANE_FLOOR.x, LANE_FLOOR.z) and not ground.is_blocked_at(-40.0, -10.0)
			and not ground.is_blocked_at(40.0, -10.0), "high %s" % ground.is_blocked_at(HIGH.x, HIGH.z))
	_check("The slice is still the main scene, and a map added by hand sets no scene override",
			ProjectSettings.get_setting("application/run/main_scene") == SLICE and cycle.scene_override.is_empty(),
			"main %s, override '%s'" % [ProjectSettings.get_setting("application/run/main_scene"), cycle.scene_override])
	var hud: Node = map.get_node("Hud")
	await _frames(3)
	var text: String = (hud.get("_wave") as Label).text
	_check("The HUD shows the Well, the next wave and a row for each lane",
			text.contains("Well") and text.contains("West Run") and text.contains("Middle Run") and text.contains("East Run"),
			text.replace("\n", " | "))


# --- waves ----------------------------------------------------------------------

func _check_waves() -> void:
	await _fresh()
	await _seconds(tuning.first_wave_delay + 0.5)
	var counts: Array[int] = []
	for lane in map.regions:
		counts.append(_near(lane.site.global_position, 12.0))
	_check("After %.0f s every breaker sends %d walkers down its lane" % [tuning.first_wave_delay, tuning.wave_size],
			map.wave_index == 1 and counts == [tuning.wave_size, tuning.wave_size, tuning.wave_size]
			and swarm.get_alive_count() == tuning.wave_size * 3, "wave %d, at the sites %s, alive %d" % [map.wave_index, counts, swarm.get_alive_count()])
	await _seconds(12.0)
	var left_sites: int = 0
	for lane in map.regions:
		left_sites += _near(lane.site.global_position, 12.0)
	_check("The walkers walk to the Well, not to Taln (he stands %0.f m off on the high ground), and none is left behind" % HIGH.distance_to(map.regions[0].site.global_position),
			left_sites == 0 and swarm.get_alive_count() == tuning.wave_size * 3 and _near(HIGH, 8.0) == 0
			and is_equal_approx(taln.health.current, taln.tuning.max_health),
			"at the sites %d, alive %d, near Taln %d" % [left_sites, swarm.get_alive_count(), _near(HIGH, 8.0)])
	var probed: int = 0
	for lane in map.regions:
		probed += map.pressure(lane).count
	_check("The lane readout counts them", probed >= tuning.wave_size * 2, "counted %d of %d" % [probed, swarm.get_alive_count()])
	await _seconds(tuning.wave_interval - 12.0)
	var second: int = tuning.wave_size + floori(tuning.wave_growth)
	var at_site: int = _near(map.regions[1].site.global_position, 12.0)
	_check("The second wave comes %.0f s after the first, %d to a lane" % [tuning.wave_interval, second],
			map.wave_index == 2 and at_site == second, "wave %d, at the middle site %d" % [map.wave_index, at_site])


# --- the Well -------------------------------------------------------------------

func _check_well() -> void:
	await _fresh()
	var ash: SwarmType = load(ASH_WALKER)
	var died: Array[bool] = []
	swarm.enemy_died.connect(func(_id: StringName, _at: Vector3, rewarded: bool) -> void: died.append(rewarded))
	for k in 5:
		swarm.spawn(ash, map.well_position + Vector3(-8.0 + k, 0.0, -10.0), 1.0, 1.0)
	for i in 600:
		await physics_frame
		if swarm.get_alive_count() == 0:
			break
	var want: float = tuning.well_hp - 5.0 * ash.contact_damage
	_check("Five walkers reach the Well: each hits it once (%.0f) and is spent, paying nothing" % ash.contact_damage,
			swarm.get_alive_count() == 0 and is_equal_approx(map.heart.hp, want) and died.size() == 5 and not died.has(true)
			and cycle.outcome == Cycle.Outcome.NONE, "alive %d, Well %.0f (want %.0f), deaths %s" % [swarm.get_alive_count(), map.heart.hp, want, died])
	var text: String = (map.get_node("Hud").get("_wave") as Label).text
	_check("The HUD shows the Well's Health", text.contains("%d / %d" % [roundi(want), roundi(tuning.well_hp)]), text.split("\n")[0])


func _check_closed() -> void:
	await _fresh()
	var fell: Array[bool] = []
	map.well_fell.connect(func() -> void: fell.append(true))
	map.heart.hp = 5.0
	swarm.spawn(load(ASH_WALKER), map.well_position + Vector3(0.0, 0.0, -8.0), 1.0, 1.0)
	for i in 600:
		await physics_frame
		if cycle.outcome != Cycle.Outcome.NONE:
			break
	_check("The swarm breaking the Well's heart ends the cycle Closed", cycle.outcome == Cycle.Outcome.CLOSED and fell.size() == 1,
			"outcome %d, well_fell %d" % [cycle.outcome, fell.size()])


# --- Taln on a lane -------------------------------------------------------------

func _check_aggro() -> void:
	await _fresh(LANE_FLOOR)
	var ash: SwarmType = load(ASH_WALKER)
	# North-east of Taln, inside the aggro radius; the Well is south.
	var slot: int = swarm.spawn(ash, LANE_FLOOR + Vector3(3.0, 0.0, -3.0), 1.0, 1.0)
	var hp: float = taln.health.current
	await _seconds(2.0)
	var hit: bool = taln.health.current < hp
	_check("A walker within %.0f m of Taln on the lane floor turns on him" % tuning.aggro_radius, hit,
			"Health %.0f of %.0f" % [taln.health.current, hp])
	await _fresh(HIGH)
	# On the lane beside the high ground he stands on, as near as the first one was.
	slot = swarm.spawn(ash, Vector3(9.0, 0.0, HIGH.z), 1.0, 1.0)
	var from: Vector3 = swarm.get_enemy_position(slot)
	hp = taln.health.current
	await _seconds(2.0)
	var to: Vector3 = swarm.get_enemy_position(slot)
	_check("On the high ground he draws nothing: a walker %.0f m off walks on toward the Well" % Vector2(from.x - HIGH.x, from.z - HIGH.z).length(),
			swarm.is_enemy_alive(slot) and to.z > from.z + 4.0 and is_equal_approx(taln.health.current, hp),
			"walker z %.1f to %.1f" % [from.z, to.z])


# --- breakers -------------------------------------------------------------------

func _check_breakers() -> void:
	await _fresh()
	map.wave_left = 100000.0  # No wave while he holds.
	var middle: Region = map.regions[1]
	var income: float = taln.investiture.current
	_put(middle.site.global_position)
	await _seconds(5.0)
	var after_five: float = map.hold_left[middle]
	_check("Standing in a breaker's site wears it down a second a second, and the HUD says so",
			absf(after_five - (tuning.breaker_hold_seconds - 5.0)) < 0.2 and map.state == BraizeSlice.State.SIEGE
			and middle.site.state == BreakerSite.State.SIEGE
			and (map.get_node("Hud").get("_wave") as Label).text.contains("holding"),
			"hold left %.1f of %.0f" % [after_five, tuning.breaker_hold_seconds])
	_put(HIGH)
	await _seconds(2.0)
	_check("Leaving stops the wear and keeps what was done", is_equal_approx(map.hold_left[middle], after_five)
			and middle.site.state == BreakerSite.State.WAITING, "hold left %.1f" % map.hold_left[middle])
	var fallen: Array[StringName] = []
	var offers: Array[int] = []
	map.breaker_fell.connect(func(lane: Region) -> void: fallen.append(lane.id))
	map.kit_offered.connect(func(offer: Array[SkillDef]) -> void: offers.append(offer.size()))
	_put(middle.site.global_position)
	await _seconds(after_five + 0.5)
	_check("At 0 the breaker falls: it pays its income and offers kit, and the cycle goes on",
			fallen == [&"middle_run"] and map.is_fallen(middle) and middle.site.state == BreakerSite.State.FALLEN
			and taln.investiture.current > income and offers.size() == 1 and cycle.outcome == Cycle.Outcome.NONE,
			"fallen %s, Investiture %.0f to %.0f, offers %s" % [fallen, income, taln.investiture.current, offers])
	paused = false
	map.send_wave()
	await _ticks(2)
	var counts: Array[int] = []
	for lane in map.regions:
		counts.append(_near(lane.site.global_position, 12.0))
	_check("A fallen breaker sends no wave; the other two still do", counts[1] == 0 and counts[0] > 0 and counts[2] > 0,
			"at the sites %s" % [counts])
	swarm.clear_all()
	for lane: Region in [map.regions[0], map.regions[2]]:
		paused = false
		_put(lane.site.global_position)
		map.hold_left[lane] = 0.5
		await _seconds(1.0)
	_check("All three fallen ends the cycle Held", fallen.size() == 3 and cycle.outcome == Cycle.Outcome.HELD,
			"fallen %s, outcome %d" % [fallen, cycle.outcome])


func _check_break_cut() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var east: Region = map.regions[2]
	var site: Vector3 = east.site.global_position
	var ash: SwarmType = load(ASH_WALKER)
	for k in 6:
		var a: float = k * TAU / 6.0
		swarm.spawn(ash, site + Vector3(cos(a), 0.0, sin(a)) * 1.5, 1.0, 1.0)
	swarm.set_frozen(true)
	var before: float = map.hold_left[east]
	# A kit break over the site, as a landing opens it; then its kills.
	taln.loadout.breaks.open(site, 4.0)
	var hits: int = swarm.apply_damage_in_radius(site, 4.0, 1000.0, Damage.Type.KINETIC)
	swarm.set_frozen(false)
	await _seconds(1.0)
	var cut: float = before - map.hold_left[east]
	_check("A kit break inside a breaker's site wears it by %.1f s a kill" % tuning.break_cut_per_kill,
			hits == 6 and absf(cut - 6.0 * tuning.break_cut_per_kill) < 0.01, "kills %d, hold cut %.2f s" % [hits, cut])
	var west_before: float = map.hold_left[map.regions[0]]
	_check("It wears no other lane's", is_equal_approx(map.hold_left[map.regions[0]], west_before) and west_before == tuning.breaker_hold_seconds,
			"west %.1f" % west_before)


# --- the charged shot -----------------------------------------------------------

func _check_charged_shot() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	var heave: Heave = _heave()
	var reach: float = heave.reach()
	_check("On the lane map Heave charges at %.0f m/s" % tuning.heave_charge_rate,
			heave.charges() and is_equal_approx(heave.charge_rate, tuning.heave_charge_rate), "charge_rate %.1f" % heave.charge_rate)
	var short: Dictionary = await _charged_throw(0.3)
	var short_want: float = Heave.AIM.min_reach + 0.3 * tuning.heave_charge_rate + 0.5 * tuning.heave_charge_accel * 0.3 * 0.3
	var short_flown: float = Vector2(short.at.x - short.start.x, short.at.z - short.start.z).length()
	_check("Held, there is no aim view: the landing runs out from %.0f m along the cursor's line" % Heave.AIM.min_reach,
			short.aiming and not short.view and absf(short.reach - short_want) < 0.6, "aiming %s, view %s, reach %.2f (want %.2f)" % [short.aiming, short.view, short.reach, short_want])
	_check("Released, he lands where the ring was", short.landed and absf(short_flown - short.reach) < 0.8 and short.at.z < short.start.z,
			"flew %.2f m, reach %.2f" % [short_flown, short.reach])
	await _seconds(heave.cooldown_left + 0.3)
	_put(LANE_FLOOR)
	await _ticks(3)
	var strain: float = taln.toauma.strain
	var long: Dictionary = await _charged_throw(5.0)
	var long_flown: float = Vector2(long.at.x - long.start.x, long.at.z - long.start.z).length()
	# The far shot (spec v1.22): held long it crosses the map and stops at its edge.
	var edge: float = absf(map.map_bounds().position.y + Heave.BOUNDS_INSET - long.start.z)
	_check("Held long, the charge runs far past the overcharge's reach (%.1f m) to the map's edge (%.1f m), and the throw is the overcharge" % [heave.max_reach(), edge],
			is_equal_approx(heave.charge_limit(), tuning.heave_charge_max_reach) and absf(long.reach - edge) < 0.01
			and long.reach > heave.max_reach() * 2.0 and absf(long_flown - long.reach) < 1.5 and taln.toauma.strain > strain,
			"limit %.0f, reach %.2f, flew %.2f, Strain +%.2f" % [heave.charge_limit(), long.reach, long_flown, taln.toauma.strain - strain])
	var bounds: Rect2 = map.map_bounds()
	var window: Vector2 = root.get_visible_rect().size
	var rig_now: CameraRig = taln.loadout.camera_rig
	var fits: bool = not rig_now.orthographic or (long.size >= bounds.size.x / (window.x / window.y) and long.size >= bounds.size.y * sin(deg_to_rad(-rig_now.tuning.wide_pitch_deg)))
	_check("While it charges the camera pulls out to the whole map (%.0f x %.0f m)" % [bounds.size.x, bounds.size.y],
			long.wide and long.wide_weight > 0.99 and fits and short.wide,
			"wide %s, weight %.2f, view height %.1f m, orthographic %s" % [long.wide, long.wide_weight, long.size, rig_now.orthographic])
	await _seconds(1.0)
	_check("Landed, the camera comes back to Taln", not rig_now.wide_view and rig_now.wide_weight() < 0.2
			and Vector2(rig_now.global_position.x - taln.global_position.x, rig_now.global_position.z - taln.global_position.z).length() < 3.0,
			"wide %s, weight %.2f" % [rig_now.wide_view, rig_now.wide_weight()])
	_check("A far shot's arc stops rising at %.0f m" % tuning.heave_charge_apex_cap,
			long.speed <= sqrt(2.0 * taln.tuning.gravity * tuning.heave_charge_apex_cap) + 0.5,
			"fell at %.1f m/s (cap %.1f)" % [long.speed, sqrt(2.0 * taln.tuning.gravity * tuning.heave_charge_apex_cap)])
	var short_strike: Vector2 = _impact().strike_for(short.speed)
	var long_strike: Vector2 = _impact().strike_for(long.speed)
	_check("More power is a harder landing and a wider strike", long.speed > short.speed + 3.0 and long_strike.y > short_strike.y
			and long_strike.x > short_strike.x, "fall %.1f against %.1f m/s, strike %.1f against %.1f m" % [long.speed, short.speed, long_strike.y, short_strike.y])
	# The lie: the same shot from the high ground down onto the lane lands harder.
	await _seconds(heave.cooldown_left + 0.3)
	_put(LANE_FLOOR)
	await _ticks(3)
	var flat: Dictionary = await _charged_throw(0.6, -6.0)
	await _seconds(heave.cooldown_left + 0.3)
	_put(Vector3(11.0, 2.0, -10.0))
	await _ticks(5)
	var rig: CameraRig = taln.loadout.camera_rig
	rig.set_cursor_world(Vector3(0.0, 0.0, -10.0))
	var high: Dictionary = {"landed": false, "speed": 0.0}
	var on_landed := func(speed: float, _at: Vector3) -> void:
		if not high.landed:
			high.landed = true
			high.speed = speed
	_press(&"surge_2", true)
	for i in 600:
		await process_frame
		if heave.is_aiming():
			break
	await _seconds(0.6)
	rig.set_cursor_world(Vector3(0.0, 0.0, -10.0))
	await process_frame
	taln.landed.connect(on_landed)
	_press(&"surge_2", false)
	for i in 600:
		await physics_frame
		if high.landed:
			break
	_check("From the high ground the same shot lands harder", high.landed and high.speed > flat.speed + 0.5,
			"fall %.1f against %.1f m/s" % [high.speed, flat.speed])


# --- the landing's weight ---------------------------------------------------------

func _check_landing_weight() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	var weight: LandingWeight = map.get_node("LandingWeight")
	var ash: SwarmType = load(ASH_WALKER)
	var land_at: Vector3 = LANE_FLOOR + Vector3(0.0, 0.0, -8.0)
	var count: int = tuning.hit_stop_min_hits + 4
	for k in count:
		var r: float = 2.0 * sqrt((k + 0.5) / count)
		var a: float = k * 2.39996
		swarm.spawn(ash, land_at + Vector3(cos(a) * r, 0.0, sin(a) * r), 1.0, 1.0)
	swarm.set_frozen(true)
	var rig: CameraRig = taln.loadout.camera_rig
	rig.set_cursor_world(land_at)
	var landed: Array[float] = []
	var slowest: Array[float] = [1.0]
	taln.landed.connect(func(speed: float, _at: Vector3) -> void: landed.append(speed))
	_heave().try_cast()
	for i in 400:
		await physics_frame
		slowest[0] = minf(slowest[0], Engine.time_scale)
		if not landed.is_empty():
			break
	slowest[0] = minf(slowest[0], Engine.time_scale)
	var label: Label = weight.get("_label")
	var shown: bool = weight.count_left > 0.0 and label.text == UiText.LANDING_COUNT % weight.last_hits
	_check("A landing on %d walkers leaves a crater, shows its count and holds the world" % count,
			weight.last_hits == count and weight.crater_count() == 1 and shown and weight.hit_stops == 1
			and is_equal_approx(slowest[0], tuning.hit_stop_scale),
			"hits %d, craters %d, count '%s', hit-stops %d, time scale %.2f" % [weight.last_hits, weight.crater_count(), label.text, weight.hit_stops, slowest[0]])
	swarm.set_frozen(false)
	for i in 120:
		await process_frame
	_check("The world runs again after the hold", is_equal_approx(Engine.time_scale, 1.0), "time scale %.2f" % Engine.time_scale)
	await _seconds(tuning.crater_seconds + 0.5)
	_check("The crater fades in %.0f s and the count goes" % tuning.crater_seconds, weight.crater_count() == 0 and weight.count_left == 0.0,
			"craters %d, count left %.1f" % [weight.crater_count(), weight.count_left])


# --- the slice keeps its Heave ----------------------------------------------------

func _check_slice_unchanged() -> void:
	if is_instance_valid(map):
		map.queue_free()
		await _frames(1)
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	root.add_child(slice)
	var slice_taln: Taln = slice.get_node("Taln")
	await (slice.get_node("StationGround") as StationGround).ground_changed
	var heave := slice_taln.loadout.get_behavior(&"heave") as Heave
	_check("On the slice Heave still opens the aim view (no charge), and nothing there is a LaneMap",
			heave != null and not heave.charges() and not (slice is LaneMap)
			and slice.get_node_or_null("LandingWeight") == null and slice.get_node_or_null("Awareness") != null,
			"charges %s" % (heave.charges() if heave else false))
	slice.queue_free()
	await _frames(1)
