class_name LaneSounds
extends Node
## What the lane sounds like (P2-33, spec v1.31). It listens to the lane map
## and plays one of game/art/sounds/lane/ for each thing that happens, further
## off quieter and to the side it happened on. Two never stop: the swarm, as
## loud as there are many of it near Taln, and the place. A full landing
## quiets those two for a moment. toggle_sound (M) turns it all off and on.
##
## The world is drawn in PixelView's own viewport, where the window has no
## 3D listener, so the sides and the distances are worked out here and played
## through 2D players. Its dice are its own: a cycle's seed plays the same
## with it or without.

## It played one: how loud, how pitched, how far over (-1 left, 1 right).
signal played(cue: StringName, gain: float, pitch: float, side: float)

const BUS := &"Lane"
const STREAMS: Dictionary[StringName, AudioStream] = {
	&"charge": preload("res://art/sounds/lane/charge.wav"),
	&"throw": preload("res://art/sounds/lane/throw.wav"),
	&"land": preload("res://art/sounds/lane/land.wav"),
	&"hurt": preload("res://art/sounds/lane/hurt.wav"),
	&"gone": preload("res://art/sounds/lane/gone.wav"),
	&"raise": preload("res://art/sounds/lane/raise.wav"),
	&"shot": preload("res://art/sounds/lane/shot.wav"),
	&"ally": preload("res://art/sounds/lane/ally.wav"),
	&"broke": preload("res://art/sounds/lane/broke.wav"),
	&"fell": preload("res://art/sounds/lane/fell.wav"),
	&"crack": preload("res://art/sounds/lane/crack.wav"),
	&"light": preload("res://art/sounds/lane/light.wav"),
	&"well": preload("res://art/sounds/lane/well.wav"),
	&"wave": preload("res://art/sounds/lane/wave.wav"),
	&"strike": preload("res://art/sounds/lane/strike.wav"),
	&"kill": preload("res://art/sounds/lane/kill.wav"),
	&"swarm": preload("res://art/sounds/lane/swarm.wav"),
	&"place": preload("res://art/sounds/lane/place.wav"),
	&"storm_far": preload("res://art/sounds/lane/storm_far.wav"),
	&"storm": preload("res://art/sounds/lane/storm.wav"),
}
const BEDS: Array[StringName] = [&"swarm", &"place"]
## What keeps its voice when all are taken: the higher cuts the lower.
const WORTH: Dictionary[StringName, int] = {
	&"ally": 0, &"kill": 0, &"shot": 0, &"wave": 1, &"raise": 1, &"broke": 1, &"throw": 1,
	&"strike": 2, &"land": 2, &"charge": 2, &"hurt": 3, &"gone": 3, &"fell": 3, &"well": 3,
	&"crack": 3, &"light": 3, &"storm_far": 3, &"storm": 3,
}
## When the strike in strike.wav lands, seconds in: it is pitched so that is
## when the marked ground is struck.
const STRIKE_LANDS := 0.7
## The same for light.wav and the light at the end reaching the Well.
const LIGHT_LANDS := 1.6
## A player's volume in the middle that sounds as the sound page does.
const PAGE_LEVEL := 0.8
const FADE := 0.05
const SILENT := 0.0001

@export var tuning: LaneSoundTuning
@export var map: LaneMap
@export var rig: CameraRig
@export var taln: Taln
@export var swarm: SwarmServer
@export var structures: Structures
@export var sequence: ReturnSequence

## How often each was played.
var heard: Dictionary[StringName, int] = {}

