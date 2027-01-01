class_name KitBets
extends RefCounted
## Toa'uma bets that Taln can't do something (P2-116, spec v2.30): so many under
## one landing, so long without a blow, the next elite in so many seconds. Taln
## does it, and Toa'uma pays: as soon as enough of them are near he shouts, they
## stagger, and every button is ready. The time is up, and Taln puts a stone in the
## pot. With each stone Toa'uma is heard a little farther, so both are worth something.
##
## Taln did it, and he asks for more the next time; he didn't, and for less
## (MetaState.bet_next). Only at his stations, on Braize, where they
## talk at all; not where nobody counts. KitRun makes it and ticks it, the HUD
## shows it (KitBetChip).

signal asked(bet: KitBet, many: int)
signal was_done(bet: KitBet)
signal ran_out(bet: KitBet)
## Nobody came that he could have done it with. Nobody pays.
signal came_to_nothing(bet: KitBet)
signal bellowed(at: Vector3, radius: float, hits: int)

## WAITS for the next one, ON as long as Taln has time, PAYS until Toa'uma has shouted.
enum State { WAITS, ON, PAYS }

const CROWD := &"crowd"
const FAST := &"fast"
const AIR := &"air"
const SICK := &"sick"
const CRUSH := &"crush"
const GIANT := &"giant"
const ELITE := &"elite"
const CLEAN := &"clean"
## So many of them struck at once.
const STRIKES: Array[StringName] = [CROWD, SICK, CRUSH]
const FIRST := &"bet.first"
const DONE := &"bet.done"
const SHOUT := &"bet.shout"
const NOT := &"bet.not"
const POT := &"bet.pot"

## So many places where his shout throws dust up.
const DUST := 14

static var tuning: KitBetsTuning = preload("res://data/tuning/kits/kit_bets_tuning.tres")

var run: KitRun
var state: State = State.WAITS
## What he bets now, or null; how many, how long Taln still has, and how far he is.
var bet: KitBet
var many: int = 0
var left: float = 0.0
var now: float = 0.0
## This run's: how often he bet, how often Taln did it, and how many stones that cost him.
var times: int = 0
var done: int = 0
var stones: int = 0
## The best and the last one of each kind in this run.
var best: Dictionary[StringName, float] = {}
var last: Dictionary[StringName, float] = {}

var _next: float = 0.0
var _said: bool = false
var _was: StringName = &""
## Asked for the next time where nothing is kept.
var _next_many: Dictionary[StringName, int] = {}
var _air: float = 0.0
var _clean: float = 0.0
var _dice := RandomNumberGenerator.new()


func _init(of: KitRun) -> void:
	run = of
	run.landed_hard.connect(func(_at: Vector3, speed: float, hits: int) -> void:
		_count(CROWD, hits)
		_count(FAST, speed))
	run.plague().went_off.connect(func(chain: int) -> void: _count(SICK, chain))
	run.wall_crushed.connect(func(hits: int) -> void: _count(CRUSH, hits))
	run.summon().bound.connect(func() -> void: _count(GIANT, 1.0))
	run.foes.elite_fell.connect(func(_kind: StringName, seconds: float) -> void: _count(ELITE, seconds))
	run.taln().came_down.connect(func(_speed: float, _fall: float) -> void: _come_down())
	run.began.connect(func(_first: StringName, _everything: bool) -> void: begin())


func begin() -> void:
	state = State.WAITS
	bet = null
	times = 0
	done = 0
	stones = 0
	last.clear()
	best.clear()
	_next_many = Meta.state().bet_next.duplicate()
	_was = Meta.state().bet_last
	_next = tuning.first_after
	_air = 0.0
	_clean = 0.0
	_dice.seed = Cycle.director().seed_for("bets")


## Whether he bets anything on this run.
func is_on() -> bool:
	var story: KitStory = run.story
	return tuning.on and story.is_on() and not story.is_past() and not story.is_quiet() and story.final == null and not story.has_rule(KitStation.Rule.COUNT) \
			and Meta.state().talk_much == KitTalk.Much.ALL \
			and (story.is_trying or story.march != null or Meta.state().stations_held.size() >= tuning.held_least)


