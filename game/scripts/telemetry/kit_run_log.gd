class_name KitRunLog
extends RefCounted
## What the telemetry writes down about a four-kit run (P2-45, spec v1.59):
## what he was given and when he used it first, which kit was in his hand and
## where he looked from, the waves and quiet spells, the Well, the outposts and
## the breaker, how often he went down, and how long a frame took on his
## machine. The TelemetryRecorder owns one for as long as such a run lasts.
##
## Events: kit_begin, came (a kit, an ability or a step), first_use, pick_due,
## hand, auto, wave, spell, combo (the first of each), outpost_fell,
## road_won, met (a new kind of enemy), elite_fell, student_shut, breaker_opened, breaker_rose, breaker_there (at the Well), rode (he was up on it), went_down,
## came_back, left_used (something he had left there before, P2-94), and at a station fell_through and gate (P2-51). Since P2-185
## also froze (one frame longer than FROZE_MS, and what was on then), point (one he earned in the campaign), asked and gave_up (the
## Final Desolation's question); kit_begin says which mode it is and how far he is in it, and the summary what
## he has bought by then. Every snapshot also says
## where he is, the kit in his hand, the Well, Braize's stones, what he and his
## kits did since the last one (uses) and the frames; the summary has the sums.

## A frame longer than this (ms) counts as slow.
const SLOW_FRAME_MS := 33.4
## And one longer than this he sees as a freeze.
const FROZE_MS := 120.0
const VIEWS: Dictionary[KitCamera.View, String] = {
	KitCamera.View.BEHIND: "behind", KitCamera.View.MAP: "map",
	KitCamera.View.OVER: "over", KitCamera.View.UNDER: "under",
}

var _run: KitRun
var _write: Callable
var _listen: Callable
## Since the last snapshot, and over the whole run. "meteor.cairn": by his
## hand, "meteor.cairn*": by itself.
var _uses: Dictionary[String, int] = {}
var _all_uses: Dictionary[String, int] = {}
var _hand_seconds: Dictionary[String, float] = {}
var _view_seconds: Dictionary[String, float] = {}
var _hand: StringName = &""
var _autos: Dictionary[StringName, bool] = {}
var _in_spell: bool = false
var _well_lost: float = 0.0
var _picked_from_ms: int = -1
## Frame times (ms), without what a pause or a menu took.
var _frames := PackedFloat32Array()
var _all_frames: int = 0
var _all_slow: int = 0
var _all_ms: float = 0.0
var _worst_ms: float = 0.0
var _last_us: int = -1
var _last_frame: int = -1
var _had_compiled: int = 0


