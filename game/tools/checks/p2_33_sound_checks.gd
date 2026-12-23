extends SceneTree
## P2-33's sound (spec v1.31): the lane's sounds, their files, levels and loops,
## and what plays each, run headless against scenes/lane_map.tscn at a fixed
## 60 fps. Prints PASS/FAIL per check and exits with the number of failures.
## Meta state goes to user://checks_meta.json. Nobody listens here: that the
## right sound is asked for at the right moment is checked, not how it sounds.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_33_sound_checks.gd

const MAP := "res://scenes/lane_map.tscn"
const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## On the high ground east of the lane, out of the wave's way.
const HIGH := Vector3(24.0, 2.0, -20.0)
const LANE_FLOOR := Vector3(0.0, 0.0, -10.0)
const LOOPED: Array[StringName] = [&"charge", &"swarm", &"place"]

var map: LaneMap
var taln: Taln
var swarm: SwarmServer
var sounds: LaneSounds
var meta: Meta
## What was played since _listen: {cue, gain, pitch, side}.
var log_: Array[Dictionary] = []
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(&"meteor")
	_check_files()
	await _check_scene()
	await _check_taln()
	await _check_lane()
	await _check_fall()
	await _check_dead()
	await _check_places()
	await _check_beds()
	await _check_voices()
	await _check_off()
	print("")
	print("MANUAL  How any of it sounds: the takes, their levels against each other, a full wave at the Well.")
	print("")
	if is_instance_valid(map):
		map.queue_free()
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


func _seconds(seconds: float) -> void:
	await _ticks(roundi(seconds * 60.0))


## A fresh lane map with no wave coming and no constructs.
func _fresh(at: Vector3 = HIGH) -> void:
	paused = false
	if is_instance_valid(map):
		map.queue_free()
		await _frames(1)
	map = (load(MAP) as PackedScene).instantiate()
	map.allies_on = false
	root.add_child(map)
	taln = map.get_node("Taln")
	swarm = map.get_node("SwarmServer")
	sounds = map.get_node("LaneSounds")
	sounds.played.connect(func(cue: StringName, gain: float, pitch: float, side: float) -> void:
		log_.append({"cue": cue, "gain": gain, "pitch": pitch, "side": side}))
	await (map.get_node("StationGround") as StationGround).ground_changed
	map.wave_left = 100000.0
	_put(at)
	await _seconds(0.5)
	log_.clear()


func _put(at: Vector3) -> void:
	taln.global_position = at
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _of(cue: StringName) -> Array[Dictionary]:
	return log_.filter(func(one: Dictionary) -> bool: return one.cue == cue)


func _cues() -> Array[StringName]:
	var out: Array[StringName] = []
	for one in log_:
		if one.cue not in out:
			out.append(one.cue)
	return out


# --- the files ------------------------------------------------------------------

func _check_files() -> void:
	var tuning: LaneSoundTuning = load("res://data/tuning/lane_sound_tuning.tres")
	var picks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../art/sound/lane/picks.json"))
	var keys: Array[StringName] = LaneSounds.STREAMS.keys()
	var wrong: Array[StringName] = []
	for cue in keys:
		var stream := LaneSounds.STREAMS[cue] as AudioStreamWAV
		var loops: bool = stream != null and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
		if stream == null or stream.get_length() < 0.1 or loops != (cue in LOOPED) or not tuning.levels.has(cue) \
				or not picks.has(String(cue)) or (cue not in LaneSounds.BEDS and not LaneSounds.WORTH.has(cue)):
			wrong.append(cue)
	_check("Every sound has its file, its pick and its level, and only the held ones loop",
			wrong.is_empty() and picks.size() == keys.size() and tuning.levels.size() == keys.size(), "%d sounds, wrong %s" % [keys.size(), wrong])
	var charge := LaneSounds.STREAMS[&"charge"] as AudioStreamWAV
	_check("Winding up swells once, then holds on its last half second",
			charge.loop_begin / float(charge.mix_rate) > tuning.charge_swell * tuning.charge_pitch and charge.loop_end > charge.loop_begin,
			"loops %.2f to %.2f s" % [charge.loop_begin / float(charge.mix_rate), charge.loop_end / float(charge.mix_rate)])
	var bus: int = AudioServer.get_bus_index(LaneSounds.BUS)
	_check("The Lane bus is there, held under a ceiling", bus > 0 and AudioServer.get_bus_effect_count(bus) == 2
			and AudioServer.get_bus_effect(bus, 1) is AudioEffectHardLimiter, "bus %d" % bus)


