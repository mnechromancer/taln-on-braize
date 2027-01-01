class_name KitOnward
extends RefCounted
## A run in free play that goes on until the Well closes (P2-144, spec v2.58): he
## says so on the start screen. A Thunderclast that comes down ends nothing there.
## It is quiet for a while, some of the Well comes back, one of the lights behind
## the map goes out, and then the Fortresses come up out of the ground again, and
## behind them another Thunderclast. Each time they take more and more of them come.
## Numbers are in kit_onward_tuning.tres, his longest on each map is MetaState's.
##
## KitRun asks it when a Thunderclast has come down (takes), how much a stone has
## (tougher) and how many come (crowd). Everything else on the run goes on as ever.

## Another Thunderclast is down.
signal one_down(many: int)
## This one comes up out of the ground.
signal comes_up(stone: KitFoeStone)
## All of them stand again.
signal all_stand

## As much of it as stands in anybody's way as soon as it comes.
const LEAST := 0.05
## A stone's body is so far under when none of it can be seen, against its height.
const DEEP := 1.15

static var tuning: KitOnwardTuning = preload("res://data/tuning/kits/kit_onward_tuning.tres")

var run: KitRun
## This run is one of those.
var on: bool = false
## How many Thunderclasts have come down in it.
var fell: int = 0
## Which one there is now.
var kind: StringName = &""
## His longest here before this run: {fell, seconds}, empty for none.
var before: Dictionary = {}
## Whether this run went farther, once it is over.
var beaten: bool = false
## Lights he put out in it.
var lights: int = 0

## Seconds since the last one came down, -1 while there is one.
var _clock: float = -1.0
var _sunk: bool = false
## Those that haven't come up yet, in turn, and those on their way: {stone, share}.
var _waits: Array[KitFoeStone] = []
var _comes: Array[Dictionary] = []
var _well_left: float = 0.0
## So many waves fewer than there were is what the next one counts as.
var _waves_less: int = 0
var _well_a_second: float = 0.0


func _init(of: KitRun) -> void:
	run = of


## A run begins, and the Thunderclast it has first is this one.
func begin(with: StringName) -> void:
	reset()
	on = tuning.on and Meta.state().goes_on and not run.story.is_on() and not run.practice.on and run.cycle == null
	kind = with
	before = Meta.state().longest.get(run.layout.id, {})


func reset() -> void:
	on = false
	fell = 0
	beaten = false
	lights = 0
	_clock = -1.0
	_sunk = false
	_waits.clear()
	_comes.clear()
	_well_left = 0.0
	_waves_less = 0


## Between two of them.
func rests() -> bool:
	return _clock >= 0.0


## So many times as much a Fortress and the Thunderclast have by now.
func tougher() -> float:
	return pow(1.0 + tuning.stones_grow, fell)


## And so many times as many come.
func crowd() -> float:
	return pow(1.0 + tuning.crowd_grows, fell)


## So much of the Well comes back for the one that just fell: whole stones of its
## nine, fewer each time.
func well_back() -> float:
	return _gives() * run.tuning.well_health / KitWell.MANY


func _gives() -> int:
	return maxi(0, tuning.well_back - tuning.well_back_less * (fell - 1))


## How many of the nine have no light now, and how many of those get it back.
func stones_dark() -> int:
	return KitWell.MANY - ceili(KitWell.MANY * run.well_health / run.tuning.well_health)


func stones_back() -> int:
	return mini(_gives(), stones_dark())


## Waves get bigger and stronger by their number. After a fall they begin lower
## again: the first one, `next`, counts as the wave of that number in the tuning, and
## every one after it as one more. In sixes, so that what takes turns goes on doing so.
func count_from(next: int) -> void:
	_waves_less = maxi(0, 6 * roundi((next - tuning.wave_again - tuning.wave_more * (fell - 1)) / 6.0))


func counts_as(wave: int) -> int:
	return maxi(wave - _waves_less, 1)


## How many steps farther than in another run a kit can go by now.
func steps_more() -> int:
	return tuning.steps_more * fell


## He has brought down more here than ever before.
func is_farthest() -> bool:
	return fell > int(before.get("fell", 0))


# --- from one to the next --------------------------------------------------------------

## The Thunderclast has just come down. True: the run goes on.
func takes() -> bool:
	if not on or run.over:
		return false
	fell += 1
	_clock = 0.0
	_sunk = false
	_waits = run.outposts.duplicate()
	_well_left = well_back()
	_well_a_second = _well_left / tuning.well_back_in
	_turn_a_light()
	# Written down now, and not when it is over: he may quit before that.
	Meta.state().came_far(run.layout.id, fell, Cycle.director().play_time)
	one_down.emit(fell)
	return true