var _dice := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer2D] = []
var _beds: Dictionary[StringName, AudioStreamPlayer2D] = {}
var _bed_gain: Dictionary[StringName, float] = {}
var _fades: Dictionary[AudioStreamPlayer2D, Tween] = {}
var _clock: float = 0.0
var _last: Dictionary[StringName, float] = {}
var _charge: AudioStreamPlayer2D
var _charge_held: float = 0.0
## A landing waits for the frame's end, to know how many it hit.
var _fall: float = 0.0
var _hits: int = 0
var _impact: Impact
## This frame's dead {at, big}, and the ones of them still to be heard.
var _dead: Array[Dictionary] = []
var _late: Array[Dictionary] = []
## How much the swarm and the place are held down, and for how long yet.
var _duck: float = 0.0
var _duck_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dice.randomize()
	for i in tuning.voices:
		_voices.append(_add_player())
	for cue in BEDS:
		var bed: AudioStreamPlayer2D = _add_player()
		bed.stream = STREAMS[cue]
		bed.volume_db = linear_to_db(SILENT)
		_beds[cue] = bed
		_bed_gain[cue] = 0.0
		bed.play()
	taln.launched_by.connect(_on_launched)
	taln.landed.connect(func(fall_speed: float, _at: Vector3) -> void: _fall = maxf(_fall, fall_speed))
	swarm.enemy_died.connect(_on_enemy_died)
	structures.raised.connect(_on_structure_raised)
	sequence.began.connect(func(_closing: bool) -> void:
		_stop_charge()
		play(&"gone", taln.global_position))
	map.taln_struck.connect(func(_source: StringName, _amount: float) -> void:
		if _again(&"hurt", tuning.hurt_gap):
			play(&"hurt", taln.global_position, 1.0, _about(0.05)))
	map.wave_sent.connect(func(_index: int) -> void: _play_far_end(&"wave"))
	map.guard_marked.connect(func(at: Vector3) -> void:
		play(&"strike", at, 1.0, STRIKE_LANDS / maxf(map.lane_tuning.guard_windup, 0.05)))
	map.outpost_fell.connect(func(outpost: LaneOutpost) -> void:
		_stop(&"strike")
		_play_event(&"fell", outpost.global_position))
	map.breaker_fell.connect(func(lane: Region) -> void:
		_stop(&"strike")
		_play_event(&"fell", lane.site.global_position))
	map.breaker_cracked.connect(func(lane: Region, thirds: int) -> void:
		_play_event(&"crack", lane.site.global_position, 1.0 - tuning.crack_drop * (thirds - 1)))
	# The map makes its fall after its children are ready.
	map.ready.connect(_listen_to_fall, CONNECT_ONE_SHOT)
	for node: Node in map.get_children():
		if node is SetupSpot:
			(node as SetupSpot).raised.connect(func(spot: SetupSpot) -> void: play(&"raise", spot.global_position, 1.0, _about(0.06)))
			(node as SetupSpot).broken.connect(func(spot: SetupSpot) -> void: play(&"broke", spot.global_position, 1.0, _about(0.06)))


func _process(delta: float) -> void:
	_clock += delta
	_follow_charge(delta)
	_flush_landing()
	_flush_dead(delta)
	_follow_beds(delta)


func _listen_to_fall() -> void:
	map.fall.light_left.connect(func() -> void:
		_start(&"light", 1.0, LIGHT_LANDS / maxf(map.lane_tuning.fall_sweep_seconds, 0.05), 0.0))
	map.fall.ended.connect(func(skipped: bool) -> void:
		if skipped:
			_stop(&"light"))


func _exit_tree() -> void:
	for player: AudioStreamPlayer2D in _voices + _beds.values():
		player.stop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_sound"):
		set_on(not is_on())
		get_viewport().set_input_as_handled()


func is_on() -> bool:
	return not AudioServer.is_bus_mute(AudioServer.get_bus_index(BUS))


## The bus outlives the scene, so it stays as it was put for the next cycle.
func set_on(on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS), not on)


## Plays cue as from at: quieter with its distance from Taln, over to its side.
func play(cue: StringName, at: Vector3, gain: float = 1.0, pitch: float = 1.0) -> AudioStreamPlayer2D:
	var gap: Vector3 = at - taln.global_position
	return _start(cue, gain * tuning.at_distance(Vector2(gap.x, gap.z).length()), pitch, side_of(at))


## How far over to the side at is, on the screen, from Taln: -1 left, 1 right.
func side_of(at: Vector3) -> float:
	var camera: Camera3D = rig.view_camera()
	if camera == null:
		return 0.0
	return clampf(camera.global_basis.x.dot(at - taln.global_position) / tuning.side_distance, -1.0, 1.0) * tuning.side_most


## How many of cue are sounding now.
func sounding(cue: StringName) -> int:
	return _voices.filter(func(voice: AudioStreamPlayer2D) -> bool:
		return voice.playing and voice.get_meta(&"cue", &"") == cue).size()


func bed_gain(cue: StringName) -> float:
	return _bed_gain[cue]


# --- what happened ------------------------------------------------------------------