func _check_scene() -> void:
	await _fresh()
	var slice: Node = (load(SLICE) as PackedScene).instantiate()
	_check("The lane map has its sounds and the slice has none", sounds != null and slice.get_node_or_null("LaneSounds") == null, "")
	slice.free()
	await _seconds(1.0)
	_check("Nothing happens, nothing plays but the place", log_.is_empty() and sounds.bed_gain(&"place") > 0.95
			and sounds.bed_gain(&"swarm") < 0.05, "played %s, place %.2f, swarm %.2f" % [_cues(), sounds.bed_gain(&"place"), sounds.bed_gain(&"swarm")])


# --- Taln -------------------------------------------------------------------------

func _check_taln() -> void:
	await _fresh(LANE_FLOOR)
	(taln.loadout.camera_rig as CameraRig).set_cursor_world(LANE_FLOOR + Vector3(0.0, 0.0, -6.0))
	var falls: Array[float] = []
	taln.landed.connect(func(speed: float, _at: Vector3) -> void: falls.append(speed))
	_press(&"surge_2", true)
	await _seconds(1.2)
	var winding: Array[StringName] = _cues()
	var held: bool = sounds._charge != null
	var loud: float = sounds._charge.volume_db if held else -INF
	await _seconds(0.5)
	_check("Held, he winds up: once, and louder as it goes", winding == ([&"charge"] as Array[StringName]) and held
			and sounds._charge.volume_db > loud, "%s, %.1f then %.1f dB" % [winding, loud, sounds._charge.volume_db if sounds._charge else 0.0])
	_press(&"surge_2", false)
	await _ticks(6)
	_check("Let go, the winding up stops and the throw is heard", sounds._charge == null and _of(&"throw").size() == 1, str(_cues()))
	for i in 600:
		if not falls.is_empty():
			break
		await physics_frame
	await _frames(2)
	_check("He lands and it is heard once", _of(&"land").size() == 1 and falls.size() == 1, "%s, fell at %.1f m/s" % [_cues(), falls[0] if falls else 0.0])
	log_.clear()
	taln.landed.emit(8.0, taln.global_position)
	await _frames(2)
	taln.landed.emit(23.7, taln.global_position)
	await _frames(2)
	taln.landed.emit(2.0, taln.global_position)
	await _frames(2)
	var lands: Array[Dictionary] = _of(&"land")
	_check("A longer fall lands louder and lower; stepping off a ledge makes no sound", lands.size() == 2
			and lands[1].gain > lands[0].gain and lands[1].pitch < lands[0].pitch, str(lands))
	log_.clear()
	map._on_struck(5.0, LaneMap.BY_SWARM)
	map._on_struck(5.0, LaneMap.BY_SWARM)
	await _seconds(sounds.tuning.hurt_gap + 0.1)
	map._on_struck(5.0, LaneMap.BY_OUTPOST)
	_check("Being struck is heard, and a crowd's blows of one moment as one", _of(&"hurt").size() == 2, str(_cues()))
	log_.clear()
	taln.health.damage(100000.0, Damage.Type.KINETIC)
	await _seconds(0.3)
	_check("Going down is heard", _of(&"gone").size() == 1, str(_cues()))


# --- the lane ---------------------------------------------------------------------

func _check_lane() -> void:
	await _fresh()
	map.wave_left = 0.0
	await _ticks(5)
	_check("A wave setting out is heard once", _of(&"wave").size() == 1, str(_cues()))
	await _fresh()
	var near: LaneOutpost = map.front_outpost(map.regions[0])
	_put(near.global_position + Vector3(0.0, 0.0, 4.0))
	var marks: Array[float] = []
	var hits: Array[float] = []
	map.guard_marked.connect(func(_at: Vector3) -> void: marks.append(Engine.get_physics_frames() / 60.0))
	map.taln_struck.connect(func(_by: StringName, _amount: float) -> void: hits.append(Engine.get_physics_frames() / 60.0))
	await _seconds(map.lane_tuning.guard_interval + map.lane_tuning.guard_windup + 0.3)
	var strikes: Array[Dictionary] = _of(&"strike")
	var lands_in: float = LaneSounds.STRIKE_LANDS / strikes[0].pitch if strikes else 0.0
	_check("An outpost marking the ground is heard, and its strike lands with the blow", strikes.size() == 1 and hits.size() == 1
			and absf(hits[0] - marks[0] - lands_in) < 0.05, "sounds in %.2f s, struck in %.2f s" % [lands_in, hits[0] - marks[0] if hits and marks else -1.0])
	log_.clear()
	near._wear(near.hp)
	await _frames(2)
	_check("An outpost falling is heard", _of(&"fell").size() == 1, str(_cues()))
	log_.clear()
	var spot: SetupSpot = map.spots[0]
	spot._raise(1)
	spot.raised.emit(spot)
	var raised: int = _of(&"raise").size()
	spot.standing.take_damage(100000.0)
	await _frames(2)
	_check("Something built, and something built falling, are heard", raised >= 1 and _of(&"broke").size() == 1, str(_cues()))
	log_.clear()
	map.heart.take_damage(10.0)
	map.heart.take_damage(10.0)
	await _seconds(sounds.tuning.well_gap + 0.1)
	map.heart.take_damage(10.0)
	_check("The Well being hit is heard whole, from anywhere, at most every %.1f s" % sounds.tuning.well_gap,
			_of(&"well").size() == 2 and _of(&"well").all(func(one: Dictionary) -> bool: return one.gain == 1.0 and one.side == 0.0), str(_of(&"well")))