## write: takes one event. listen: connects a signal for as long as the file is
## open.
func _init(run: KitRun, write: Callable, listen: Callable) -> void:
	_run = run
	_write = write
	_listen = listen
	listen.call(run.began, _on_began)
	listen.call(run.wave_sent, func(index: int) -> void:
		_write.call({"ev": "wave", "wave": index, "station": 0}))
	listen.call(run.outpost_fell, func(stone: KitFoeStone) -> void:
		_write.call({"ev": "outpost_fell", "id": _side(stone), "hand": _hand}))
	listen.call(run.onward.one_down, func(many: int) -> void: _write.call({"ev": "clast_down", "many": many, "well": snappedf(run.well_health, 0.1), "wave": run.wave}))
	listen.call(run.onward.all_stand, func() -> void: _write.call({"ev": "stand_again", "clast": run.onward.kind}))
	listen.call(run.breaker_opened, func() -> void: _write.call({"ev": "breaker_opened"}))
	listen.call(run.breaker_rose, func() -> void: _write.call({"ev": "breaker_rose", "by_itself": run.kneels_left() <= 0.0}))
	listen.call(run.breaker_there, func() -> void: _write.call({"ev": "breaker_there"}))
	listen.call(run.ride.got_off, func(thrown: bool) -> void: _write.call({"ev": "rode", "thrown": thrown}))
	listen.call(run.well_hit, func(amount: float) -> void: _well_lost += amount)
	listen.call(run.road_won, func(road: int) -> void:
		_write.call({"ev": "road_won", "id": String(run.layout.roads[road].id)}))
	listen.call(run.foes.met, func(kind: StringName) -> void: _write.call({"ev": "met", "id": kind, "wave": run.wave}))
	listen.call(run.foes.elite_fell, func(kind: StringName, seconds: float) -> void:
		_write.call({"ev": "elite_fell", "id": kind, "seconds": snappedf(seconds, 0.1), "hand": _hand}))
	listen.call(run.foes.shut, func(kit: StringName) -> void: _write.call({"ev": "student_shut", "kit": kit, "hand": _hand}))
	listen.call(run.combo_done, func(id: StringName, _at: Vector3, first: bool) -> void:
		if first:
			_write.call({"ev": "combo", "id": id}))
	listen.call(run.taln().went_down, func() -> void:
		_write.call({"ev": "went_down", "at": _place(), "hand": _hand}))
	listen.call(run.taln().came_back, func() -> void: _write.call({"ev": "came_back"}))
	listen.call(run.progress.learned, func(kit: Kit, ability: StringName) -> void: _came(kit, ability))
	listen.call(run.progress.stepped, func(kit: Kit) -> void: _came(kit, &"step"))
	listen.call(run.progress.knew, func(kit: Kit) -> void: _came(kit, kit.knack))
	listen.call(run.progress.took, _on_took)
	listen.call(run.progress.came_back, func(kit: Kit) -> void: _came(kit, &"kit"))
	listen.call(run.story.fell_through, func(_at: Vector3) -> void: _write.call({"ev": "fell_through", "at": _place()}))
	listen.call(run.story.talk.began, func(what: StringName, index: int) -> void:
		_write.call({"ev": "talk", "id": what, "piece": index}))
	listen.call(run.story.talk.stopped, func(what: StringName, index: int, line: int) -> void:
		_write.call({"ev": "talk_stopped", "id": what, "piece": index, "line": line}))
	listen.call(run.remains.used, func(what: StringName) -> void: _write.call({"ev": "left_used", "id": what, "hand": _hand}))
	if run.turns:
		listen.call(run.turns.turned, func(ring: KitTurns.Ring) -> void: _write.call({"ev": "ring", "id": ring.def.id, "his": ring.his, "caught": ring.met.values().count(true)}))
		listen.call(run.turns.taken, func(ring: KitTurns.Ring) -> void: _write.call({"ev": "ring_taken", "id": ring.def.id}))
		listen.call(run.turns.broken, func(ring: KitTurns.Ring, _at: Vector3) -> void: _write.call({"ev": "ring_broken", "id": ring.def.id}))
	if run.gates:
		listen.call(run.gates.shut, func(index: int) -> void: _write.call({"ev": "gate", "shut": index}))
	listen.call(run.progress.hinted, func(text: String) -> void: _write.call({"ev": "hint", "text": text}))
	listen.call(run.progress.pick_due, func(from: Array[Kit]) -> void:
		_picked_from_ms = Time.get_ticks_msec()
		_write.call({"ev": "pick_due", "from": from.map(func(kit: Kit) -> StringName: return kit.id)}))
	for kit in run.kits:
		listen.call(kit.used, _on_used.bind(kit))


## Every drawn frame while the run isn't paused.
func tick(delta: float) -> void:
	_time_frame()
	# Seconds as he lived them: the world slows down in some views.
	delta = KitClock.real_delta(delta)
	var hand: StringName = _run.hand.id if _run.hand else &""
	if hand != _hand:
		_hand = hand
		_write.call({"ev": "hand", "kit": hand})
	_hand_seconds[String(hand)] = _hand_seconds.get(String(hand), 0.0) + delta
	var view: String = _view()
	_view_seconds[view] = _view_seconds.get(view, 0.0) + delta
	for kit in _run.owned_kits():
		if _autos.get(kit.id, true) != kit.auto_on:
			_write.call({"ev": "auto", "kit": kit.id, "on": kit.auto_on})
		_autos[kit.id] = kit.auto_on
	if _run.progress.in_spell() != _in_spell:
		_in_spell = _run.progress.in_spell()
		if _in_spell:
			_write.call({"ev": "spell", "wave": _run.wave})