func _on_launched(velocity: Vector3) -> void:
	_stop_charge()
	var full: float = clampf(velocity.length() / tuning.throw_speed_full, 0.0, 1.0)
	play(&"throw", taln.global_position, 0.55 + 0.55 * full, (1.15 - 0.3 * full) * _about(0.03))


func _on_enemy_died(type_id: StringName, at: Vector3, rewarded: bool) -> void:
	if rewarded:
		_dead.append({"at": at, "big": type_id in tuning.big_types})


func _on_structure_raised(structure: Structure) -> void:
	if structure is WellHeart:
		(structure as WellHeart).hit.connect(func(_amount: float) -> void:
			if _again(&"well", tuning.well_gap):
				_start(&"well", 1.0, _about(0.015), 0.0))
	elif structure.kind == AllyConstruct.KIND:
		structure.struck.connect(func(_struck: int, _damage: float) -> void:
			if _again(&"ally", tuning.ally_gap):
				play(&"ally", structure.global_position, _about(0.3), _about(0.09)))
	elif structure is SentinelTower:
		structure.struck.connect(func(_struck: int, _damage: float) -> void:
			play(&"shot", structure.global_position, 1.0, _about(0.06)))


## From the far end of the lane, but never too far to hear.
func _play_far_end(cue: StringName) -> void:
	var lanes: Array[Region] = map.standing_lanes()
	_start(cue, 1.0, 1.0, side_of(lanes[0].site.global_position) if not lanes.is_empty() else 0.0)


## Heard whole wherever he stands, from its side.
func _play_event(cue: StringName, at: Vector3, pitch: float = 1.0) -> void:
	_start(cue, 1.0, pitch, side_of(at))


# --- frame by frame -----------------------------------------------------------------

func _follow_charge(delta: float) -> void:
	var heave := taln.loadout.get_behavior(&"heave") as Heave
	var winding: bool = heave != null and heave.is_aiming() and heave.charges() and not get_tree().paused
	if not winding:
		_stop_charge()
		return
	if _charge == null:
		_charge_held = 0.0
		_charge = _start(&"charge", tuning.charge_from, tuning.charge_pitch, 0.0)
	_charge_held += delta
	var swell: float = minf(_charge_held / tuning.charge_swell, 1.0)
	if _charge:
		_charge.volume_db = _db(&"charge", lerpf(tuning.charge_from, 1.0, swell), 0.0)


func _stop_charge() -> void:
	if _charge:
		_fade(_charge)
		_charge = null


func _flush_landing() -> void:
	# A new cycle's kit is a new Impact; it is there before he can land.
	var impact := taln.loadout.get_behavior(&"impact") as Impact
	if impact != _impact:
		_impact = impact
		if impact:
			impact.impacted.connect(func(_speed: float, hits: int) -> void: _hits += hits)
	var fall: float = _fall
	var hits: int = _hits
	_fall = 0.0
	_hits = 0
	if fall < tuning.land_speed_from:
		return
	var full: float = clampf(inverse_lerp(tuning.land_speed_from, tuning.land_speed_full, fall), 0.0, 1.0)
	_start(&"land", 0.5 + 0.6 * full + minf(hits * tuning.land_per_hit, tuning.land_hits_most),
			(1.2 - 0.38 * full) * _about(0.03), 0.0)
	_duck = tuning.duck_share * full
	_duck_left = tuning.duck_time


## The dead of one frame: a few of them, spread a little, as loud together
## as they were many.
func _flush_dead(delta: float) -> void:
	for one: Dictionary in _late.duplicate():
		one.left -= delta
		if one.left <= 0.0:
			_late.erase(one)
			play(&"kill", one.at, one.gain, one.pitch)
	if _dead.is_empty():
		return
	var many: int = mini(tuning.kills_heard, _dead.size())
	var gain: float = (0.5 + 0.5 * minf(1.0, float(_dead.size()) / tuning.kills_heard)) / sqrt(many)
	for i in many:
		var one: Dictionary = _dead[floori(float(i) * _dead.size() / many)]
		var heard_as := {"at": one.at, "gain": gain * (tuning.big_volume if one.big else 1.0),
				"pitch": (tuning.big_pitch if one.big else 1.0) * _about(0.18),
				"left": _dice.randf() * tuning.kills_spread if i > 0 else 0.0}
		if i == 0:
			play(&"kill", heard_as.at, heard_as.gain, heard_as.pitch)
		else:
			_late.append(heard_as)
	_dead.clear()


