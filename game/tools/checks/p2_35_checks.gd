extends SceneTree
## Automated checks for P2-35 (spec v1.42, a test, off by default): a full bar
## of Agony on the lane map makes Meteor's next held Heave a falling star.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_35_checks.gd
## Exit code is the number of failed checks.

const MAP := "res://scenes/lane_map.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const LANE_FLOOR := Vector3(0.0, 0.0, -10.0)

var failures: int = 0
var map: LaneMap
var taln: Taln
var swarm: SwarmServer
var tuning: LaneTuning
var meta: MetaState


func _initialize() -> void:
	meta = Meta.state()
	meta.redirect("user://checks_meta.json")
	meta.wipe()
	Telemetry.recorder().enabled = false
	_run.call_deferred()


func _run() -> void:
	print("")
	await _check_off()
	await _check_ready()
	await _check_fall()
	await _check_outpost()
	await _check_kept()
	await _check_other_kit()
	print("")
	print("MANUAL  The star's look: the light he carries, the fall, the fire on the ground; how it feels to point one.")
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


func _seconds(seconds: float) -> void:
	await _ticks(roundi(seconds * 60.0))


## A fresh lane map with the star on or off, Taln on the lane, and no wave due.
func _fresh(on: bool, aspect: StringName = &"meteor") -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	meta.set_aspect(aspect)
	map = (load(MAP) as PackedScene).instantiate()
	map.allies_on = false
	tuning = map.lane_tuning
	tuning.star_on = on
	root.add_child(map)
	taln = map.get_node("Taln")
	swarm = map.get_node("SwarmServer")
	await (map.get_node("StationGround") as StationGround).ground_changed
	map.wave_left = 100000.0
	_put(LANE_FLOOR)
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
	return taln.loadout.get_behavior(&"heave") as Heave


func _fill() -> void:
	taln.agony.add(taln.agony.tuning.meter_max, &"debug")


## Holds Heave until it aims, points at, lets go, and waits for the landing.
func _throw(at: Vector3) -> Dictionary:
	var out: Dictionary = {"landed": false, "at": Vector3.ZERO, "speed": 0.0, "seconds": 0.0, "held": 0.0, "wide": false, "ring": 0.0}
	var rig: CameraRig = taln.loadout.camera_rig
	var heave: Heave = _heave()
	var on_landed := func(speed: float, where: Vector3) -> void:
		if not out.landed:
			out.landed = true
			out.at = where
			out.speed = speed
	_press(&"surge_2", true)
	for i in 120:
		await process_frame
		if heave.is_aiming():
			break
	rig.set_cursor_world(at)
	for i in 6:
		await process_frame
	rig.set_cursor_world(at)
	await process_frame
	out.held = heave._charge_time
	out.notice = (map.get_node("Hud") as Hud)._notice_left
	out.wide = rig.wide_view
	out.reach = heave.aim_reach
	out.over = heave.is_overcharge(heave.aim_reach)
	taln.landed.connect(on_landed)
	_press(&"surge_2", false)
	for i in 600:
		await physics_frame
		out.seconds += 1.0 / 60.0
		if out.landed:
			break
	taln.landed.disconnect(on_landed)
	return out


# --- checks ------------------------------------------------------------------

func _check_off() -> void:
	var saved: LaneTuning = load("res://data/tuning/lane_tuning.tres")
	_check("It is off in the tuning file", not saved.star_on, "star_on %s" % saved.star_on)
	await _fresh(false)
	var banked: int = meta.banked_agony
	_fill()
	await _ticks(5)
	_check("Off, nothing changes: a full bar banks itself and Heave has no star", not map.star.on and not map.star.ready_to_fall
			and not _heave().star_ready and taln.agony.value < 1.0 and meta.banked_agony == banked + 1 and is_equal_approx(taln.agony.gain_mult, 1.0),
			"bar %.0f, banked %d" % [taln.agony.value, meta.banked_agony - banked])
	_check("Off, the waves are their usual size", _walkers() == roundi(tuning.wave_size * tuning.wave_scale), "%d walkers" % _walkers())


## Walkers in the first wave, as the map sends it and the HUD tells it.
func _walkers() -> int:
	return tuning.walkers_in(0)


