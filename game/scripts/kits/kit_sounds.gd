class_name KitSounds
extends Node
## What the four-kit run sounds like (P2-41; its own sounds since P2-84, spec
## v1.98): game/art/sounds/kits/, made by art/sound/kits. Whoever does something
## says so with play(), from where it happened: quieter farther off, and to its
## side. What a signal tells, this listens for itself (set_up). A few go on all
## the time and follow what is there: the place, all of them near him, the air
## past him, the ground under him, his winding up. Under the map all of that is
## muffled. toggle_sound (M) turns everything off and on.
##
## The numbers are KitSoundTuning's. Its dice are its own: a run's seed plays the
## same with it or without.

const TUNING: KitSoundTuning = preload("res://data/tuning/kits/kit_sound_tuning.tres")
const FILES := "res://art/sounds/kits/%s_%d.wav"
const TYPES := "res://data/swarm/kits/%s.tres"
const BUS := &"Lane"
## What is out there; muffled while he is under it.
const WORLD := &"World"
const TALK := &"Talk"
const VOICES: Array[StringName] = [&"taln", &"uma", &"other"]
## What goes on until it is let go of.
const BEDS: Array[StringName] = [&"place", &"swarm", &"below_all", &"rush", &"skid", &"wind", &"heart"]
## Steps of the scale he is tuned to, up from its first note (semitones).
const SCALE: Array[int] = [0, 3, 5, 7, 10]
## How long the mark on the ground is heard before it is struck, and a fuse
## before it goes off, at the pitch they are made in.
const MARK_LASTS := 1.7
const FUSE_LASTS := 0.45
const SILENT := 0.0005
## A change in dB nobody hears.
const HEARD_DB := 0.05

## It played one.
signal played(cue: StringName, gain: float, pitch: float)

@export var tuning: KitSoundTuning = TUNING

var run: KitRun
var taln: Node3D
var rig: CameraRig
## How often each was played.
var heard: Dictionary[StringName, int] = {}

static var _streams: Dictionary[StringName, Array] = {}

var _dice := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer2D] = []
## By voice: what it plays, since when.
var _plays: Dictionary[AudioStreamPlayer2D, StringName] = {}
var _since: Dictionary[AudioStreamPlayer2D, float] = {}
var _beds: Dictionary[StringName, AudioStreamPlayer2D] = {}
var _bed_now: Dictionary[StringName, float] = {}
var _clock: float = 0.0
var _last: Dictionary[StringName, float] = {}
var _last_file: Dictionary[StringName, int] = {}
## {left, cue, at, gain, pitch, file} of what is still to be heard. at: null for beside him.
var _later: Array[Dictionary] = []
## Where somebody broke in this frame, and how big.
var _dead: Array[Dictionary] = []
var _big: Dictionary[StringName, bool] = {}
## How much what is there all the time is held down.
var _duck: float = 0.0
## 1 with all of him under the map.
var _under: float = 0.0
## How long he has wound up.
var _wound: float = 0.0
## "kit.ability" of what isn't ready yet and will say so.
var _waits: Dictionary[String, bool] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dice.randomize()
	# All of them now: none has to be fetched while he fights.
	for cue in tuning.levels:
		files_of(cue)
	for i in tuning.voices:
		_voices.append(_player(WORLD))
	for bed in BEDS:
		_beds[bed] = _player(WORLD)
		_bed_now[bed] = 0.0


func _player(bus: StringName) -> AudioStreamPlayer2D:
	var made := AudioStreamPlayer2D.new()
	made.bus = bus
	made.max_distance = 1.0e6
	made.panning_strength = 2.0 / maxf(ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5), 0.01)
	add_child(made)
	return made


func _exit_tree() -> void:
	for player: AudioStreamPlayer2D in _voices + _beds.values():
		player.stop()
	_muffle(0.0)
	forget()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_sound"):
		var bus: int = AudioServer.get_bus_index(BUS)
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))
		get_viewport().set_input_as_handled()


## All of one sound: every file of it.
static func files_of(cue: StringName) -> Array:
	if not _streams.has(cue):
		var all: Array = []
		while ResourceLoader.exists(FILES % [cue, all.size() + 1]):
			all.append(load(FILES % [cue, all.size() + 1]))
		if all.is_empty() and LaneSounds.STREAMS.has(cue):
			all.append(LaneSounds.STREAMS[cue])
		_streams[cue] = all
	return _streams[cue]


## Nothing of it stays loaded for the sake of whoever comes next.
static func forget() -> void:
	_streams.clear()


## So many steps up his scale, as a pitch: what comes several times in a row
## goes up by one each time.
static func up(steps: int) -> float:
	steps = mini(steps, SCALE.size() * 2)
	return pow(2.0, (SCALE[steps % SCALE.size()] + 12 * (steps / SCALE.size())) / 12.0)