func tick(delta: float) -> void:
	if not is_on():
		_take_back()
		if run.story.talk:
			run.story.talk.makes_room = false
		return
	_watch(delta)
	match state:
		State.WAITS:
			_next -= delta
			var is_due: bool = _next <= 0.0 and times < tuning.a_run
			run.story.talk.makes_room = is_due
			if is_due and _may_ask():
				run.story.talk.makes_room = false
				_ask()
		State.ON:
			# The time runs from when he has said it.
			_said = _said or not run.story.talk.is_about(bet.id)
			if _said:
				left -= delta
			if left <= 0.0:
				_time_is_up()
		State.PAYS:
			# Once he has said it, and as soon as it is worth it.
			_said = _said or run.story.talk.is_at_the_end_of(DONE) or not run.story.talk.is_or_will_be(DONE)
			left -= delta
			if left <= 0.0 or (_said and run.taln().in_reach()
					and run.swarm().query_count_in_radius(run.taln().global_position, reach() * tuning.worth_within) >= tuning.worth):
				_shout()


# --- what Taln does --------------------------------------------------------------

func _watch(delta: float) -> void:
	var body: KitTaln = run.taln()
	if body.state == KitTaln.State.AIR:
		_air += delta
		_so_far(AIR, _air)
	else:
		_come_down()
	if body.since_hurt < _clean and _clean > 0.0:
		last[CLEAN] = _clean
		_clean = 0.0
		if bet and bet.id == CLEAN:
			now = 0.0
	if body.in_reach() and run.swarm().query_count_in_radius(body.global_position, tuning.among_within) >= tuning.among:
		_clean += delta
		_so_far(CLEAN, _clean)


func _come_down() -> void:
	if _air >= tuning.air_least:
		last[AIR] = _air
	_air = 0.0
	if bet and bet.id == AIR and state == State.ON:
		now = 0.0


## Something he has just done, once and for all.
func _count(id: StringName, much: float) -> void:
	if run.over or not is_on() or much <= 0.0:
		return
	last[id] = much
	_so_far(id, much)
	# The next one it was, and that took too long.
	if state == State.ON and bet.id == id and bet.less:
		_time_is_up()


func _so_far(id: StringName, much: float) -> void:
	var kind: KitBet = kind_of(id)
	if kind == null:
		return
	if not best.has(id) or (much < best[id] if kind.less else much > best[id]):
		best[id] = much
	if state != State.ON or bet != kind:
		return
	now = much if id in [AIR, CLEAN] or bet.less else maxf(now, much)
	if roundi(much) <= many if bet.less else floori(much) >= many:
		_has_done_it()


# --- the bet ---------------------------------------------------------------------

static func kind_of(id: StringName) -> KitBet:
	for one in tuning.bets:
		if one.id == id:
			return one
	return null


## So many he asks for.
func many_of(kind: KitBet) -> int:
	return _next_many.get(kind.id, kind.first)


## And the next time, after this went one way or the other: at least one more or fewer.
func many_after(kind: KitBet, asked_for: int, did_it: bool) -> int:
	var goes_up: bool = did_it != kind.less
	var times_it: float = tuning.harder if did_it else tuning.easier
	var next: float = asked_for / times_it if kind.less else asked_for * times_it
	return clampi(maxi(ceili(next), asked_for + 1) if goes_up else mini(floori(next), asked_for - 1),
			mini(kind.least, kind.most), maxi(kind.least, kind.most))


## Only while it is quiet, as for a story, and nothing else is about to be said.
func _may_ask() -> bool:
	var talk: KitTalk = run.story.talk
	return talk.is_quiet() and not talk.is_busy() and not talk.is_urgent() and not run.is_looking()


## What he could bet now.
func open_bets() -> Array[KitBet]:
	return tuning.bets.filter(func(one: KitBet) -> bool:
		if one.id == _was or KitTalkText.pieces(StringName("bet." + one.id)).is_empty():
			return false
		if one.kit == &"":
			return one.id != ELITE or run.foes.elites().is_empty()
		# Where the kits have no names and change by themselves, none of theirs.
		var kit: Kit = run.kit(one.kit)
		return not run.story.has_rule(KitStation.Rule.NAMES) and kit.owned and (one.ability == &"" or kit.knows(one.ability)))


func _ask() -> void:
	var open: Array[KitBet] = open_bets()
	if open.is_empty():
		_next = tuning.again_after
		return
	var weights := PackedFloat32Array(open.map(func(one: KitBet) -> float: return tuning.in_hand if run.hand and run.hand.id == one.kit else 1.0))
	ask(open[_dice.rand_weighted(weights)])


## He bets this now.
func ask(kind: KitBet) -> void:
	bet = kind
	many = many_of(kind)
	left = kind.seconds
	now = 0.0
	# What he did before that doesn't count.
	_air = 0.0
	_clean = 0.0
	_said = false
	_was = kind.id
	times += 1
	state = State.ON
	if KitTalk.has_fresh(FIRST):
		_say(FIRST)
	_say(StringName("bet." + kind.id))
	asked.emit(kind, many)