func _follow_beds(delta: float) -> void:
	_duck_left -= delta
	if _duck_left <= 0.0:
		_duck *= exp(-delta / tuning.duck_return)
	var held: float = (1.0 - _duck) * (tuning.paused_share if get_tree().paused else 1.0)
	if map.fall.active:
		held *= tuning.fall_share
	var near: int = swarm.query_count_in_radius(taln.global_position, tuning.swarm_reach)
	var want: Dictionary[StringName, float] = {
		&"swarm": minf(tuning.swarm_most, sqrt(near / tuning.swarm_full)) * held,
		&"place": held,
	}
	for cue in BEDS:
		_bed_gain[cue] = lerpf(_bed_gain[cue], want[cue], 1.0 - exp(-delta / 0.15))
		var side: float = side_of(swarm.get_alive_centroid()) if cue == &"swarm" and near > 0 else 0.0
		_beds[cue].volume_db = _db(cue, _bed_gain[cue], side)
		_put(_beds[cue], side)


# --- the players --------------------------------------------------------------------

func _add_player() -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	player.bus = BUS
	player.max_distance = 1.0e6
	# Half the window's width puts a sound all the way over.
	player.panning_strength = 2.0 / maxf(ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5), 0.01)
	add_child(player)
	return player


func _start(cue: StringName, gain: float, pitch: float, side: float) -> AudioStreamPlayer2D:
	var voice: AudioStreamPlayer2D = _free_voice(WORTH[cue])
	heard[cue] = heard.get(cue, 0) + 1
	played.emit(cue, gain, pitch, side)
	if voice == null:
		return null
	_end_fade(voice)
	voice.set_meta(&"cue", cue)
	voice.set_meta(&"since", _clock)
	voice.stream = STREAMS[cue]
	voice.pitch_scale = maxf(pitch, 0.05)
	voice.volume_db = _db(cue, gain, side)
	_put(voice, side)
	voice.play()
	return voice


## One that isn't playing, or the oldest of the least worth that is worth no
## more than this one.
func _free_voice(worth: int) -> AudioStreamPlayer2D:
	var best: AudioStreamPlayer2D = null
	for voice in _voices:
		if not voice.playing:
			return voice
		if voice == _charge or WORTH[voice.get_meta(&"cue")] > worth:
			continue
		if best == null or _before(voice, best):
			best = voice
	return best


func _before(a: AudioStreamPlayer2D, b: AudioStreamPlayer2D) -> bool:
	var worth_a: int = WORTH[a.get_meta(&"cue")]
	var worth_b: int = WORTH[b.get_meta(&"cue")]
	return worth_a < worth_b or (worth_a == worth_b and float(a.get_meta(&"since")) < float(b.get_meta(&"since")))


## A sound to one side comes from one speaker, so it is played a little
## quieter there for the two to sound alike.
func _db(cue: StringName, gain: float, side: float) -> float:
	return linear_to_db(maxf(tuning.gain(cue) * gain * PAGE_LEVEL * sqrt(2.0 / (1.0 + side * side)), SILENT))


func _put(player: AudioStreamPlayer2D, side: float) -> void:
	var size: Vector2 = player.get_viewport_rect().size
	player.position = size * 0.5 + Vector2(side * size.x * 0.5, 0.0)


func _stop(cue: StringName) -> void:
	for voice in _voices:
		if voice.playing and voice.get_meta(&"cue") == cue:
			_fade(voice)


func _fade(voice: AudioStreamPlayer2D) -> void:
	_end_fade(voice)
	var tween: Tween = create_tween()
	tween.tween_property(voice, ^"volume_db", linear_to_db(SILENT), FADE)
	tween.tween_callback(voice.stop)
	_fades[voice] = tween


## A voice given to another sound while it fades is that sound's from then on.
func _end_fade(voice: AudioStreamPlayer2D) -> void:
	if _fades.has(voice):
		_fades[voice].kill()
		_fades.erase(voice)


func _again(cue: StringName, gap: float) -> bool:
	if _clock - _last.get(cue, -INF) < gap:
		return false
	_last[cue] = _clock
	return true


func _about(spread: float) -> float:
	return _dice.randf_range(1.0 - spread, 1.0 + spread)
