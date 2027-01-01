class_name KitHold
extends Node
## Between two Desolations (P2-173, spec v2.84): a map of Braize with nothing on it
## but him, them and the Well. Its nine stones go out one after the other, faster and
## faster, and sooner for whoever gets in; a Fused that he brings down lights one of
## them again. There is no way to keep it: how long he does is how many years it is
## until they come back to Roshar.

## How far off the waves come from, against how far the road goes.
const NEAR_FIRST := 2

var run: KitRun
var cycle: KitCycle
var tuning: KitCycleTuning
var seconds: float = 0.0
var wave: int = 0
var back: int = 0
## Which one of the four it is. The state goes on to the next Desolation while this map is
## still there for a picture or two.
var at: int = 0

var _next: float = 3.0
var _fused_left: float = 0.0
var _kinds: Array[StringName] = []


func _init(of: KitCycle) -> void:
	name = "KitHold"
	cycle = of
	at = of.state.at
	run = of.run
	tuning = KitCycle.TUNING


func begin() -> void:
	_fused_left = tuning.hold_fused
	# Those he has just met, or the last ones of all.
	_kinds.assign(KitCycle.KINDS_AT[cycle.state.at])
	for stone in run.all_stones():
		stone.is_down = true
		stone.is_shut = stone.is_breaker
		stone.visible = false
		stone.make_solid(false)
		if not stone.is_breaker:
			run.look_at_ground(stone)
	run.taln().reset_body(run.open_near(run.well_at() + (run._wave_from(0) - run.well_at()).normalized() * 9.0))
	run.camera().recenter()


## Years so far.
func years() -> int:
	return KitCycle.years_for(at, seconds)


func tick(delta: float) -> void:
	if run.over or run.is_looking():
		return
	seconds += delta
	_send(delta)
	var ninth: float = run.tuning.well_health / KitWell.MANY
	run.well_health = maxf(0.0, run.well_health - ninth / tuning.hold_stone * pow(2.0, seconds / tuning.hold_twice) * delta)
	if run.well_health <= 0.0:
		run.finish(Cycle.Outcome.CLOSED)


## What one of them costs, in the Well's Health.
func toll_of(type: SwarmType) -> float:
	var big: bool = type != null and (type.mass > run.tuning.big_mass or KitFused.KINDS.has(type.id))
	return run.tuning.well_health / KitWell.MANY * (tuning.hold_toll_big if big else tuning.hold_toll)


func _send(delta: float) -> void:
	_fused_left -= delta
	if _fused_left <= 0.0 and run.fused.ones.is_empty():
		# The clock for the next one begins once this one is down.
		_fused_left = tuning.hold_fused_again
		var kind: StringName = _kinds[back % _kinds.size()]
		if cycle.send_one(kind, tuning.fused_tougher[cycle.state.at] * (1.0 + 0.15 * back)):
			run.say(KitText.FUSED_COMES % KitText.FUSED[kind][0])
	elif not run.fused.ones.is_empty():
		_fused_left = tuning.hold_fused_again
	_next -= delta
	if _next > 0.0:
		return
	if run.swarm().get_alive_count() > run.tuning.most_alive:
		_next = 1.0
		return
	_next = tuning.hold_every
	wave += 1
	var size: float = tuning.hold_crowds[cycle.state.at] * run.tuning.hard_crowd[run.how_hard()] * (1.0 + tuning.run_level_crowd * cycle.state.level)
	var at: Vector3 = _from()
	var n: int = roundi(minf(run.tuning.walkers_most, tuning.hold_first + tuning.hold_more * (wave - 1)) * size)
	run.wave = wave
	run.send_ring(run.walker, n, at, 3.4)
	if wave >= tuning.hold_runners_from and wave % 2 == 0:
		run.send_ring(run.runner, roundi((2.0 + wave * 0.5) * size), at + Vector3.FORWARD * 2.0, 2.2)
	if wave >= tuning.hold_slingers_from and wave % 3 == 0:
		run.send_ring(run.slinger, 2, at + Vector3.FORWARD * 3.0, 1.6)
	if wave >= tuning.hold_brutes_from and wave % 3 == 1:
		run.send_ring(run.brute, 1 + wave / 12, at, 1.5)
	run.wave_sent.emit(wave)
	run.sounds.play(&"wave", at)


## From up the road, and later from any side of the Well.
func _from() -> Vector3:
	var well: Vector3 = run.well_at()
	var ahead: Vector3 = run._wave_from(0) - well
	ahead.y = 0.0
	var turn: float = 0.0 if wave <= NEAR_FIRST else run.rng.randf_range(-1.1, 1.1)
	return run.open_near(run.within_map(well + ahead.normalized().rotated(Vector3.UP, turn) * 44.0, 3.0))


func tougher() -> float:
	return (1.0 + tuning.hold_tougher * wave) * tuning.toughers[cycle.state.at] * (1.0 + tuning.run_level_tougher * cycle.state.level)


## One of the nine is lit again.
func fused_fell() -> void:
	back += 1
	run.well_health = minf(run.tuning.well_health, run.well_health + run.tuning.well_health / KitWell.MANY * tuning.hold_back)
	run.pop(KitText.HOLD_BACK, run.well_at() + Vector3.UP * 3.0)


func aim_text() -> String:
	return KitText.HOLD_AIM


func shown() -> Dictionary:
	return {"icon": &"years", "text": KitText.counted(KitText.HOLD_YEARS % years()), "share": -1.0, "hot": run.watch.presses}
