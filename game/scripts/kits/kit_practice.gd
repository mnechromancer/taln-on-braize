class_name KitPractice
extends RefCounted
## Practice (P2-147, spec v2.61): from the start screen or the pause he picks one
## of theirs, a Fortress or a Thunderclast, and it stands before him within a
## second. He has all four kits with everything. Once it is down there is
## another, for as long as he likes, and he sees how long each took. No waves
## come, nothing gets into the Well, and nothing of it is kept but how many he has
## brought down and his fastest. Numbers are in kit_practice_tuning.tres.
##
## It is a run in free play with `on` set (KitRun.begin): KitRun asks it before a
## wave comes, before the Well loses anything and when a stone has fallen.

## They stand there.
signal came(what: StringName)
## They are down: after so many seconds, or INF where some got into the Well.
signal down(what: StringName, seconds: float, best: bool)

const CROWD := &"crowd"
const CLAST := &"clast"
const RAM := &"ram"
const HAND := &"hand"
const FORT := &"fort"
const WHEEL := &"wheel"
## In the order of the screen.
const ALL: Array[StringName] = [CROWD, &"kit_bearer", &"kit_lamp", &"kit_duelist", &"kit_student", &"kit_porter", FORT, WHEEL, CLAST, RAM, HAND]
const CLASTS: Dictionary[StringName, StringName] = {CLAST: &"", RAM: KitClast.RAM, HAND: KitClast.HAND}
## Metres between two places on a road that are looked at.
const APART := 2.0
## Not so close to the Well that they would be in it.
const FROM_WELL := 12.0

static var tuning: KitPracticeTuning = preload("res://data/tuning/kits/kit_practice_tuning.tres")
## What the next start screen begins with by itself: another map had to be loaded for it.
static var chosen: StringName = &""
## The station whose Well closed before he came here, as he played it, or empty (P2-151).
static var back_to: StringName = &""
static var back_also: StringName = &""
static var back_to_try: bool = false

var run: KitRun
var on: bool = false
var what: StringName = &""
## How many of these he has brought down since he picked them, and how long the last took.
var many: int = 0
var last: float = -1.0

## Seconds they have stood there, and until there are others, -1 while there are some.
var _clock: float = 0.0
var _next: float = -1.0
## The Fortress or Thunderclast it is about, or null.
var stone: KitFoeStone
## So many had fallen and got in when these came.
var _fell: int = 0
var _in: int = 0


func _init(of: KitRun) -> void:
	run = of
	run.foes.met.connect(func(kind: StringName) -> void: _meet(kind))
	run.breaker_opened.connect(func() -> void: _meet(kind_of(run.breaker)))
	run.taln().came_back.connect(_on_came_back)
	for one in run.all_stones():
		one.fell.connect(func(which: KitFoeStone) -> void: _count(kind_of(which)))
	run.ended.connect(func(_how: Cycle.Outcome) -> void: _count_run())


# --- what there is -------------------------------------------------------------------

static func icon(id: StringName) -> StringName:
	match id:
		CROWD:
			return &"they"
		FORT:
			return &"fortress"
		WHEEL:
			return &"fortress_round"
	return KitFoeStone.ICONS[CLASTS[id]] if CLASTS.has(id) else id


static func kind_of(which: KitFoeStone) -> StringName:
	return CLASTS.find_key(which.kind) if which.is_breaker else WHEEL if which.wheel else FORT


## Whether he has met it in a run: until then he can't pick it, testers aside.
static func is_met(id: StringName, all: bool) -> bool:
	return all or id in [CROWD, FORT] or Meta.state().downed.has(id) or Meta.state().kit_hints.has(id)


## Where it can be: here, or on the first of the maps that has one.
static func map_for(id: StringName, here: KitMapLayout, maps: Array[StringName]) -> StringName:
	# On some maps every Fortress is a round one, on most of them none is.
	var fits := func(map: KitMapLayout) -> bool:
		return map.goal == KitMapLayout.Goal.WELL and (id not in [FORT, WHEEL] or map.roads.any(func(road: KitRoad) -> bool: return (road.fort == KitFoeStone.WHEEL) == (id == WHEEL)))
	if fits.call(here):
		return here.id
	for map in maps:
		if fits.call(KitMapLayout.of(map)):
			return map
	return &"round" if id == WHEEL else KitMapLayout.FIRST