func _check_ready() -> void:
	var usual: Dictionary = tuning.foes_in(3)
	await _fresh(true)
	var bigger: Dictionary = tuning.foes_in(3)
	_check("On, every wave is %.2f times as big, walkers and the others alike" % tuning.star_wave_scale, tuning.star_wave_scale > 1.0
			and _walkers() == roundi(tuning.wave_size * tuning.wave_scale * tuning.star_wave_scale)
			and usual.keys().all(func(id: StringName) -> bool: return bigger[id] >= usual[id]) and bigger != usual,
			"%d walkers, %s for %s" % [_walkers(), bigger, usual])
	taln.agony.add(10.0, &"debug")
	_check("On, Agony comes %.0f times as fast" % tuning.star_agony_mult, tuning.star_agony_mult > 1.0
			and absf(taln.agony.value - 10.0 * tuning.star_agony_mult) < 1.0, "10 gave %.0f" % taln.agony.value)
	_check("No star before the bar is full", not map.star.ready_to_fall and not _heave().star_ready, "bar %.0f" % taln.agony.value)
	_fill()
	await _ticks(30)
	var hud: Hud = map.get_node("Hud")
	_check("A full bar stays full, no menu opens, and the star waits", map.star.ready_to_fall and taln.agony.is_locked and not paused
			and taln.agony.value >= taln.agony.tuning.meter_max, "bar %.0f, paused %s" % [taln.agony.value, paused])
	_check("The HUD says so: a notice, and Heave's row", hud._notice.text == UiText.NOTICE_STAR % UiText.SURGE_KEYS[1]
			and hud._surge_names[1].text.contains("star"), "%s / %s" % [hud._notice.text, hud._surge_names[1].text])


func _check_fall() -> void:
	var at := Vector3(2.0, 0.0, -48.0)
	var ids_before: int = swarm.get_alive_count()
	for i in 24:
		var turn: float = TAU * i / 24.0
		# Up the lane of it: they walk to the Well while he flies.
		swarm.spawn(load(ASH_WALKER), at + Vector3(cos(turn) * 6.0, 0.0, sin(turn) * 5.0 - 8.0), 1.0, 1.0)
	await _ticks(2)
	var many: int = swarm.get_alive_count() - ids_before
	var strain: float = taln.toauma.strain
	(map.get_node("Hud") as Hud)._notice_left = 5.0
	var hits: Array[int] = [0]
	map.star.fell.connect(func(_at: Vector3, count: int) -> void: hits[0] = count)
	var out: Dictionary = await _throw(at)
	var missed: float = Vector2(out.at.x - at.x, out.at.z - at.z).length()
	_check("Held, the landing goes straight to the cursor, %.0f m off, with no charge" % LANE_FLOOR.distance_to(at),
			is_zero_approx(out.held) and out.wide and absf(out.reach - LANE_FLOOR.distance_to(at)) < 0.5, "charged %.2f s, reach %.1f, whole map %s" % [out.held, out.reach, out.wide])
	_check("The notice is off the lane while he points", out.notice == 0.0, "%.1f s left" % out.notice)
	_check("He lands there", out.landed and missed < 1.5, "%.2f m off after %.2f s" % [missed, out.seconds])
	_check("It comes down hard and quick", out.speed > 40.0 and out.seconds < 2.5, "%.0f m/s, %.2f s" % [out.speed, out.seconds])
	_check("It is no overcharge and costs no Strain", not out.over and is_equal_approx(taln.toauma.strain, strain), "Strain +%.2f" % (taln.toauma.strain - strain))
	await _ticks(4)
	_check("It strikes everything within %.0f m" % tuning.star_radius, many >= 20 and hits[0] >= many - 4, "%d of %d" % [hits[0], many])
	_check("The bar is empty and the next Heave is a plain one", taln.agony.value < 60.0 and not taln.agony.is_locked and not _heave().star_ready
			and not map.star.falling and _impact().star_strike == Vector2.ZERO, "bar %.0f" % taln.agony.value)
	_check("The ground burns for %.0f s" % tuning.star_burn_seconds, map.star.burn_left > tuning.star_burn_seconds - 0.5 and map.star._fire.visible, "%.1f s left" % map.star.burn_left)
	var told: Label = (map.get_node("LandingWeight") as LandingWeight).get("_label")
	_check("Under the count it says whom the fire burns", told.text == UiText.STAR_COUNT % hits[0], told.text.replace("\n", " / "))
	swarm.set_frozen(true)
	var whole: float = taln.health.current
	await _seconds(1.0)
	_check("It doesn't burn him", taln.health.current == whole and taln.global_position.distance_to(map.star.burning_at) < tuning.star_burn_radius, "Health %.0f of %.0f" % [taln.health.current, whole])
	swarm.set_frozen(false)
	var burnt: Array[int] = [0]
	for i in 6:
		swarm.spawn(load(ASH_WALKER), at + Vector3(3.0, 0.0, i - 3.0), 1.0, 1.0)
	await _ticks(2)
	_put(Vector3(16.0, 2.0, 0.0))
	burnt[0] = swarm.get_alive_count()
	await _seconds(4.0)
	var burnt_told: Array[String] = [""]
	map.star.burnt_out.connect(func() -> void: burnt_told[0] = (map.get_node("Hud") as Hud)._notice.text)
	_check("What walks into the fire burns", swarm.get_alive_count() < burnt[0], "%d of them left of %d" % [swarm.get_alive_count(), burnt[0]])
	await _seconds(tuning.star_burn_seconds - 3.0)
	_check("Then it goes out", map.star.burn_left == 0.0 and not map.star._fire.visible, "%.1f s left" % map.star.burn_left)
	_check("After the first of a run the HUD says how the bar fills again", map.star.fallen == 1
			and burnt_told[0] == UiText.NOTICE_STAR_AGAIN, burnt_told[0])


