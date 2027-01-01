class_name KitMusic
extends Node
## The four-kit run's music (P2-87, spec v2.01): game/art/sounds/music/, made by
## art/sound/music. Loops on one beat, all begun together, and only how loud each
## is changes (wants). Theirs count in nines: the ground, louder drums the more of
## them are near, the Thunderclast. His count in tens: a part for each kit, the
## one in his hand in front.
##
## Over it go ten notes, one for each who swore. The last is his. The others are
## there as far as he remembers: a memory told adds one, a memory given up takes it
## away. Outside of his stations all ten are there. On the whole way one goes with
## each thing he gives up, and at the end there is only his.
##
## Who else wants to know: level(part). The numbers are KitMusicTuning's. What plays
## it (Deck) stays from one run to the next, so it doesn't break off between them.

const TUNING: KitMusicTuning = preload("res://data/tuning/kits/kit_music_tuning.tres")
const FILES := "res://art/sounds/music/%s.wav"
const BUS := &"Music"
const GROUND := &"ground"
const CROWD := &"crowd"
const CLAST := &"clast"
const KITS: Array[StringName] = [&"meteor", &"plague", &"earth", &"summon"]
const NOTES := 10
## As good as silent (dB).
const OFF := -60.0
## Two looks at what he remembers are this far apart (s).
const LOOKS_EVERY := 0.5
## A beat, in seconds: 24256 samples of 44100 a second.
const BEAT := 24256.0 / 44100.0
## How long a note is shown as sounding, in beats.
const RINGS := 1.1



## All the parts, going on whatever scene there is; with no run left it fades and goes.
class Deck extends AudioStreamPlayer:
	const FADE := 45.0
	var by: KitMusic
	var parts: AudioStreamSynchronized
	## By part: how loud it is, 0 to 1, and as it was last set (dB).
	var now: PackedFloat32Array = []
	var set_to: PackedFloat32Array = []
	## When it began, in the computer's time (ms).
	var began: int = 0

	func _init() -> void:
		name = "KitMusicDeck"
		process_mode = Node.PROCESS_MODE_ALWAYS
		bus = BUS
		var all: Array[StringName] = KitMusic.parts()
		parts = AudioStreamSynchronized.new()
		parts.stream_count = all.size()
		for i in all.size():
			parts.set_sync_stream(i, load(FILES % all[i]))
			parts.set_sync_stream_volume(i, OFF)
		stream = parts
		now.resize(all.size())
		set_to.resize(all.size())
		set_to.fill(OFF)

	func _ready() -> void:
		began = Time.get_ticks_msec()
		play()

	func _exit_tree() -> void:
		stop()

	func _process(delta: float) -> void:
		if is_instance_valid(by) and by.is_inside_tree():
			return
		volume_db -= KitClock.real_delta(delta) * FADE
		if volume_db < OFF:
			queue_free()


@export var tuning: KitMusicTuning = TUNING

var run: KitRun
## 0 to 1: how much he strikes just now.
var heat: float = 0.0
## A screen about his story is open: the ten notes are what he remembers, though no run is on.
var is_his: bool = false
## What it would be like: a memory, and whether he knows it (suppose).
var _what_if: Dictionary[StringName, bool] = {}

var deck: Deck
static var _last: Deck

var _parts: Array[StringName] = []
var _share: float = 1.0
var _paused: float = 0.0
## By note: whether it is there, and how long yet it is new.
var _there: Array[bool] = []
var _fresh: PackedFloat32Array = []
var _look: float = 0.0


static func note(i: int) -> StringName:
	return StringName("note_%d" % (i + 1))


static func parts() -> Array[StringName]:
	var all: Array[StringName] = [GROUND, CROWD, CLAST]
	all.append_array(KITS)
	for i in NOTES:
		all.append(note(i))
	return all