## Whom he could do with after a run whose Well has closed: the Thunderclast that got in,
## or whoever brought him down most. Nobody where nothing has its name, on Roshar, or on
## the whole way (P2-151).
func due() -> StringName:
	if not tuning.on or run.well_health > 0.0 or run.story.is_past() or run.story.march or run.cycle or run.story.has_rule(KitStation.Rule.NAMES):
		return &""
	if run.stone_got_in:
		return kind_of(run.breaker)
	var times: Dictionary[StringName, int] = {}
	for by in run.noticed.downs_by:
		var id: StringName = whose(by)
		times[id] = times.get(id, 0) + run.noticed.downs_by[by]
	var best: StringName = &""
	for id in times:
		if times[id] >= tuning.due_downs and (best == &"" or times[id] > times[best]):
			best = id
	return best


## Whose picture goes with a blow (KitTaln.struck_by); whoever has no trade is one of a crowd.
static func whose(by: StringName) -> StringName:
	for id in ALL:
		if icon(id) == by:
			return id
	return CROWD


## None of these yet, but he knows who that is.
func _meet(id: StringName) -> void:
	if not on and not Meta.state().downed.has(id):
		Meta.state().bring_down({id: 0})


## In a run: a stone counts as it falls, the others at its end.
func _count(id: StringName) -> void:
	if not on:
		Meta.state().bring_down({id: 1})


func _count_run() -> void:
	var all: Dictionary = {}
	for id in ALL:
		if run.foes.fell.get(id, 0) > 0:
			all[id] = run.foes.fell[id]
	if not all.is_empty():
		Meta.state().bring_down(all)


# --- from one to the next ------------------------------------------------------------

## He has picked it, from the start screen or in the middle of another.
func begin(id: StringName) -> void:
	var hand: StringName = run.hand.id if on and run.hand else KitChapter.first_kit(trial_kits()) if KitTree.on_trial else &"meteor"
	many = 0
	last = -1.0
	_start(id, hand)


## Everything from the beginning, with this one there and the same kit in his hand. The
## others do nothing by themselves until he says so, or there is nothing left for him.
func _start(id: StringName, hand: StringName) -> void:
	var by_themselves: Array[bool] = []
	by_themselves.assign(run.kits.map(func(kit: Kit) -> bool: return on and kit.auto_on))
	on = true
	what = id
	_next = -1.0
	stone = null
	Meta.state().hints_rest = true
	run.begin(hand, true, true)
	# Not down from the start screen's picture first, as in a run: they are here already.
	run.camera().lifted_share = 0.0
	run.camera().sinks_in = 0.0
	run.camera().recenter()
	for i in run.kits.size():
		run.kits[i].auto_on = by_themselves[i]
	if id in [FORT, WHEEL]:
		for one in run.outposts:
			if stone == null and kind_of(one) == id:
				stone = one
	elif CLASTS.has(id):
		run.make_clast(CLASTS[id])
		stone = run.breaker
		stone.set_up(run.full_health(stone), false)
		stone.open_up()
		run.breaker_opened.emit()
	if stone:
		_stand_before(stone)
		_clock = 0.0
		came.emit(id)
	else:
		run.taln().reset_body(_place(run.well_at(), tuning.from_well))
		run.camera().recenter()
		_send()


## Those he can try things out with: the ones he has come to.
func trial_kits() -> Array[StringName]:
	var out: Array[StringName] = run.story.kits_held()
	for kit in KitTree.KITS:
		if not out.has(kit) and KitTree.spent(kit) > 0:
			out.append(kit)
	return out if not out.is_empty() else [&"meteor"] as Array[StringName]


## What it is doing now belongs to no run any more.
func stop() -> void:
	on = false
	# Another map had to be loaded for the one he picked: there it goes on.
	if chosen == &"":
		KitTree.end_trial()
	what = &""
	Meta.state().hints_rest = false


func tick(delta: float) -> void:
	if not on:
		return
	_clock += delta
	if _next > 0.0:
		_next -= delta
		if _next <= 0.0:
			if stone:
				_start(what, run.hand.id if run.hand else &"meteor")
			else:
				_send()
		return
	if stone:
		return
	if what == CROWD:
		if run.swarm().get_alive_count() <= tuning.crowd_left:
			# The last ones aren't worth looking for.
			run.swarm().kill_in_radius(run.taln().global_position, 500.0, 999.0)
			_done(1, run.got_in == _in)
	elif run.foes.nearest_of(what).is_empty():
		var fell: int = run.foes.fell.get(what, 0) - _fell
		_done(fell, fell >= tuning.many.get(what, 1))