func _impact() -> Impact:
	return taln.loadout.get_behavior(&"impact") as Impact


func _check_outpost() -> void:
	await _fresh(true)
	var outpost: LaneOutpost = map.front_outpost(map.regions[0])
	var full: float = outpost.hp
	_fill()
	await _ticks(3)
	var shut: Dictionary = await _throw(outpost.global_position + Vector3(0.0, 0.0, 2.0))
	await _ticks(3)
	_check("A closed outpost still takes nothing", shut.landed and is_equal_approx(outpost.hp, full), "%.0f of %.0f" % [outpost.hp, full])
	await _seconds(_heave().cooldown_left + 0.3)
	_put(outpost.global_position + Vector3(0.0, 0.0, 20.0))
	map._send_allies(map.regions[0])
	for ally in map.allies(map.regions[0]):
		ally._next = ally.waypoints.size()
		ally.global_position = outpost.global_position + Vector3(0.0, 0.0, 3.0)
	await _ticks(5)
	_fill()
	await _ticks(3)
	outpost.rest_left = tuning.outpost_land_rest
	var before: float = outpost.hp
	var wore: Array[float] = []
	outpost.worked.connect(func(_o: LaneOutpost, amount: float) -> void: wore.append(amount))
	var open: bool = outpost.open
	var on_it: Dictionary = await _throw(outpost.global_position + Vector3(0.0, 0.0, 1.0))
	await _ticks(2)
	_check("On an open one it counts for %.0f landings, resting or not" % tuning.star_outpost_worth, open and on_it.landed
			and wore.size() == 1 and wore[0] > tuning.outpost_land_wear * (tuning.star_outpost_worth - 1.0),
			"wore %s of %.0f, a landing is worth up to %.0f" % [wore, before, tuning.outpost_land_wear])


func _check_kept() -> void:
	await _fresh(true)
	_fill()
	await _ticks(3)
	_press(&"surge_2", true)
	await process_frame
	_press(&"surge_2", false)
	await _seconds(1.5)
	_check("A tap is a plain Heave and keeps the star", map.star.ready_to_fall and _heave().star_ready and taln.agony.is_locked, "bar %.0f" % taln.agony.value)
	await _seconds(_heave().cooldown_left + 0.3)
	_press(&"surge_2", true)
	for i in 120:
		await process_frame
		if _heave().is_aiming():
			break
	var aimed: Vector2 = _impact().star_strike
	_heave().cancel_aim()
	_press(&"surge_2", false)
	await _ticks(3)
	_check("Called off, it is kept too", aimed.y > 0.0 and map.star.ready_to_fall and _impact().star_strike == Vector2.ZERO and not map.star.falling, "ring %.0f m while aimed" % aimed.y)
	var banked: int = meta.banked_agony
	Cycle.director().end_cycle(Cycle.Outcome.HELD, true)
	_check("Unspent when the cycle ends, the bar banks after all", meta.banked_agony == banked + 1, "banked %d" % (meta.banked_agony - banked))
	map.reset_for_cycle()
	await _ticks(3)
	_check("A new cycle starts without one", not map.star.ready_to_fall and map.star.burn_left == 0.0, "ready %s" % map.star.ready_to_fall)


func _check_other_kit() -> void:
	await _fresh(true, &"earthshaper")
	_fill()
	await _ticks(5)
	var catalysis: Catalysis = map.get_node("Catalysis")
	_check("The Earthshaper, with a catalyst and no Heave, is asked to Welcome it as before", _heave() == null and not map.star.ready_to_fall
			and catalysis.state == Catalysis.State.PROMPT and is_equal_approx(taln.agony.gain_mult, 1.0)
			and _walkers() == roundi(tuning.wave_size * tuning.wave_scale), "state %d, %d walkers" % [catalysis.state, _walkers()])
	catalysis.force_bank()