# --- playing one -----------------------------------------------------------------

func play(cue: StringName, at: Vector3, gain: float = 1.0, pitch: float = 1.0) -> void:
	var gap: Vector3 = at - taln.global_position
	_start(cue, gain * tuning.at_distance(Vector2(gap.x, gap.z).length()), pitch, _side_of(gap))


## Heard whole wherever he stands: what comes down on the whole map, a voice.
func tell(cue: StringName, pitch: float = 1.0, gain: float = 1.0) -> void:
	_start(cue, gain, pitch, 0.0)


## The same after so many seconds of the player's. at: null for beside him.
func play_later(seconds: float, cue: StringName, at: Variant, gain: float = 1.0, pitch: float = 1.0, file: int = -1) -> void:
	_later.append({"left": seconds, "cue": cue, "at": at, "gain": gain, "pitch": pitch, "file": file})


## One that ends when this is due: pitched so that it is over just then.
func play_until(cue: StringName, at: Vector3, seconds: float, lasts: float) -> void:
	play(cue, at, 1.0, lasts / maxf(seconds, 0.05))


func _side_of(gap: Vector3) -> float:
	var camera: Camera3D = rig.view_camera()
	if camera == null:
		return 0.0
	return clampf(camera.global_basis.x.dot(gap) / tuning.side_distance, -1.0, 1.0) * tuning.side_most


func _start(cue: StringName, gain: float, pitch: float, side: float, file: int = -1) -> void:
	var files: Array = files_of(cue)
	if files.is_empty() or _clock - _last.get(cue, -INF) < tuning.gaps.get(cue, tuning.gap):
		return
	_last[cue] = _clock
	heard[cue] = heard.get(cue, 0) + 1
	gain *= tuning.gain(cue)
	_duck = maxf(_duck, tuning.ducks.get(cue, 0.0) * minf(gain / tuning.gain(cue), 1.0))
	played.emit(cue, gain, pitch)
	if gain < 0.004:
		return
	var voice: AudioStreamPlayer2D = _voice_for(cue)
	if voice == null:
		return
	if file < 0:
		# Never the same one twice in a row.
		file = _dice.randi() % files.size()
		if files.size() > 1 and file == _last_file.get(cue, -1):
			file = (file + 1) % files.size()
	_last_file[cue] = file
	var vary: float = tuning.vary_loose if cue in tuning.loose else tuning.vary
	voice.stream = files[file % files.size()]
	voice.bus = TALK if cue in VOICES else WORLD
	voice.pitch_scale = maxf(pitch * (1.0 + _dice.randf_range(-vary, vary)), 0.05)
	voice.volume_db = linear_to_db(gain)
	_put(voice, side)
	voice.play()
	_plays[voice] = cue
	_since[voice] = _clock


func _put(player: AudioStreamPlayer2D, side: float) -> void:
	var size: Vector2 = player.get_viewport_rect().size
	player.position = size * 0.5 + Vector2(side * size.x * 0.5, 0.0)


## A free one, or the oldest of its own if there are enough of them, or the one
## that is worth least and no more than this.
func _voice_for(cue: StringName) -> AudioStreamPlayer2D:
	var free: AudioStreamPlayer2D = null
	var oldest: AudioStreamPlayer2D = null
	var least: AudioStreamPlayer2D = null
	var own: int = 0
	for voice in _voices:
		if not voice.playing:
			free = voice
			continue
		if _plays[voice] == cue:
			own += 1
			if oldest == null or _since[voice] < _since[oldest]:
				oldest = voice
		if least == null or _worth(_plays[voice]) < _worth(_plays[least]) \
				or (_worth(_plays[voice]) == _worth(_plays[least]) and _since[voice] < _since[least]):
			least = voice
	if own >= tuning.most.get(cue, tuning.most_of_one):
		return oldest
	if free:
		return free
	return least if _worth(_plays[least]) <= _worth(cue) else null


func _worth(cue: StringName) -> int:
	return tuning.worth.get(cue, 1)


## How many of it sound now (checks).
func sounding(cue: StringName) -> int:
	return _voices.filter(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing and _plays.get(voice, &"") == cue).size()


func bed(which: StringName) -> float:
	return _bed_now[which]


func how_under() -> float:
	return _under


# --- what goes on ----------------------------------------------------------------

func _process(delta: float) -> void:
	var real: float = KitClock.real_delta(delta)
	_clock += real
	if not get_tree().paused:
		_flush_dead()
		_run_later(real)
		_say_ready()
	_duck = move_toward(_duck, 0.0, real / tuning.duck_return)
	if run:
		_follow_beds(real)
		var down: bool = run.taln().state == KitTaln.State.UNDER
		_muffle(move_toward(_under, 1.0 if down else 0.0, real / tuning.under_fade))