## One of the lights behind the map goes out, as after any run he Holds.
func _turn_a_light() -> void:
	if run.landmark() == null or not Meta.state().turn_light(run.layout.id, true, KitLandmark.LIGHTS):
		return
	lights += 1
	run.landmark().turn_one(false)
	run.sounds.play_later(KitLandmark.TUNING.waits, &"light_out", null)


func tick(delta: float) -> void:
	if _well_left > 0.0:
		var back: float = minf(_well_a_second * delta, _well_left)
		_well_left -= back
		run.well_health = minf(run.well_health + back, run.tuning.well_health)
	if not rests():
		return
	_clock += delta
	if not _sunk and _clock >= tuning.sinks_after:
		_sunk = true
		run.remains.leave_heap()
		run.breaker.sink(tuning.sinks_in)
	while not _waits.is_empty() and _clock >= tuning.stands_after + tuning.stands_apart * (run.outposts.size() - _waits.size()):
		_raise(_waits.pop_front())
	if run.breaker.is_down and _clock >= tuning.clast_after:
		kind = next_kind(kind)
		run.make_clast(kind)
		_raise(run.breaker)
	for one in _comes.duplicate() as Array[Dictionary]:
		one.share = minf(one.share + delta / tuning.rises_in, 1.0)
		var stone: KitFoeStone = one.stone
		stone.come_up(maxf(one.share, LEAST), DEEP)
		run.push_him_out(stone)
		if one.share >= 1.0:
			_comes.erase(one)
	if _waits.is_empty() and _comes.is_empty() and not run.breaker.is_down:
		_clock = -1.0
		all_stand.emit()


## The one after this. A map's own that isn't one of them comes once, then they do.
static func next_kind(after: StringName) -> StringName:
	return tuning.kinds[(tuning.kinds.find(after) + 1) % tuning.kinds.size()] if not tuning.kinds.is_empty() else after


## It comes out of the ground, whole and with more than the last one, and
## whatever is there has to go.
func _raise(stone: KitFoeStone) -> void:
	stone.set_up(run.full_health(stone), stone.is_breaker)
	stone.come_up(LEAST, DEEP)
	_clear(stone)
	if not stone.is_breaker:
		stone.stand_in_the_way(true)
		run.look_at_ground(stone)
		if stone.wheel:
			stone.wheel.reset()
		if run.turns:
			run.turns.give_back(stone)
	_comes.append({"stone": stone, "share": 0.0})
	run.fx.puff(stone.global_position + Vector3.UP * 0.3, 40, KitLook.PALETTE.color(&"rock"), 9.0, 0.4, 1.2)
	run.fx.ring(stone.global_position, stone.radius + 3.0, KitLook.foe_light(), 0.7)
	run.sounds.play(&"comes_up", stone.global_position)
	run.shake(clampf(0.7 - stone.gap_to(run.taln().global_position) / 70.0, 0.0, 0.4))
	comes_up.emit(stone)


func _clear(stone: KitFoeStone) -> void:
	var at: Vector3 = stone.global_position
	for block in run.blocks_near(at, stone.radius + 0.8):
		block.take_damage(9999.0)
	for one in run.structures().standing():
		if one is KitScent or Vector2(one.global_position.x - at.x, one.global_position.z - at.z).length() > stone.radius + 0.8:
			continue
		if one is KitUnit:
			one.global_position += _out(one.global_position, at) * (stone.radius + 1.2 - one.global_position.distance_to(at))
		else:
			one.crumble(false)
	var him: KitTaln = run.taln()
	if him.in_reach() and him.global_position.y < stone.height * 0.5 and stone.gap_to(him.global_position) <= 0.5:
		him.launch(Vector3.UP * tuning.throws_up + _out(him.global_position, at) * tuning.throws_out)


static func _out(at: Vector3, from: Vector3) -> Vector3:
	var way := Vector3(at.x - from.x, 0.0, at.z - from.z)
	return way.normalized() if way.length() > 0.05 else Vector3.BACK


# --- the end ---------------------------------------------------------------------------

## The Well is dark. How far he came is kept for this map.
func finish(seconds: float) -> void:
	if not on:
		return
	Meta.state().came_far(run.layout.id, fell, seconds)
	beaten = not before.is_empty() and (fell > int(before.fell) or fell == int(before.fell) and seconds > float(before.seconds))
