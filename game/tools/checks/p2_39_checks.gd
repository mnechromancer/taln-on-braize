extends SceneTree
## Automated checks for P2-39 (spec v1.50): the end of a held run on the lane
## map (the breaker cracks as its hold is worn, falls, and a light takes the
## lane before the end screen comes), and the camera going out to the whole map
## and back in even steps.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_39_checks.gd
## Exit code is the number of failed checks.

const MAP := "res://scenes/lane_map.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"

var failures: int = 0
var map: LaneMap
var lane: Region
var taln: Taln
var rig: CameraRig
var swarm: SwarmServer
var screen: BetweenRunScreen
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
	await _check_cracks()
	await _check_fall()
	await _check_press()
	await _check_by_hand()
	await _check_zoom()
	await _check_way_back()
	print("")
	print("MANUAL  How the fall feels: the stop, the breaker going down, the light on the lane, and how long it takes.")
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


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## A fresh lane map with no wave on the way and its outposts down.
func _fresh() -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	meta.set_aspect(&"meteor")
	map = (load(MAP) as PackedScene).instantiate()
	root.add_child(map)
	tuning = map.lane_tuning
	lane = map.regions[0]
	taln = map.get_node("Taln")
	rig = map.get_node("CameraRig")
	swarm = map.get_node("SwarmServer")
	screen = map.get_node("BetweenRunScreen")
	map.wave_left = 100000.0
	map.ally_left = 100000.0
	for outpost: LaneOutpost in map.outposts[lane]:
		outpost._wear(1.0e6)
	await _frames(3)


func _crowd() -> int:
	var ash: SwarmType = load(ASH_WALKER)
	var site: Vector3 = lane.site.global_position
	for k in 40:
		var along: float = (k + 0.5) / 40.0
		swarm.spawn(ash, Vector3(site.x + (k % 5 - 2) * 4.0, 0.0, lerpf(site.z + 4.0, map.well_position.z - 12.0, along)), 1.0, 1.0)
	return swarm.get_alive_count()


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(1)


# --- checks ----------------------------------------------------------------

func _check_cracks() -> void:
	await _fresh()
	var told: Array[int] = []
	map.breaker_cracked.connect(func(_lane: Region, thirds: int) -> void: told.append(thirds))
	var breaker: Node3D = map.breakers[lane]._body
	var stood: Vector3 = breaker.position
	map._wear(lane, tuning.breaker_hold_seconds * 0.2)
	var early: Array[int] = told.duplicate()
	var moved: float = 0.0
	map._wear(lane, tuning.breaker_hold_seconds * 0.2)
	for i in 20:
		await process_frame
		moved = maxf(moved, breaker.position.distance_to(stood))
	await _frames(40)
	var back: bool = breaker.position.is_equal_approx(stood)
	map._wear(lane, tuning.breaker_hold_seconds * 0.3)
	_check("As each third of its hold goes the breaker shakes, and stands still again",
			early.is_empty() and told == [1, 2] and moved > 0.05 and back and breaker.rotation.x < -0.05 and not map.fall.active,
			"thirds told %s, moved %.2f m, back %s, leaning %.2f" % [told, moved, back, breaker.rotation.x])


func _check_fall() -> void:
	await _fresh()
	var stood: int = _crowd()
	var kills: int = map.kills
	var breaker: LaneBreaker = map.breakers[lane]
	map._wear(lane, 1.0e6)
	var stats: int = Cycle.director().summary().kills
	await _frames(2)
	_check("The run is held on the frame the breaker falls, and the end screen waits",
			Cycle.director().outcome == Cycle.Outcome.HELD and map.fall.active and not screen.is_open and not paused,
			"outcome %d, falling %s, screen %s" % [Cycle.director().outcome, map.fall.active, screen.is_open])
	var hurt: float = taln.health.damage(50.0, Damage.Type.KINETIC)
	_check("Nothing harms him meanwhile, and he can't act", hurt <= 0.0 and taln.control_locked and swarm.is_frozen(), "hurt %.0f" % hurt)
	var left_half: int = -1
	var weight: float = 0.0
	var titled: bool = false
	var frames: int = 0
	while map.fall.active and frames < 1200:
		await process_frame
		frames += 1
		weight = maxf(weight, rig.wide_weight())
		titled = titled or map.fall._title.visible
		if left_half < 0 and map.fall.front > 0.55:
			left_half = swarm.get_alive_count()
	_check("The breaker goes into the ground and the camera shows the whole lane", breaker.sunk() > tuning.fall_depth * 0.9
			and not breaker.visible and weight > 0.99 and titled, "sunk %.1f m, view %.2f" % [breaker.sunk(), weight])
	_check("The light takes the lane from the breaker down, all of it", stood >= 40 and left_half > 5 and left_half < stood - 5
			and swarm.get_alive_count() == 0, "%d stood, %d at half way, %d after" % [stood, left_half, swarm.get_alive_count()])
	await _frames(2)
	_check("What it takes isn't counted as his", map.kills == kills and screen.stats.kills == stats, "%d and %d kills" % [map.kills, screen.stats.kills])
	_check("Then the end screen comes, once, and the game stands", screen.is_open and paused and is_equal_approx(Engine.time_scale, 1.0)
			and screen._title.text == UiText.OUTCOME_HELD, "open %s, paused %s, after %.1f s" % [screen.is_open, paused, map.fall.elapsed])
	_check("It takes as long as it is tuned to", absf(map.fall.elapsed - map.fall.length()) < 0.2 and map.fall.length() < 6.0,
			"%.2f of %.2f s" % [map.fall.elapsed, map.fall.length()])