# --- the breaker ------------------------------------------------------------------

func _check_fall() -> void:
	await _fresh()
	var lane: Region = map.regions[0]
	var hold: float = map.lane_tuning.breaker_hold_seconds
	map._wear(lane, hold * 0.3)
	var early: int = _of(&"crack").size()
	map._wear(lane, hold * 0.1)
	map._wear(lane, hold * 0.3)
	var cracks: Array[Dictionary] = _of(&"crack")
	_check("The breaker is heard to crack as each third of its hold goes, the second lower", early == 0 and cracks.size() == 2
			and cracks[1].pitch < cracks[0].pitch, str(cracks))
	log_.clear()
	map._wear(lane, hold)
	await _frames(2)
	var fell: int = _of(&"fell").size()
	var before: int = _of(&"light").size()
	var set_out: float = -1.0
	var quiet: float = 1.0
	while map.fall.active and map.fall.front < 1.0:
		await process_frame
		if set_out < 0.0 and not _of(&"light").is_empty():
			set_out = map.fall.elapsed
		quiet = minf(quiet, sounds.bed_gain(&"place"))
	var reached: float = map.fall.elapsed
	var lights: Array[Dictionary] = _of(&"light")
	var lands_in: float = LaneSounds.LIGHT_LANDS / lights[0].pitch if lights else 0.0
	_check("It falls, and the light's sound sets out with the light and lands as it reaches the Well", fell == 1 and before == 0
			and lights.size() == 1 and absf(reached - set_out - lands_in) < 0.05, "sounds in %.2f s, there in %.2f s" % [lands_in, reached - set_out])
	_check("The place is held down while it falls", quiet < sounds.tuning.fall_share + 0.05, "%.2f" % quiet)
	await _fresh()
	map._wear(map.regions[0], 1.0e6)
	while map.fall.active and map.fall.front < 0.2:
		await process_frame
	var on: int = sounds.sounding(&"light")
	_press(&"ui_accept", true)
	_press(&"ui_accept", false)
	while map.fall.active:
		await process_frame
	await _frames(10)
	_check("A press that cuts the fall short cuts its sound too", on == 1 and sounds.sounding(&"light") == 0, "%d, then %d" % [on, sounds.sounding(&"light")])
	paused = false


# --- the dead ---------------------------------------------------------------------

func _check_dead() -> void:
	await _fresh(LANE_FLOOR)
	for i in 40:
		swarm.enemy_died.emit(&"ash_walker", LANE_FLOOR + Vector3(i * 0.1, 0.0, 0.0), true)
	await _seconds(sounds.tuning.kills_spread + 0.1)
	var many: Array[Dictionary] = _of(&"kill")
	_check("Forty dying at once are heard as %d" % sounds.tuning.kills_heard, many.size() == sounds.tuning.kills_heard, "%d heard" % many.size())
	log_.clear()
	swarm.enemy_died.emit(&"ash_walker", LANE_FLOOR, true)
	await _seconds(0.2)
	swarm.enemy_died.emit(&"brute", LANE_FLOOR, true)
	await _seconds(0.2)
	var two: Array[Dictionary] = _of(&"kill")
	_check("A brute dies lower and louder than a walker", two.size() == 2 and two[1].pitch < two[0].pitch and two[1].gain > two[0].gain, str(two))
	log_.clear()
	swarm.enemy_died.emit(&"ash_walker", LANE_FLOOR, false)
	await _seconds(0.2)
	_check("One that spends itself on the Well is no kill", _of(&"kill").is_empty(), str(_cues()))
	seed(7)
	var plain: int = randi()
	seed(7)
	for i in 20:
		sounds._on_enemy_died(&"ash_walker", LANE_FLOOR, true)
	sounds._flush_dead(0.0)
	sounds._flush_dead(1.0)
	_check("Its dice are its own: a cycle's stay the same", randi() == plain and _of(&"kill").size() == sounds.tuning.kills_heard, str(_cues()))


# --- where -------------------------------------------------------------------------