func _run_later(delta: float) -> void:
	for one: Dictionary in _later.duplicate():
		one.left -= delta
		if one.left > 0.0:
			continue
		_later.erase(one)
		if one.at == null:
			_start(one.cue, one.gain, one.pitch, 0.0, one.file)
		else:
			play(one.cue, one.at, one.gain, one.pitch)


func _follow_beds(delta: float) -> void:
	var body: KitTaln = run.taln()
	var under: bool = body.state == KitTaln.State.UNDER
	var fast: float = clampf((body.whole_speed() - tuning.rush_from) / maxf(tuning.rush_full - tuning.rush_from, 1.0), 0.0, 1.0) if body.in_reach() else 0.0
	var slides: float = clampf((body.speed() - body.body.move_speed - 1.0) / 14.0, 0.0, 1.0) if body.state == KitTaln.State.GROUND else 0.0
	var many: int = run.swarm().query_count_in_radius(taln.global_position, tuning.swarm_reach)
	var winds: bool = run.meteor().aiming and run.meteor().wound >= 0.0 and not run.over
	_wound = _wound + delta if winds else 0.0
	var quiet: float = 1.0 - _duck
	_follow(&"place", _place(), quiet, 1.0, delta)
	_follow(&"swarm", &"swarm", quiet * sqrt(clampf(many / tuning.swarm_full, 0.0, 1.0)), 1.0, delta)
	_follow(&"below_all", &"below_all", 1.0 if under else 0.0, 1.0, delta)
	# What he does himself comes and goes with it, at once.
	_follow(&"rush", &"rush", pow(fast, 1.4), lerpf(0.85, tuning.rush_pitch, fast), delta, 0.12)
	_follow(&"skid", &"skid", slides, 0.8 + 0.4 * slides, delta, 0.08)
	_follow(&"wind", &"wind", 1.0 if winds else 0.0, lerpf(1.0, tuning.wind_pitch, clampf(_wound / tuning.wind_full, 0.0, 1.0)), delta, 0.06)
	var last: float = 0.0 if run.over else body.last_of_it()
	_follow(&"heart", &"heart", lerpf(tuning.heart_least, 1.0, last) if last > 0.0 else 0.0, lerpf(1.0, tuning.heart_pitch, last), delta, 0.2)


func _place() -> StringName:
	if run.story and run.story.dark:
		return &"dark"
	return run.layout.place.sound if run.layout and run.layout.place else &"braize"


func _follow(which: StringName, cue: StringName, share: float, pitch: float, delta: float, fade: float = -1.0) -> void:
	var player: AudioStreamPlayer2D = _beds[which]
	var held: bool = get_tree().paused
	var to: float = share * tuning.gain(cue) * (tuning.paused_share if held else 1.0)
	if held and which in [&"rush", &"skid", &"wind", &"heart"]:
		to = 0.0
	_bed_now[which] = lerpf(_bed_now[which], to, 1.0 - exp(-delta / (tuning.bed_fade if fade < 0.0 else fade)))
	var files: Array = files_of(cue)
	if _bed_now[which] < SILENT or files.is_empty():
		if player.playing and to < SILENT:
			player.stop()
		return
	if not player.playing or player.stream != files[0]:
		player.stream = files[0]
		_put(player, 0.0)
		player.volume_db = linear_to_db(_bed_now[which])
		player.play(_dice.randf() * (files[0] as AudioStream).get_length() if which in [&"place", &"swarm"] else 0.0)
	# Only what somebody could hear: every change is new work for the mixer (P2-144).
	var db: float = linear_to_db(_bed_now[which])
	if absf(db - player.volume_db) > HEARD_DB:
		player.volume_db = db
	var goes_at: float = pitch * lerpf(tuning.slow_pitch, 1.0, clampf(Engine.time_scale, 0.0, 1.0))
	if not is_equal_approx(goes_at, player.pitch_scale):
		player.pitch_scale = goes_at


## Everything that is out there, through so much ground.
func _muffle(share: float) -> void:
	# Not about: a last step too small to count would leave the filter on.
	if share == _under:
		return
	_under = share
	var bus: int = AudioServer.get_bus_index(WORLD)
	var filter := AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter
	AudioServer.set_bus_effect_enabled(bus, 0, share > 0.0)
	filter.cutoff_hz = 18000.0 * pow(tuning.under_cutoff / 18000.0, share)


# --- what it hears about by itself -------------------------------------------------