## What a snapshot of this run says besides the usual.
func add_to_snapshot(event: Dictionary) -> void:
	event["wave"] = _run.wave
	event["at"] = _place()
	event["hand"] = _hand
	event["view"] = _view()
	event["well"] = snappedf(_run.well_health, 0.1)
	event["well_lost"] = snappedf(_well_lost, 0.1)
	event["stones"] = _stones()
	event["army"] = _run.units().size()
	event["uses"] = _uses.duplicate()
	if not _frames.is_empty():
		event["frames"] = _frame_facts()
	_uses.clear()
	_well_lost = 0.0
	_frames.clear()


func add_to_summary(event: Dictionary) -> void:
	var book: Array[Dictionary] = []
	for one in _run.progress.book:
		book.append({"at": snappedf(one.at, 0.1), "kit": one.kit, "what": one.what, "used": snappedf(one.used, 0.1)})
	event["wave"] = _run.wave
	event["came"] = book
	event["kits"] = _run.owned_kits().map(func(kit: Kit) -> StringName: return kit.id)
	event["well"] = snappedf(_run.well_health, 0.1)
	event["stones"] = _stones()
	event["downs"] = _run.taln().downs
	event["foes_came"] = _run.foes.came.duplicate()
	event["foes_fell"] = _run.foes.fell.duplicate()
	event["combos"] = _run.combos.duplicate()
	if _run.habit:
		event[_run.habit.called()] = {"runs": _run.habit.runs, "over_him": _run.habit.over_him, "ends": _run.habit.ends.duplicate()}
	event["uses"] = _all_uses.duplicate()
	event["hand_seconds"] = _rounded(_hand_seconds)
	event["view_seconds"] = _rounded(_view_seconds)
	event["map"] = _run.layout.id
	if _run.onward.on:
		event["clasts_down"] = _run.onward.fell
	event["at_station"] = _station()
	if _run.story.chapter:
		event["tree"] = Meta.state().tree.duplicate()
	event["grounds"] = _grounds()
	if _all_frames > 0:
		event["frames"] = {"n": _all_frames, "mean": snappedf(_all_ms / _all_frames, 0.01),
				"worst": snappedf(_worst_ms, 0.01), "slow": _all_slow}


func _on_began(first: StringName, everything: bool) -> void:
	_write.call({"ev": "kit_begin", "first": first, "everything": everything, "goes_on": _run.onward.on, "map": _run.layout.id, "at_station": _station(), "without": " ".join(_run.story.without.map(func(one: KitStation) -> String: return String(one.id))),
			"way": _run.story.march.state.at + 1 if _run.story.march else 0, "marks": Meta.state().station_marks, "kits_most": _run.progress.kits_most,
			"held_before": Meta.state().kit_runs_held, "comes": _run.tuning.comes, "many": _run.tuning.many}.merged(_mode()))
	if _run.story.final:
		_listen.call(_run.story.final.break_due, func() -> void: _write.call({"ev": "asked", "for": _names(_run.story.final.state.asking), "wave": _run.wave}))
		_listen.call(_run.well_back, func() -> void: _write.call({"ev": "gave_up", "what": _run.story.final.state.lost[-1]}))
	if _run.story.chapter:
		_listen.call(_run.story.chapter.earned, func(bit: int) -> void: _write.call({"ev": "point", "what": bit, "wave": _run.wave}))
	for one in _run.progress.book:
		_write.call({"ev": "came", "kit": one.kit, "what": one.what})


## Which of the modes this run is, and how far he is in it.
func _mode() -> Dictionary:
	if _run.practice.on:
		return {"mode": "practice"}
	if _run.cycle:
		var of: KitCycle.State = _run.cycle.state
		return {"mode": "hold" if _run.cycle.is_hold() else "desolation", "at": of.at + 1, "level": of.level, "people": of.people, "twist": of.twist,
				"has_kits": _names(of.kits), "has": _names(of.gains), "ways": _names(of.ways), "lessons": of.lessons.duplicate()}
	if _run.story.final:
		var of: KitFinal.State = _run.story.final.state
		return {"mode": "final", "at": of.legs + 1, "years": of.years(), "has": _names(of.gains), "lost": _names(of.lost), "tree": of.tree.duplicate()}
	if _run.story.march:
		return {"mode": "way"}
	if _run.story.is_trying:
		return {"mode": "try"}
	if _run.story.chapter:
		return {"mode": "campaign", "twice": _run.story.chapter.twice, "points": KitTree.points_all(), "tree": Meta.state().tree.duplicate()}
	return {"mode": "past" if _run.story.is_past() else "station" if _run.story.is_on() else "free"}