func _check_places() -> void:
	await _fresh(LANE_FLOOR)
	var tuning: LaneSoundTuning = sounds.tuning
	var camera: Camera3D = (map.get_node("CameraRig") as CameraRig).view_camera()
	var right: Vector3 = camera.global_basis.x
	for metres: float in [5.0, -5.0, 200.0]:
		sounds.play(&"raise", taln.global_position + right * metres)
	var sides: Array = log_.map(func(one: Dictionary) -> float: return one.side)
	_check("What is on the screen's right is heard on the right, never in one ear alone", sides[0] > 0.0 and is_equal_approx(sides[0], -sides[1])
			and is_equal_approx(sides[2], tuning.side_most) and sides[2] < 1.0, str(sides))
	_check("At %.0f m a sound is half as loud" % tuning.carry, is_equal_approx(tuning.at_distance(0.0), 1.0)
			and is_equal_approx(tuning.at_distance(tuning.carry), 0.5) and tuning.at_distance(90.0) < 0.3, "%.2f at 90 m" % tuning.at_distance(90.0))


# --- the swarm and the place --------------------------------------------------------

func _check_beds() -> void:
	await _fresh(LANE_FLOOR)
	var type: SwarmType = load(ASH_WALKER)
	for i in 10:
		swarm.spawn(type, LANE_FLOOR + Vector3(-8.0 + i * 1.6, 0.0, -14.0), 1.0, 1.0)
	await _seconds(0.8)
	var few: float = sounds.bed_gain(&"swarm")
	for i in 40:
		swarm.spawn(type, LANE_FLOOR + Vector3(-8.0 + (i % 10) * 1.6, 0.0, -16.0 - floorf(i / 10.0)), 1.0, 1.0)
	await _seconds(0.8)
	var more: float = sounds.bed_gain(&"swarm")
	_check("The swarm is louder the more of it there is", few > 0.2 and more > few * 1.3 and more <= sounds.tuning.swarm_most + 0.01, "%.2f, then %.2f" % [few, more])
	var before: float = sounds.bed_gain(&"place")
	taln.landed.emit(23.7, taln.global_position)
	await _seconds(0.25)
	var ducked: float = sounds.bed_gain(&"place")
	await _seconds(2.0)
	_check("A full landing quiets the place a moment, and it comes back", ducked < before * 0.65 and sounds.bed_gain(&"place") > 0.95,
			"%.2f, %.2f, %.2f" % [before, ducked, sounds.bed_gain(&"place")])
	paused = true
	await _frames(60)
	var held: float = sounds.bed_gain(&"place")
	paused = false
	await _frames(60)
	_check("A menu holds it down without cutting it", absf(held - sounds.tuning.paused_share) < 0.05 and sounds.bed_gain(&"place") > 0.95,
			"%.2f, then %.2f" % [held, sounds.bed_gain(&"place")])


# --- how many at once ----------------------------------------------------------------

func _check_voices() -> void:
	await _fresh()
	for i in sounds.tuning.voices + 10:
		sounds.play(&"ally", taln.global_position)
	var full: int = sounds.sounding(&"ally")
	sounds.play(&"well", taln.global_position)
	var well: int = sounds.sounding(&"well")
	for i in sounds.tuning.voices * 2:
		sounds.play(&"kill", taln.global_position)
	_check("At most %d sound at once; the Well takes a small one's place and keeps it" % sounds.tuning.voices,
			full <= sounds.tuning.voices and well == 1 and sounds.sounding(&"well") == 1, "%d small, %d Well" % [full, sounds.sounding(&"well")])
	await _fresh()
	for i in sounds.tuning.voices:
		sounds.play(&"strike", taln.global_position)
	sounds._stop(&"strike")
	var taken: AudioStreamPlayer2D = sounds.play(&"fell", taln.global_position)
	var level: float = taken.volume_db
	await _seconds(0.3)
	_check("A sound given a voice that was fading out is not cut with it", taken.playing and is_equal_approx(taken.volume_db, level),
			"%.1f dB, then %.1f, %d strikes left" % [level, taken.volume_db, sounds.sounding(&"strike")])


func _check_off() -> void:
	await _fresh()
	var on: bool = sounds.is_on()
	_press(&"toggle_sound", true)
	_press(&"toggle_sound", false)
	await _frames(3)
	var off: bool = not sounds.is_on()
	await _fresh()
	var stays: bool = not sounds.is_on()
	_press(&"toggle_sound", true)
	_press(&"toggle_sound", false)
	await _frames(3)
	_check("M turns the sound off, for the next cycle too, and back on", on and off and stays and sounds.is_on(),
			"%s %s %s %s" % [on, off, stays, sounds.is_on()])