## Once the run has everything it asks about.
func set_up(of: KitRun) -> void:
	run = of
	taln = of.taln()
	rig = of.camera()
	run.swarm().enemy_died.connect(func(id: StringName, at: Vector3, rewarded: bool) -> void:
		if rewarded and id != KitStory.NOT_THERE:
			_dead.append({"at": at, "big": _is_big(id)}))
	var body: KitTaln = run.taln()
	body.health.damaged.connect(func(amount: float, _type: Damage.Type) -> void:
		tell(&"hurt", 1.0, clampf(0.45 + 0.55 * amount / tuning.hurt_full, 0.0, 1.0)))
	body.came_down.connect(func(speed: float, _fall: float) -> void:
		# A landing of Meteor's has said so already.
		if _clock - _last.get(&"land", -INF) > tuning.gap:
			tell(&"down", 1.0, clampf(0.4 + speed / 30.0, 0.0, 1.0)))
	body.came_back.connect(tell.bind(&"back"))
	run.wear.came_off.connect(func(_step: int) -> void: play(&"plate_off", body.global_position))
	if run.figures.card:
		run.figures.card.stepped.connect(func() -> void: tell(&"step"))
	run.hands.kit_changed.connect(func(kit: Kit) -> void: tell(StringName("take_" + kit.id)))
	run.hands.auto_changed.connect(func(kit: Kit) -> void: tell(&"auto_on" if kit.auto_on else &"auto_off"))
	run.hands.refused.connect(func(_button: StringName) -> void: tell(&"notyet"))
	run.structures().lost.connect(func(gone: Structure, by_swarm: bool) -> void:
		if gone is KitUnit and by_swarm:
			play(&"clay", gone.global_position))
	run.combo_done.connect(func(_id: StringName, at: Vector3, _first: bool) -> void: play(&"pair", at))
	run.watch.warned.connect(tell.bind(&"warns"))
	run.watch.stone_came_near.connect(tell.bind(&"warns"))
	run.breaker_opened.connect(func() -> void: play_later(tuning.roars_after, &"roars", run.breaker.global_position, 1.0, 1.15))
	run.progress.learned.connect(func(_kit: Kit, _ability: StringName) -> void: tell(&"gift"))
	run.progress.took.connect(func(_kit: Kit) -> void: tell(&"gift"))
	run.progress.stepped.connect(func(_kit: Kit) -> void: tell(&"stronger"))
	run.progress.knew.connect(func(_kit: Kit) -> void: tell(&"gift"))
	for stone in run.outposts:
		stone.loosened.connect(func() -> void: play(&"loosens", stone.global_position))
	run.story.spoke.connect(_on_spoke)
	run.story.talk.stopped.connect(func(_name: StringName, _index: int, _line: int) -> void: _hush())
	run.ended.connect(_on_ended)


func _is_big(id: StringName) -> bool:
	if not _big.has(id):
		var file: String = TYPES % id
		_big[id] = ResourceLoader.exists(file) and (load(file) as SwarmType).mass > run.tuning.big_mass
	return _big[id]


func _on_ended(outcome: Cycle.Outcome) -> void:
	_hush()
	if not run.story.is_quiet():
		tell(&"held" if outcome == Cycle.Outcome.HELD else &"closed")


## Up to so many of this frame's dead, a little apart, the nearest first.
func _flush_dead() -> void:
	if _dead.is_empty():
		return
	var me: Vector3 = taln.global_position
	_dead.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.big and not b.big if a.big != b.big else a.at.distance_squared_to(me) < b.at.distance_squared_to(me))
	var many: int = mini(_dead.size(), tuning.kills_heard)
	for i in many:
		var one: Dictionary = _dead[i]
		play_later(tuning.kills_spread * i / tuning.kills_heard, &"dies_big" if one.big else &"dies", one.at, 1.0 / sqrt(1.0 + i * 0.35))
	_dead.clear()


## Something of the kit in his hand that took a while is ready again.
func _say_ready() -> void:
	if run == null or run.hand == null or run.over:
		return
	for ability: StringName in run.hand.cooldowns:
		var name: String = "%s.%s" % [run.hand.id, ability]
		if run.hand.cooldowns[ability] > 0.0:
			_waits[name] = run.hand.full_cooldowns.get(ability, 0.0) >= tuning.ready_least
		elif _waits.get(name, false):
			_waits.erase(name)
			tell(&"ready")


# --- voices ------------------------------------------------------------------------

func _on_spoke(who: StringName, text: String) -> void:
	_hush()
	if not PlaySettings.voices or run.story.is_quiet() and text.is_empty():
		return
	var line: float = run.story.talk.tuning.seconds(text) + 0.4 - tuning.leaves_off
	var cue: StringName = KitVoices.cue_of(who)
	for one: Dictionary in KitVoices.syllables(who, text, tuning):
		if one.at < line:
			play_later(one.at, cue, null, one.gain, one.pitch, one.file)


## Nobody goes on with what he was saying.
func _hush() -> void:
	_later = _later.filter(func(one: Dictionary) -> bool: return not one.cue in VOICES)