static func _names(from: Array[StringName]) -> String:
	return " ".join(from.map(func(one: StringName) -> String: return String(one)))


func _came(kit: Kit, what: StringName) -> void:
	_write.call({"ev": "came", "kit": kit.id, "what": what, "wave": _run.wave, "hand": _hand})


func _on_took(kit: Kit) -> void:
	# The start screen says it of the first kit too, for the HUD's card.
	if _picked_from_ms < 0:
		return
	_came(kit, &"kit")
	_write.call({"ev": "pick", "kit": kit.id, "seconds": snappedf((Time.get_ticks_msec() - _picked_from_ms) / 1000.0, 0.1)})
	_picked_from_ms = -1


func _on_used(ability: StringName, by_itself: bool, kit: Kit) -> void:
	var key: String = "%s.%s%s" % [kit.id, ability, "*" if by_itself else ""]
	if not by_itself and not _all_uses.has(key):
		_write.call({"ev": "first_use", "kit": kit.id, "what": ability})
	_uses[key] = _uses.get(key, 0) + 1
	_all_uses[key] = _all_uses.get(key, 0) + 1


## The first frame after a pause isn't counted: it has the pause in it.
func _time_frame() -> void:
	var now: int = Time.get_ticks_usec()
	var frame: int = Engine.get_process_frames()
	if frame == _last_frame + 1 and _last_us >= 0:
		var ms: float = (now - _last_us) / 1000.0
		_frames.append(ms)
		_all_frames += 1
		_all_ms += ms
		_worst_ms = maxf(_worst_ms, ms)
		if ms > SLOW_FRAME_MS:
			_all_slow += 1
		if ms > FROZE_MS:
			_write.call({"ev": "froze", "ms": roundi(ms), "view": _view(), "hand": _hand, "wave": _run.wave, "alive": _run.swarm().get_alive_count(), "compiled": _compiled() - _had_compiled,
					"on_top": DisplayServer.window_is_focused()})
		_had_compiled = _compiled()
	_last_us = now
	_last_frame = frame


## How many pipelines the engine has made so far while it was drawing: the first look at
## something new can take it a while.
static func _compiled() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


## "ground.kit": how he did on that kind of ground with that kit in his hand.
func _grounds() -> Dictionary:
	var out: Dictionary = {}
	for key in _run.by_ground:
		var one: KitRun.OnGround = _run.by_ground[key]
		out[key] = {"seconds": snappedf(one.seconds, 0.1), "kills": one.kills, "hurt": roundi(one.hurt)}
	return out


func _frame_facts() -> Dictionary:
	var sorted: PackedFloat32Array = _frames.duplicate()
	sorted.sort()
	var sum: float = 0.0
	var slow: int = 0
	for ms in sorted:
		sum += ms
		if ms > SLOW_FRAME_MS:
			slow += 1
	return {"n": sorted.size(), "mean": snappedf(sum / sorted.size(), 0.01),
			"p99": snappedf(sorted[mini(sorted.size() - 1, floori(sorted.size() * 0.99))], 0.01),
			"worst": snappedf(sorted[-1], 0.01), "slow": slow}


func _view() -> String:
	return "sight" if _run.camera().sighted else VIEWS[_run.camera().view]


func _place() -> Array:
	var at: Vector3 = _run.taln().global_position
	return [snappedf(at.x, 0.1), snappedf(at.z, 0.1)]


## Which of his story's stations it is, or nothing.
func _station() -> String:
	return String(_run.story.station.id) if _run.story.is_on() else ""


func _side(stone: KitFoeStone) -> String:
	if stone == _run.breaker:
		return "breaker"
	return String(_run.layout.roads[stone.road].id)


func _stones() -> Dictionary:
	var out: Dictionary = {}
	for stone in _run.all_stones():
		out[_side(stone)] = roundi(maxf(stone.hp, 0.0))
	return out


func _rounded(from: Dictionary[String, float]) -> Dictionary:
	var out: Dictionary = {}
	for key in from:
		out[key] = snappedf(from[key], 0.1)
	return out