func _has_done_it() -> void:
	done += 1
	state = State.PAYS
	left = tuning.waits
	_said = false
	_over(bet, true)
	# He was still at it.
	run.story.talk.leave_off(KitTalk.BET)
	_say(DONE)
	was_done.emit(bet)


## He may bet nothing any more, in the middle of one: stories were turned off in the
## pause. It is as if he hadn't.
func _take_back() -> void:
	if state == State.WAITS:
		return
	var kind: KitBet = bet
	if state == State.ON:
		times -= 1
	bet = null
	state = State.WAITS
	_next = tuning.again_after
	came_to_nothing.emit(kind)


func _time_is_up() -> void:
	var kind: KitBet = bet
	bet = null
	state = State.WAITS
	_next = tuning.again_after
	if kind.id == ELITE and not last.has(ELITE):
		times -= 1
		came_to_nothing.emit(kind)
		return
	stones += 1
	_over(kind, false)
	run.sounds.tell(&"pot_stone")
	_say(NOT)
	if tuning.talks_at.has(pot()) and KitTalk.has_fresh(POT):
		_say(POT)
	ran_out.emit(kind)


## The stones in the pot, this run's too where nothing is kept.
func pot() -> int:
	return Meta.state().pot_stones + (0 if _keeps() else stones)


## How far he is heard.
func reach() -> float:
	return tuning.reach + tuning.reach_each * mini(pot(), tuning.stones_most)


func _shout() -> void:
	bet = null
	run.story.talk.shout(SHOUT)
	state = State.WAITS
	_next = tuning.again_after
	var at: Vector3 = run.taln().global_position
	var far: float = reach()
	var swarm: SwarmServer = run.swarm()
	swarm.set_striker(0)
	var hits: int = swarm.blast(at, far, tuning.hurts, Damage.Type.KINETIC, tuning.push, tuning.lift, far)
	swarm.stagger_in_radius(at, far, tuning.stagger)
	for kit in run.owned_kits():
		kit.cooldowns.clear()
	run.taln().leap_left = 0.0
	run.taln().under_left = 0.0
	run.fx.ring(at, far, KitLook.PALETTE.color(&"honor"), 0.7)
	run.fx.ring(at, far * 0.66, KitLook.PALETTE.color(&"honor"), 0.55)
	run.fx.ring(at, far * 0.33, KitLook.PALETTE.color(&"honor"), 0.4)
	for i in DUST:
		var way: float = i * TAU / DUST
		run.fx.puff(at + Vector3(cos(way), 0.05, sin(way)) * far * (0.4 if i % 2 == 0 else 0.75), 7, KitLook.PALETTE.color(&"bone"), 7.0, 0.24, 0.6)
	run.sounds.tell(&"bellow")
	run.shake(tuning.shake)
	bellowed.emit(at, far, hits)


# --- what is said, and what is kept ----------------------------------------------

func _keeps() -> bool:
	return not run.story.is_trying


func _over(kind: KitBet, did_it: bool) -> void:
	_next_many[kind.id] = many_after(kind, many, did_it)
	if _keeps():
		Meta.state().end_bet(kind.id, did_it, _next_many[kind.id])


## A piece whose numbers are true just now.
func _say(pool: StringName) -> void:
	var talk: KitTalk = run.story.talk
	if bet:
		var had: float = best.get(bet.id, 0.0)
		var just: float = last.get(bet.id, 0.0)
		talk.fills = {"n": KitText.in_words(many), "best": KitText.in_words(roundi(had)), "last": KitText.in_words(roundi(just)), "hits": KitText.in_words(roundi(just))}
	talk.fills["pot"] = KitText.in_words(pot())
	var pieces: Array = KitTalkText.pieces(pool)
	var index: int = KitTalk.pick(pool, func(i: int) -> bool:
		var words: String = " ".join((pieces[i] as Array).map(func(line: Array) -> String: return line[1]))
		return (not words.contains("{best}") or _is_short(best)) and (not words.contains("{last}") or _is_short(last)) \
				and (not words.contains("{pot}") or pot() > 1) and (not words.contains("{hits}") or (bet and bet.id in STRIKES)))
	if index >= 0:
		talk.moment(pool, 0.0, index)


## He has done some of it, and not enough.
func _is_short(of: Dictionary[StringName, float]) -> bool:
	var had: int = roundi(of.get(bet.id, 0.0)) if bet else 0
	return had > many if bet and bet.less else had > 0 and had < many