func _check_press() -> void:
	await _fresh()
	map._wear(lane, 1.0e6)
	await _press(&"surge_1")
	var early: bool = map.fall.active and not map.fall._skipped
	while map.fall.elapsed < tuning.fall_skip_after + 0.1:
		await process_frame
	await _press(&"surge_1")
	var frames: int = 0
	while map.fall.active and frames < 120:
		await process_frame
		frames += 1
	_check("A press cuts it short, but not the one he was making as it fell", early and screen.is_open and map.fall._skipped and frames < 40,
			"early one ignored %s, screen after %d frames" % [early, frames])


func _check_by_hand() -> void:
	await _fresh()
	Cycle.director().end_cycle(Cycle.Outcome.HELD)
	var by_hand: bool = screen.is_open
	await _fresh()
	Cycle.director().end_cycle(Cycle.Outcome.CLOSED)
	_check("With a breaker standing, or the run closed, the screen comes at once", by_hand and screen.is_open and not map.fall.active,
			"%s, %s" % [by_hand, screen.is_open])


func _check_zoom() -> void:
	await _fresh()
	rig.position = taln.global_position
	await _frames(30)
	var near: float = rig.view_camera().size
	for out: bool in [true, false]:
		if out:
			rig.begin_wide_view(map.map_bounds())
		else:
			rig.end_wide_view()
		var most: float = 0.0
		var steps: Array[float] = []
		var was: float = rig.view_camera().size
		var one_way: bool = true
		for i in 60:
			await process_frame
			var now: float = rig.view_camera().size
			var step: float = log(now / was) / log(2.0)
			one_way = one_way and (step >= -0.001 if out else step <= 0.001)
			most = maxf(most, absf(step))
			steps.append(step)
			was = now
		var jump: float = 0.0
		for i in steps.size() - 1:
			jump = maxf(jump, absf(steps[i + 1] - steps[i]))
		var there: bool = rig.wide_weight() > 0.999 if out else absf(was - near) < 0.2
		_check("The camera goes %s in even steps, and gets there" % ["out to the whole map" if out else "back to him"],
				one_way and there and most < 0.16 and jump < 0.02,
				"at most x%.3f a frame, changing by x%.3f, %.1f m high at the end" % [pow(2.0, most), pow(2.0, jump), was])


## A long throw: the view is most of the way back on him when he lands.
func _check_way_back() -> void:
	await _fresh()
	taln.global_position = map.well_position + Vector3(0.0, 0.0, -12.0)
	await _frames(20)
	var heave := taln.loadout.get_behavior(&"heave") as Heave
	rig.set_cursor_world(taln.global_position + Vector3(0.0, 0.0, -40.0))
	var at_landing: Array[float] = []
	taln.landed.connect(func(_speed: float, _at: Vector3) -> void: at_landing.append(rig.wide_weight()))
	var down := InputEventAction.new()
	down.action = &"surge_2"
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(150)
	var held: float = rig.wide_weight()
	var up := InputEventAction.new()
	up.action = &"surge_2"
	Input.parse_input_event(up)
	var highest: float = 0.0
	for i in 240:
		await process_frame
		if taln.airborne and taln.velocity.y > 0.0:
			highest = maxf(highest, rig.wide_weight())
		if not at_landing.is_empty():
			break
	_check("Thrown far, the whole map stays while he rises and is nearly gone as he lands", held > 0.99 and highest > 0.99
			and at_landing.size() == 1 and at_landing[0] < 0.5 and not heave._wide,
			"held %.2f, rising %.2f, landing %s" % [held, highest, at_landing])