func set_up(of: KitRun) -> void:
	run = of
	process_mode = Node.PROCESS_MODE_ALWAYS
	_parts = parts()
	_fresh.resize(NOTES)
	_there = remembered()
	if is_instance_valid(_last) and not _last.is_queued_for_deletion():
		deck = _last
	else:
		deck = Deck.new()
		# The tree is busy with this scene still.
		get_tree().root.add_child.call_deferred(deck)
	_last = deck
	deck.by = self
	run.swarm().enemy_died.connect(func(id: StringName, _at: Vector3, rewarded: bool) -> void:
		if rewarded and id != KitStory.NOT_THERE:
			heat = minf(1.0, heat + tuning.heat_each))


func _exit_tree() -> void:
	_shut(0.0)


func is_playing() -> bool:
	return is_instance_valid(deck) and deck.playing


## How loud a part is now, 0 to 1, before its own level.
func level(part: StringName) -> float:
	return deck.now[_parts.find(part)]


## How loud all of it is, against a run where nobody talks.
func share() -> float:
	return _share


func _process(delta: float) -> void:
	if run == null:
		return
	var real: float = KitClock.real_delta(delta)
	heat = move_toward(heat, 0.0, real / tuning.heat_lasts)
	_look_back(real)
	for i in _parts.size():
		var to: float = wants(_parts[i])
		var takes: float = tuning.goes
		if to > deck.now[i]:
			takes = tuning.hand_comes if run.hand and _parts[i] == run.hand.id else tuning.comes
		if is_his:
			takes = tuning.looks
		deck.now[i] = move_toward(deck.now[i], to, real / takes)
		var db: float = maxf(linear_to_db(deck.now[i] * tuning.gain(_parts[i])), OFF)
		if not is_equal_approx(db, deck.set_to[i]):
			deck.set_to[i] = db
			deck.parts.set_sync_stream_volume(i, db)
	# Behind the pause, unless he is just setting how loud it is.
	var held: bool = get_tree().paused and run.hand != null and not run.over and not run.pause_menu.settings.sound.is_open
	var all: float = tuning.paused_share if held else (tuning.talk_share if run.story.talk.is_talking() else 1.0)
	_share = move_toward(_share, all, real / tuning.share_fade)
	_shut(move_toward(_paused, float(held), real / tuning.share_fade))
	var loud: float = tuning.master_db + linear_to_db(maxf(_share * PlaySettings.music_loudness(), 0.0001))
	if not is_equal_approx(loud, deck.volume_db):
		deck.volume_db = loud


# --- what is there ---------------------------------------------------------------

## How loud a part should be now, 0 to 1.
func wants(part: StringName) -> float:
	var at: int = _parts.find(part) - (_parts.size() - NOTES)
	if at >= 0:
		return _tune() * (tuning.fresh if _fresh[at] > 0.0 else 1.0) if _there[at] else 0.0
	var theirs: float = tuning.ground_past if run.story.is_past() else tuning.ground
	if run.hand == null or run.over:
		# Before a run and after it.
		return theirs * 0.5 if part == GROUND and not _is_still() else 0.0
	if _is_still():
		return 0.0
	match part:
		GROUND:
			return theirs
		CROWD:
			var many: int = run.swarm().query_count_in_radius(run.taln().global_position, tuning.crowd_reach)
			return sqrt(clampf(inverse_lerp(tuning.crowd_from, tuning.crowd_full, many), 0.0, 1.0))
		CLAST:
			if run.breaker.is_down or run.breaker.is_shut or run.story.is_quiet():
				return 0.0
			return tuning.clast_kneels if run.breaker_kneels() else tuning.clast_up
	if run.story.is_quiet() or not run.kit(part).owned:
		return 0.0
	return lerpf(tuning.hand_least, tuning.hand_most, heat) if part == run.hand.id else tuning.others


## At his wall nothing of theirs is there until they come again; afterwards nothing at all.
func _is_still() -> bool:
	return run.story.is_quiet() and (run.over or run.story.march.quiet != KitMarch.Quiet.COMING)


