extends SceneTree
## Automated checks for P2-38 (spec v1.47, a test, off by default): before a
## run on the lane map the camera comes down the lane from the breaker to Taln
## and names what it passes; nothing moves until it is over, and a press ends it.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_38_checks.gd
## Exit code is the number of failed checks.

const MAP := "res://scenes/lane_map.tscn"

var failures: int = 0
var map: LaneMap
var lane: Region
var taln: Taln
var rig: CameraRig
var hud: Hud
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
	await _check_way()
	await _check_still()
	await _check_press()
	await _check_again()
	print("")
	print("MANUAL  Whether the look helps, whether it is too long, and how the way back to Taln feels.")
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


## A fresh lane map with the look on or off, as a run begins.
func _fresh(on: bool) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	meta.set_aspect(&"meteor")
	map = (load(MAP) as PackedScene).instantiate()
	tuning = map.lane_tuning
	tuning.first_look_on = on
	root.add_child(map)
	lane = map.regions[0]
	taln = map.get_node("Taln")
	rig = map.get_node("CameraRig")
	hud = map.get_node("Hud")
	await _ticks(3)


func _press(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
	await _ticks(2)


## Where the rig frames the ground, along the lane.
func _framed() -> float:
	return rig.global_position.z


# --- checks ----------------------------------------------------------------

func _check_off() -> void:
	var saved: LaneTuning = load("res://data/tuning/lane_tuning.tres")
	_check("it is off as saved", not saved.first_look_on, str(saved.first_look_on))
	await _fresh(false)
	_check("off: a run begins at Taln, at once", not map.is_looking() and map.first_look == null and hud.visible and not taln.frozen
			and absf(_framed() - taln.global_position.z) < 10.0, "camera %.0f, Taln %.0f" % [_framed(), taln.global_position.z])


func _check_way() -> void:
	await _fresh(true)
	var look: FirstLook = map.first_look
	var site: float = lane.site.global_position.z
	_check("on: it begins at the breaker", map.is_looking() and absf(_framed() - site) < tuning.first_look_lift + 1.0,
			"camera %.1f, breaker %.1f" % [_framed(), site])
	_check("farther off than in play", is_equal_approx(rig._elsewhere_times(), tuning.first_look_zoom), "x%.2f" % rig._elsewhere_times())
	_check("no cursor ring in the picture", not rig._reticle.visible, str(rig._reticle.visible))
	var names: Array[String] = []
	var framed: Array[float] = []
	var words_fit: bool = true
	while map.is_looking():
		if look.at_stop() == names.size() and look.elapsed - look.at_stop() * tuning.first_look_stop_seconds > tuning.first_look_glide_seconds + 0.5:
			names.append(look._name.text)
			framed.append(_framed())
			words_fit = words_fit and not look._line.text.is_empty()
		await physics_frame
	var expected: Array[String] = [UiText.LOOK_BREAKER[0], UiText.LOOK_OUTPOSTS[0], UiText.LOOK_RINGS[0], UiText.LOOK_WELL[0]]
	_check("it names the breaker, the outposts, the rings and the Well, in that order", names == expected and words_fit, str(names))
	var down: bool = framed.size() == 4
	for i in range(1, framed.size()):
		down = down and framed[i] > framed[i - 1] + 5.0
	_check("each nearer the Well than the last", down, str(framed.map(func(z: float) -> int: return roundi(z))))
	await _seconds(1.5)
	_check("then the camera is back on Taln as in play", absf(_framed() - taln.global_position.z) < 10.0 and is_equal_approx(rig._elsewhere_times(), 1.0),
			"camera %.1f, Taln %.1f, x%.2f" % [_framed(), taln.global_position.z, rig._elsewhere_times()])


func _check_still() -> void:
	await _fresh(true)
	await (map.get_node("StationGround") as StationGround).ground_changed
	var due: float = map.wave_left
	var stood: Vector3 = taln.global_position
	Input.action_press("move_forward")
	await _seconds(2.0)
	_check("no wave comes nearer and no construct leaves meanwhile", map.is_looking() and is_equal_approx(map.wave_left, due) and map.allies(lane).is_empty(),
			"wave in %.1f s, was %.1f; %d constructs" % [map.wave_left, due, map.allies(lane).size()])
	_check("Taln stands", taln.global_position.distance_to(stood) < 0.05, "%.2f m" % taln.global_position.distance_to(stood))
	_check("and the HUD is away", not hud.visible, str(hud.visible))
	map.first_look.finish()
	await _seconds(1.0)
	Input.action_release("move_forward")
	_check("over: he walks, the clock runs, the HUD is back", taln.global_position.distance_to(stood) > 2.0 and map.wave_left < due and hud.visible,
			"%.1f m, wave in %.1f s" % [taln.global_position.distance_to(stood), map.wave_left])


func _check_press() -> void:
	await _fresh(true)
	await (map.get_node("StationGround") as StationGround).ground_changed
	var told: Array = []
	map.looked.connect(func(seconds: float, skipped: bool) -> void: told.append([seconds, skipped]))
	await _seconds(0.5)
	await _press(&"surge_1", true)
	_check("a press ends it", not map.is_looking() and told.size() == 1 and told[0][1], str(told))
	await _press(&"surge_1", false)
	await _seconds(0.5)
	var cairn: SkillBehavior = taln.loadout.get_behavior(&"cairn")
	_check("and does nothing else: no Cairn is cast", cairn.cooldown_left <= 0.0, "%.1f s of its cooldown left" % cairn.cooldown_left)
	await _press(&"surge_1", true)
	await _press(&"surge_1", false)
	_check("the next press casts it", cairn.cooldown_left > 0.0, "%.1f s of its cooldown left" % cairn.cooldown_left)


func _check_again() -> void:
	await _fresh(true)
	map.first_look.finish()
	await _ticks(2)
	map.reset_for_cycle()
	await _ticks(2)
	_check("the next run begins with it again", map.is_looking() and map.first_look.at_stop() == 0, "stop %d" % map.first_look.at_stop())