## A stone has come down. True: this is what he practises on, and the run goes on.
func takes(which: KitFoeStone) -> bool:
	if not on:
		return false
	if which == stone and _next < 0.0:
		run.breaker_walks = false
		run.strikes_well = false
		_done(1, true)
	return true


## The others stand there and do nothing meanwhile.
func keeps_still(which: KitFoeStone) -> bool:
	return on and which != stone


func _done(fell: int, all: bool) -> void:
	many += fell
	last = _clock if all else INF
	_next = tuning.again_stone if stone else tuning.again
	if fell > 0:
		Meta.state().bring_down({what: fell})
	var best: bool = all and Meta.state().was_as_fast(what, _clock)
	down.emit(what, last, best)
	run.say(KitText.practice_done(_clock, best) if all else KitText.PRACTICE_IN)


## They come on a road, as far from him as he can see who it is.
func _send() -> void:
	_next = -1.0
	_clock = 0.0
	_fell = run.foes.fell.get(what, 0)
	_in = run.got_in
	# From behind him, seen from the Well, or half of them would be in it at once.
	var at: Vector3 = _place(run.taln().global_position, tuning.far, -0.3)
	var away: Vector3 = (at - run.well_at()).normalized()
	if run.taln().is_up() and many == 0:
		_look_at(at)
	run.send_ring(run.walker, tuning.walkers.get(what, 0), at + away * 3.0, 4.5)
	if what == CROWD:
		run.send_ring(run.runner, tuning.crowd_runners, at + away * 6.0, 3.0)
		run.send_ring(run.slinger, tuning.crowd_slingers, at + away * 9.0, 2.0)
		run.send_ring(run.brute, tuning.crowd_brutes, at + away * 7.0, 0.0)
	else:
		var n: int = tuning.many.get(what, 1)
		for i in n:
			run.foes.send(KitFoes.KINDS[what], at + Vector3((i - (n - 1) * 0.5) * 3.0, 0.0, 0.0), tuning.tougher)
	came.emit(what)


## The place on a road whose distance from there is nearest to so much.
## `by_well`: rather nearer the Well (above 0) or farther from it, so much for each metre.
func _place(from: Vector3, far: float, by_well: float = 0.0) -> Vector3:
	var best: Vector3 = from
	var least: float = INF
	var well: Vector3 = run.well_at()
	for road in run.layout.roads:
		for i in range(1, road.points.size()):
			var a: Vector3 = KitMapLayout.on_ground(road.points[i - 1])
			var b: Vector3 = KitMapLayout.on_ground(road.points[i])
			var steps: int = maxi(1, ceili(a.distance_to(b) / APART))
			for k in steps + 1:
				var at: Vector3 = a.lerp(b, k / float(steps))
				if at.distance_to(well) < FROM_WELL or not run.on_map(at, 2.0):
					continue
				var off: float = absf(at.distance_to(from) - far) + at.distance_to(well) * by_well
				if off < least:
					least = off
					best = at
	return run.open_near(best)


func _stand_before(which: KitFoeStone) -> void:
	run.taln().reset_body(_place(which.global_position, tuning.stone_far, 0.2))
	run.camera().recenter()
	_look_at(which.global_position)


## He went down before one that stands far from where he comes back.
func _on_came_back() -> void:
	if on and stone and not stone.is_down:
		_stand_before(stone)


func _look_at(at: Vector3) -> void:
	run.camera().yaw = KitTaln.bearing_of(at - run.taln().global_position)


# --- what he sees of it --------------------------------------------------------------

## How much of the wait for the next one is over; 0 while there is somebody to fight.
func again_share() -> float:
	return clampf(1.0 - _next / (tuning.again_stone if stone else tuning.again), 0.001, 1.0) if _next > 0.0 else 0.0


func aim_text() -> String:
	return KitText.practice_aim(what, many, Meta.state().practice_best.get(what, 0.0), has_bar())


## Whether the HUD has a bar for the one he practises on: the elites and what is made of stone.
func has_bar() -> bool:
	return stone != null or KitFoes.ELITES.has(what)