func _tune() -> float:
	if run.story.is_quiet():
		return 0.0 if run.over else tuning.tune_menu
	if run.hand == null or run.over:
		return tuning.tune_menu
	return tuning.tune_quiet if run.progress.in_spell() else tuning.tune_fight


# --- the ten notes ---------------------------------------------------------------

## Which of the ten are there.
func remembered() -> Array[bool]:
	var there: Array[bool] = []
	there.resize(NOTES)
	there.fill(true)
	var story: KitStory = run.story
	if story.march:
		# One goes with each thing he gives up. At his wall there is only his.
		for i in NOTES - 1:
			there[i] = i >= story.march.state.without.size() and not story.is_quiet()
	elif is_his or story.is_on() and not story.is_past():
		for i in NOTES - 1:
			there[i] = _who_share(i).any(_knows)
		there[NOTES - 1] = _what_if.get(tuning.his, not Meta.state().forgotten().has(tuning.his))
	return there


## The memories in one of the nine.
func _who_share(i: int) -> Array:
	return [tuning.notes[i]] + tuning.with.keys().filter(func(id: StringName) -> bool: return tuning.with[id] == tuning.notes[i])


## Whose picture is over a note: of two that share it, one that he still knows.
func stands_for(i: int) -> StringName:
	if i == NOTES - 1:
		return tuning.his
	var known: Array = _who_share(i).filter(_knows)
	return tuning.notes[i] if known.is_empty() else known[0]


## Whether it was there and he gave it up, or would.
func is_given(i: int) -> bool:
	if run.story.march:
		return i < run.story.march.state.without.size()
	var gone: Array[StringName] = Meta.state().forgotten()
	var whose: Array = [tuning.his] if i == NOTES - 1 else _who_share(i)
	return whose.any(func(id: StringName) -> bool: return gone.has(id) or not _what_if.get(id, true))


## The notes as they would be if he knew this one or didn't; nothing: as they are.
func suppose(id: StringName = &"", knows: bool = false) -> void:
	_what_if.clear()
	if id != &"":
		_what_if[id] = knows
	_there = remembered()


## Beats since it began, as he hears it.
func beat() -> float:
	return ((Time.get_ticks_msec() - deck.began) / 1000.0 - AudioServer.get_output_latency()) / BEAT


## 1 as a note is struck, down to 0 as it rings out, and as loud as it is.
func sounds(i: int) -> float:
	var since: float = fposmod(beat() - tuning.beats[i], NOTES)
	return maxf(0.0, 1.0 - since / RINGS) * minf(1.0, level(note(i)) / tuning.tune_menu)


## They have told it, and he hasn't given it up. Somebody who only tries a
## station knows what he would have been told by then.
func _knows(id: StringName) -> bool:
	if _what_if.has(id):
		return _what_if[id]
	if run.story.is_trying:
		return KitTalkText.TOPICS[id].from <= run.story.tuning.stations.find(run.story.station)
	return KitTalk.is_known(id) and not Meta.state().forgotten().has(id)


func _look_back(delta: float) -> void:
	for i in NOTES:
		_fresh[i] = maxf(0.0, _fresh[i] - delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOKS_EVERY
	var before: Array[bool] = _there
	_there = remembered()
	if run.hand == null or run.over:
		return
	for i in NOTES:
		if _there[i] and not before[i]:
			_fresh[i] = tuning.fresh_for


## Behind the pause it is farther off.
func _shut(share_of: float) -> void:
	if share_of == _paused:
		return
	_paused = share_of
	var bus: int = AudioServer.get_bus_index(BUS)
	if bus < 0:
		return
	AudioServer.set_bus_effect_enabled(bus, 0, share_of > 0.0)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = 18000.0 * pow(tuning.paused_cutoff / 18000.0, share_of)
