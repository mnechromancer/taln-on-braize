class_name KitTalk
extends RefCounted
## Who says what on a station of Taln's story, and when (P2-54, spec v1.69).
## Taln and Toa'uma tell long things in pieces, when it is quiet round him. They
## stop as soon as it isn't and go on later, in the next run if they have to.
## What happens in the run cuts in: a call, or what they say about the place.
## KitStory makes one and ticks it at a station only, so free play is silent.
##
## The words are KitTalkText's, the times KitTalkTuning's, and what has been
## said is kept in MetaState.

## How much they talk (MetaState.talk_much).
enum Much { ALL, CALLS, NOTHING }

## A line of his story's: what, and which piece of it.
signal began(name: StringName, index: int)
signal stopped(name: StringName, index: int, line: int)
## All of a piece at once, on a screen between two runs.
signal shown(name: StringName, index: int)

const TUNING: KitTalkTuning = preload("res://data/tuning/kits/kit_talk_tuning.tres")
## The elites' and the trades' own calls are "bark." and their id.
const DOWN := &"bark.down"
## What they say at the end when the Thunderclast got into the Well: the first
## only of one with legs.
const STONE_TROD := &"stone.trod"
const STONE_IN := &"stone.closed"
const WELL_LOW := &"bark.well_low"
const AT_WELL := &"bark.at_well"
const STONE_NEAR := &"bark.stone_near"
const HAND_NEAR := &"bark.hand_near"
## It stands at the Well and strikes it.
const STONE_THERE := &"bark.stone_there"
const SMALL := &"bark.quiet"
## Things that happen to him while he fights. They say something about one of
## them now and then, never in place of a call that he needs.
const PILLAR := &"bark.pillar"
const PERCH := &"bark.perch"
const NINE := &"bark.nine"
const HURT := &"bark.hurt"
const GIANT := &"bark.giant"
const CROWD := &"bark.crowd"
const RAM_MET := &"bark.ram_met"
const HAND_MET := &"bark.hand_met"
const HAND_OPEN := &"bark.hand_open"
## The Fortress whose nine stones go round it (KitWheel).
const ROUND_MEETS := &"bark.round_meets"
const ROUND_INSIDE := &"bark.round_inside"
const ROUND_STUCK := &"bark.round_stuck"
## He is up on a Thunderclast that walks (KitRide).
const ON_IT := &"bark.up_on_it"
## More of them come than before, since the last runs went well (KitAnswer).
const GREW := &"grew"
## One of them has a plate of his (KitThief): it takes it, comes back with it, is down, or has got away.
const THIEF_TOOK := &"thief.took"
const THIEF_BACK := &"thief.back"
const THIEF_DOWN := &"thief.down"
const THIEF_AWAY := &"thief.away"
## The crowd stands round him, one of them has jumped at him, and some have left the road for him (KitMinds).
const ROUND := &"round"
const JUMPED := &"jumped"
const TURNED := &"turned"
## A shield of his stands before him, and one of his gets up again at a lantern (KitRanks).
const BEFORE_HIM := &"before_him"
const MENDED := &"mended"
const REMARKS: Array[StringName] = [PILLAR, PERCH, NINE, HURT, GIANT, CROWD, RAM_MET, HAND_MET, HAND_OPEN, ROUND_MEETS, ROUND_INSIDE, ON_IT, GREW, ROUND, JUMPED, TURNED, BEFORE_HIM, MENDED]
## These are remarks too, by how their pools begin.
const REMARK_POOLS: Array[String] = ["left", "knack", "land", "light", "roots", "wear"]
## What they say about a bet (KitBets): the screen shows it too, so a call cuts it short.
const BET := "bet"
## How he is by now: the four movements of the Narrative Bible (§2.3), by how many
## stations he has Held (KitTalkTuning.part_from). He thinks the others are coming,
## he doesn't any more, he speaks of himself as of somebody else, and last he says
## things over to nobody. Whoever knows the books knows them before he does.
const PARTS: Array[StringName] = [&"part.duty", &"part.alone", &"part.flat", &"part.over"]
## Behind every talk about before that they have begun: more pieces than one has.
const NOT_BEGUN := 1000
const LAST := 1000
## The pools of what they call while that is all they say (Much.CALLS).
const SHORT := "short."

var tuning: KitTalkTuning = TUNING
var story: KitStory
var run: KitRun

## Lines still to come of what is being said, each [who, text].
var _lines: Array = []
## What stands for {n} and the like in what they say about a bet.
var fills: Dictionary = {}
## A bet is due: no story now, the next quiet moment is for that.
var makes_room: bool = false
var _left: float = 0.0
## What is being said: its name, its piece and how many lines are out. Empty: nobody talks.
var _name: StringName = &""
var _index: int = 0
var _said: int = 0
## Lines that only lead back into a talk don't count as told.
var _lead: int = 0
## How often this piece was cut short in this run.
var _cuts: int = 0
## Whole conversations they have had in this run.
var _wholes: int = 0
## When a talk was cut short last.
var _stopped_at: float = -INF
## Remarks that are used up and would have been said in this run.
var _quiet_about: Dictionary[StringName, bool] = {}
## The line before, [who, text], while they go on with a talk after a moment's fight.
var picks_up: Array = []
## {name, left, waits} of what is to be said soon.
var _due: Array[Dictionary] = []
var _quiet: float = 0.0
var _gap: float = 0.0
var _since_call: float = INF
var _since_remark: float = INF
var _last_call: Dictionary[StringName, float] = {}
## How often in this run they said something about what only happens there.
var _said_there: Dictionary[StringName, int] = {}
var _clock: float = 0.0
var _turn: int = 0
var _well_told: bool = false
## How many pieces about how he is by now there were in this run.
var _parts: int = 0
var _place_said: bool = false
## What he has heard in this run, piece by piece, as pieces are.
var heard: Array = []


func _init(of: KitStory) -> void:
	story = of
	run = of.run
	run.breaker_opened.connect(func() -> void: call_out(about_it(&"opens")))
	run.breaker_rose.connect(func() -> void:
		# The first time a card says what it means that it gets up. One of them is enough.
		if Meta.state().kit_hints.has(&"walks"):
			call_out(about_it(&"rises"))
		else:
			hush())
	run.habit_marked.connect(func(for_him: bool) -> void:
		if for_him:
			call_out(about_it(&"runs")))
	run.habit_ended.connect(func(by: StringName) -> void:
		if by == KitHabit.NOTHING:
			call_out(about_it(&"stuck"))
		elif by in [KitGrip.BURST, KitGrip.PALM]:
			remark(HAND_OPEN, true)
		elif by != KitGrip.CAUGHT:
			remark(about_it(&"met"), by != KitCharge.LEDGE))
	for wheel in run.wheels:
		wheel.marked.connect(func(_goes_in: bool) -> void: remark(ROUND_MEETS, wheel.sees_him()))
		wheel.went.connect(func(goes_in: bool) -> void: remark(ROUND_INSIDE, not goes_in and wheel.has_him_inside()))
		wheel.got_stuck.connect(func(_by: StringName) -> void:
			if wheel.sees_him():
				call_out(ROUND_STUCK))
	run.taln().came_back.connect(call_out.bind(DOWN))
	run.watch.warned.connect(func() -> void:
		if not run.watch.stone_is_near:
			call_out(AT_WELL))
	run.watch.stone_came_near.connect(func() -> void: call_out(STONE_NEAR if _has_legs() else HAND_NEAR))
	run.ride.got_on.connect(remark.bind(ON_IT, true))
	run.breaker_there.connect(func() -> void:
		if story.tells_of_stone():
			call_out(STONE_THERE))
	# About the Student there is nothing to say before it knows what he does, and
	# then only if he can take another kit.
	run.foes.met.connect(func(kind: StringName) -> void:
		if kind != KitFoes.STUDENT.id:
			call_out(StringName("bark." + kind)))
	run.foes.shut.connect(func(kit: StringName) -> void:
		if run.hand.id == kit and not story.has_rule(KitStation.Rule.NAMES):
			call_out(StringName("bark." + KitFoes.STUDENT.id)))
	for kit in run.kits:
		kit.did.connect(func(knack: StringName) -> void: remark(StringName("knack." + knack), true))
	run.pillars.settled.connect(func(hits: int) -> void: remark(PILLAR, hits >= tuning.pillar_least))
	run.crushed.connect(func(hits: int) -> void: remark(NINE, hits >= tuning.nine_least))
	run.landed_hard.connect(func(_at: Vector3, _speed: float, hits: int) -> void: remark(CROWD, hits >= tuning.crowd_least))
	run.taln().rose.connect(func(_hits: int) -> void: remark(PERCH, run.taln().global_position.y > KitRun.HIGH and _near() >= tuning.perch_least))
	run.taln().health.damaged.connect(func(_amount: float, _type: Damage.Type) -> void:
		remark(HURT, run.taln().is_up() and run.taln().health.current < run.taln().health.tuning.max_health * tuning.hurt_low))
	run.summon().bound.connect(remark.bind(GIANT, true))


## Whether this run's Thunderclast walks to the Well or goes there underground.
func _has_legs() -> bool:
	return run.clast_kind() != &"hand"


## The pool about this run's Thunderclast: when it can be hurt (&"opens"), goes for
## the Well (&"rises"), and, for one that doesn't throw (KitHabit), goes for him
## (&"runs"), is stuck (&"stuck") or has met something (&"met").
func about_it(what: StringName) -> StringName:
	return StringName("bark.%s_%s" % [run.habit.talks_as(), what]) if run.habit else StringName("bark.%s" % what)


func reset() -> void:
	_lines.clear()
	_due.clear()
	_name = &""
	_quiet = 0.0
	_cuts = 0
	_wholes = 0
	makes_room = false
	_gap = tuning.gap
	_since_call = INF
	_since_remark = INF
	_last_call.clear()
	_said_there.clear()
	_quiet_about.clear()
	_clock = 0.0
	_well_told = false
	_place_said = false
	_parts = 0
	heard.clear()


func is_talking() -> bool:
	return _name != &""


## Whether somebody talks or is about to.
func is_busy() -> bool:
	return is_talking() or not _due.is_empty()


## Said at this moment of the run, this much later.
func moment(name: StringName, after: float, index: int = -1) -> void:
	if story.is_on() and _much() == Much.ALL and not KitTalkText.pieces(name).is_empty():
		_due.append({"name": _or_more(name) if index < 0 else name, "left": after, "waits": INF, "index": index})


## Something happened, and one of them says so, unless one of them just did.
func call_out(name: StringName) -> bool:
	# Back on Roshar there is no Well to shout about.
	if story.is_past() and not KitTalkText.pieces(StringName("past." + String(name).get_slice(".", 1))).is_empty():
		name = StringName("past." + String(name).get_slice(".", 1))
	elif _much() == Much.CALLS:
		# One line each, and only what he can do something about (P2-172).
		name = StringName(SHORT + String(name).trim_prefix("bark."))
	if not story.is_on() or run.over or _much() == Much.NOTHING or KitTalkText.pieces(name).is_empty():
		return false
	# What to do about one of them he is told so many ways, each once. Then he knows.
	if String(name).trim_prefix("bark.").trim_prefix(SHORT).begins_with("kit_") and not has_fresh(name):
		return false
	if _since_call < tuning.call_gap or _clock - _last_call.get(name, -INF) < tuning.call_again:
		return false
	# That it is stuck he sees and hears each time. Once a run they shout it.
	if String(name).ends_with("_stuck") and _last_call.has(name):
		return false
	_since_call = 0.0
	_last_call[name] = _clock
	_due.append({"name": name, "left": tuning.call_after, "waits": tuning.call_waits})
	return true


## Whether one of them is about to say that.
func will_say(name: StringName) -> bool:
	return _due.any(func(one: Dictionary) -> bool: return one.name == name)


## Something happened that he can do without a word about: they say so if it is
## worth it, nobody has said anything of the kind for a while, and there is
## nothing he needs to hear. In one run none of it twice, and none of it back on
## Roshar, where Toa'uma never was. Whether they do.
func remark(name: StringName, is_worth_it: bool) -> bool:
	if not is_worth_it or not story.is_on() or story.is_past() or run.over or _much() != Much.ALL:
		return false
	# Nor does it break into a story.
	if _since_remark < tuning.remark_gap or _since_call < tuning.call_gap or not _due.is_empty() or (is_talking() and _is_talk()):
		return false
	if _said_there.get(name, 0) >= mini(KitTalkText.pieces(name).size(), tuning.remarks_most):
		return false
	# Word for word again is worse than nothing, and he doesn't need this.
	if not has_fresh(name) and not _rested(name):
		return false
	_said_there[name] = _said_there.get(name, 0) + 1
	_since_remark = 0.0
	_due.append({"name": name, "left": tuning.call_after, "waits": tuning.call_waits})
	return true


## A remark that is all used up: whether it has been long enough. Each run counts once.
func _rested(name: StringName) -> bool:
	if _quiet_about.has(name):
		return false
	_quiet_about[name] = true
	var state: Meta = Meta.state()
	state.talk_rests[name] = state.talk_rests.get(name, 0) + 1
	if state.talk_rests[name] > tuning.remarks_rest:
		state.talk_rests.erase(name)
		return true
	state.keep_talk()
	return false


## Something that happens over and over on one of the Roshar runs: they have so
## many things to say about it, and in one run they say none of them twice.
func there(name: StringName) -> void:
	if _said_there.get(name, 0) < KitTalkText.pieces(name).size() and call_out(name):
		_said_there[name] = _said_there.get(name, 0) + 1


func tick(delta: float) -> void:
	_clock += delta
	_since_call += delta
	_since_remark += delta
	_gap -= delta
	_quiet = _quiet + delta if is_quiet() else 0.0
	if not _well_told and story.tells_of_well() and run.well_health < run.tuning.well_health * tuning.well_low:
		_well_told = true
		call_out(WELL_LOW)
	_see_the_place()
	_tick_due(delta)
	if is_talking():
		_left -= delta
		if _is_talk() and (is_urgent() or _cuts < (tuning.runs_cuts if runs_on(_name) else tuning.cuts_most) and _near() >= tuning.stops_at):
			stop()
		elif _left <= 0.0:
			_next_line()
	elif not is_urgent() and _due.is_empty() and _gap <= 0.0 and _quiet >= tuning.quiet_for and _much() == Much.ALL and not story.is_quiet() and not makes_room:
		_say_next()


## Once a run, when it is quiet and he is looking that way: a light behind the map
## that went out or came back since he was last here, or else what stands there.
## Every piece only once.
func _see_the_place() -> void:
	if _place_said or _clock < tuning.place_after or not is_quiet():
		return
	var land: KitLandmark = run.landmark()
	if land == null or not land.is_seen_by(run.camera().view_camera(), tuning.place_seen):
		return
	var state: Meta = Meta.state()
	var id: StringName = run.layout.id
	var pool := StringName("land." + id)
	var has_news: bool = state.light_news.has(id)
	if has_news:
		pool = &"light.back" if state.light_news[id] < 0 else (&"light.last" if land.out == KitLandmark.LIGHTS else &"light.out")
	if has_fresh(pool) and remark(pool, true):
		_place_said = true
		if has_news:
			state.light_said(id)
	elif has_news and not has_fresh(pool):
		state.light_said(id)


## Nobody much is near him and nobody has touched him.
func is_quiet() -> bool:
	var body: KitTaln = run.taln()
	return body.is_up() and body.since_hurt >= tuning.unhurt_for and _near() <= tuning.few


## No time for stories: the Thunderclast walks, or they are nearly in the Well.
func is_urgent() -> bool:
	return run.breaker_walks or run.watch.warns or run.watch.presses


## What they say just now is something he needs to hear.
func is_call() -> bool:
	return (String(_name).begins_with("bark.") or String(_name).begins_with(SHORT)) and _name != SMALL and not is_remark(_name)


## Something he doesn't have to hear: a call cuts it short.
static func is_remark(name: StringName) -> bool:
	return name in REMARKS or String(name).get_slice(".", 0) in REMARK_POOLS + [BET]


func _near() -> int:
	return run.swarm().query_count_in_radius(run.taln().global_position, tuning.near)


func _much() -> Much:
	return Meta.state().talk_much as Much


func _is_talk() -> bool:
	return KitTalkText.TOPICS.has(_name)


func _tick_due(delta: float) -> void:
	for one: Dictionary in _due.duplicate():
		one.left -= delta
		if one.left > 0.0:
			continue
		# A call or a moment waits for another, and a talk and a remark for both.
		if is_talking() and not _is_talk() and (not is_remark(_name) or is_remark(one.name)):
			one.waits -= delta
			if one.waits <= 0.0:
				_due.erase(one)
			continue
		stop()
		_due.erase(one)
		var index: int = one.get("index", -1)
		_say(one.name, pick(one.name) if index < 0 else index, 0)


# --- what comes next -------------------------------------------------------------

## A piece of a pool he hasn't heard yet; all heard, they begin again.
## fits: which of them he can hear now, by their place; without it all of them.
static func pick(pool: StringName, fits: Callable = Callable()) -> int:
	var state: Meta = Meta.state()
	var able: Array = range(KitTalkText.pieces(pool).size())
	if fits.is_valid():
		able = able.filter(fits)
	var used: Array = state.talk_used.get(pool, [])
	if able.all(used.has):
		# Not the last one again at once.
		var newest: Array = [used[-1]] if able.size() > 1 and used[-1] in able else []
		used = used.filter(func(i: int) -> bool: return not able.has(i)) + newest
	for i: int in able:
		if not used.has(i):
			used.append(i)
			state.talk_used[pool] = used
			state.keep_talk()
			return i
	return -1


## That pool, or the one for any station once everything in it is used (P2-80):
## he comes to some stations many times. Both used up, they begin again.
func _or_more(pool: StringName) -> StringName:
	var more := StringName("more." + String(pool).get_slice(".", 1))
	if story.is_past() or KitTalkText.pieces(more).is_empty() or has_fresh(pool):
		return pool
	if has_fresh(more):
		return more
	for one: StringName in [pool, more]:
		var used: Array = Meta.state().talk_used.get(one, [])
		Meta.state().talk_used[one] = used.slice(-1) if used.size() > 1 else []
	return pool


static func has_fresh(pool: StringName) -> bool:
	return (Meta.state().talk_used.get(pool, []) as Array).size() < KitTalkText.pieces(pool).size()


## What they talk about next. They are at a few talks at once and go from one to
## another (P2-102, spec v2.16): a piece of what he can give up, then one out of
## the others, whichever they told least of. Before any of that comes one whole
## conversation, once in a while (P2-164, spec v2.75). Cut short, they stay with that one.
## Back on Roshar only what is told there, and nowhere else.
func topic() -> StringName:
	var state: Meta = Meta.state()
	if story.is_past():
		return story.station.id if is_left(story.station.id) else &""
	if state.talk_line > 0 and is_left(state.talk_topic) and not _is_past(state.talk_topic):
		return state.talk_topic
	var open: Array[StringName] = open_talks()
	if open.is_empty():
		return &""
	# One of these before what he can give up: he hears that on the screen between two
	# runs, where there is always a piece of it while they are at a whole one.
	var owes: bool = _owes_a_whole()
	for id in open:
		if not _is_memory(id) and (owes or (_wholes > 0 and _is_new_here(id))):
			return id
	# What they were at last may be known by now: it was one to give up all the same.
	var had_first: bool = KitTalkText.TOPICS.get(state.talk_topic, {}).has("memory") if _is_memory(open[0]) else state.talk_topic == open[0]
	if open.size() == 1 or not had_first:
		return open[0]
	var next: StringName = open[1]
	for id in open.slice(2):
		if state.talk_told.get(id, 0) < state.talk_told.get(next, 0):
			next = id
	return next


## It is time for a whole conversation: there is one, they had none in this run, and
## since the last one they have told a few pieces of the others.
func _owes_a_whole() -> bool:
	if _wholes >= tuning.wholes:
		return false
	var state: Meta = Meta.state()
	var had: int = 0
	var others: int = 0
	var is_there: bool = false
	for id: StringName in KitTalkText.TOPICS:
		if runs_on(id):
			had += int(is_told(id))
			is_there = is_there or (is_left(id) and KitTalkText.TOPICS[id].from <= state.stations_held.size())
		else:
			others += state.talk_told.get(id, 0)
	return is_there and others >= had * tuning.whole_after


## The talks they are at. Of two, one is something he remembers and can give up, the
## other isn't (P2-109, spec v2.23): so there is something about right now in every
## run, and something of before. Of each kind the station's own comes first, but of
## those of before only until it is begun (P2-134, spec v2.48). Then the one of them
## that is nearest to being told far enough: he needs that to give it up. The other
## kind takes turns (P2-114, spec v2.28): so many pieces, and it is behind those
## they haven't told as many of. A whole conversation comes before all of those when
## it is time for one, and else after them (P2-164).
func open_talks() -> Array[StringName]:
	var state: Meta = Meta.state()
	var ids: Array = KitTalkText.TOPICS.keys()
	var kinds: Dictionary[bool, Array] = {true: [], false: []}
	var place: Dictionary[StringName, int] = {}
	var owes: bool = _owes_a_whole()
	for i in ids.size():
		var id: StringName = ids[i]
		var about: Dictionary = KitTalkText.TOPICS[id]
		var is_own: bool = story.is_on() and about.get("at", &"") == story.station.id
		var told: int = state.talk_told.get(id, 0)
		if not is_left(id) or _is_past(id) or not (is_own or told > 0 or about.from <= state.stations_held.size()):
			continue
		var is_memory: bool = _is_memory(id)
		var turn: int = 1 + floori(float(told) / tuning.turn)
		if is_memory:
			turn = _enough(id) - told if told > 0 else NOT_BEGUN
		if is_own and not (is_memory and told > 0):
			turn = -1
		elif runs_on(id):
			turn = -2 if owes else LAST
		place[id] = i + ids.size() * turn
		kinds[is_memory].append(id)
	for all: Array in kinds.values():
		all.sort_custom(func(a: StringName, b: StringName) -> bool: return place[a] < place[b])
	var out: Array[StringName] = []
	while out.size() < tuning.at_once and not (kinds[true].is_empty() and kinds[false].is_empty()):
		for kind: bool in [true, false]:
			if out.size() < tuning.at_once and not kinds[kind].is_empty():
				out.append(kinds[kind].pop_front())
	return out


## It belongs to this station, he can't give it up, and they haven't begun it.
func _is_new_here(id: StringName) -> bool:
	return story.is_on() and KitTalkText.TOPICS[id].get("at", &"") == story.station.id and Meta.state().talk_told.get(id, 0) == 0 and not KitTalkText.TOPICS[id].has("memory")


## He can still give it up, and hasn't told enough of it for that.
static func _is_memory(id: StringName) -> bool:
	return KitTalkText.TOPICS[id].has("memory") and not is_known(id)


## One whole conversation in one piece (P2-164, spec v2.75).
static func runs_on(id: StringName) -> bool:
	return KitTalkText.TOPICS.get(id, {}).get("runs", false)


static func _is_past(id: StringName) -> bool:
	return KitTalkText.TOPICS.get(id, {}).get("past", false)


## Whether some of a talk is still to be told. What he has given up he can't go on
## with: he does once he knows it again.
static func is_left(id: StringName) -> bool:
	return id != &"" and Meta.state().talk_told.get(id, 0) < KitTalkText.pieces(id).size() and not Meta.state().forgotten().has(id)


static func is_told(id: StringName) -> bool:
	return Meta.state().talk_told.get(id, 0) >= KitTalkText.pieces(id).size()


## Of what he can give up and they have begun, the one that needs least until he can.
func _nearest(but: StringName) -> StringName:
	var told: Dictionary = Meta.state().talk_told
	var nearest: StringName = &""
	for id: StringName in KitTalkText.TOPICS:
		if id != but and told.get(id, 0) > 0 and _is_memory(id) and is_left(id) and (nearest == &"" or _enough(id) - told[id] < _enough(nearest) - told[nearest]):
			nearest = id
	return nearest


## Told far enough that he can give it up.
static func is_known(id: StringName) -> bool:
	return Meta.state().talk_told.get(id, 0) >= _enough(id)


static func _enough(id: StringName) -> int:
	return KitTalkText.TOPICS[id].get("enough", KitTalkText.pieces(id).size())


## What is told of a talk so far, piece by piece; the last may be cut short.
static func told_of(id: StringName) -> Array:
	var state: Meta = Meta.state()
	var all: Array = KitTalkText.pieces(id)
	var told: int = mini(state.talk_told.get(id, 0), all.size())
	var out: Array = all.slice(0, told)
	if state.talk_topic == id and state.talk_line > 0 and told < all.size():
		out.append((all[told] as Array).slice(0, state.talk_line))
	return out


## The pool about how he is by now, at his stations only: on the whole way he has
## pools of his own for that. Each piece is said once, but what he says over begins
## again once he has said all of it.
func part() -> StringName:
	if not story.is_on() or story.is_past() or story.march:
		return &""
	var held: int = Meta.state().stations_held.size()
	var at: int = tuning.part_from.rfind_custom(func(from: int) -> bool: return held >= from)
	if at < 0 or not (at == PARTS.size() - 1 or has_fresh(PARTS[at])):
		return &""
	return PARTS[at]


## Every so many pieces something else than the talk they are at.
func _aside() -> StringName:
	if story.is_past():
		return &""
	var state: Meta = Meta.state()
	# What has come back to him is the first thing he talks about.
	for id in state.memories_back:
		var pool := StringName("back." + id)
		if not KitTalkText.pieces(pool).is_empty() and has_fresh(pool):
			return pool
	var given: Array[StringName] = state.forgotten()
	# So is what he has just given up: he has to miss it in the very next run.
	for i in range(given.size() - 1, -1, -1):
		var gone := StringName("after." + given[i])
		if not KitTalkText.pieces(gone).is_empty() and (state.talk_used.get(gone, []) as Array).is_empty():
			return gone
	if _turn >= tuning.part_first + _parts * tuning.part_every:
		var now: StringName = part()
		if now != &"":
			return now
	if given.size() >= tuning.far_given and _turn % tuning.far_every == 0 and has_fresh(&"after.far"):
		return &"after.far"
	if (state.stations_held.size() >= tuning.other_held or given.size() >= tuning.other_given) \
			and _turn % tuning.other_every == 0 and has_fresh(&"other"):
		return &"other"
	if not given.is_empty() and _turn % tuning.after_every == 0:
		for i in range(given.size() - 1, -1, -1):
			var pool := StringName("after." + given[i])
			if has_fresh(pool):
				return pool
	if _turn % tuning.small_every == 0:
		return SMALL
	return &""


func _say_next() -> void:
	_turn += 1
	var state: Meta = Meta.state()
	# Cut short, they go on with that first.
	var pool: StringName = _aside() if state.talk_line == 0 else &""
	if pool != &"":
		if pool in PARTS:
			_parts += 1
		_say(pool, pick(pool), 0)
		return
	var id: StringName = topic()
	if id == &"":
		_gap = tuning.gap
		_say(SMALL, pick(SMALL), 0)
		return
	if state.talk_topic != id:
		state.talk_topic = id
		state.talk_line = 0
	_say(id, state.talk_told.get(id, 0), state.talk_line)


# --- saying it -------------------------------------------------------------------

func _say(name: StringName, index: int, from: int) -> void:
	var piece: Array = _filled(KitTalkText.pieces(name)[index]) if String(name).begins_with(BET + ".") or String(name).begins_with("thief.") else KitTalkText.pieces(name)[index]
	_name = name
	_index = index
	_lead = 0
	_lines = piece.duplicate()
	picks_up = []
	if from > 0 and _clock - _stopped_at <= tuning.goes_on:
		# They know where they were. He has the line before over the next one, so
		# nobody says anything twice.
		_lines = piece.slice(from)
		picks_up = piece[from - 1]
	elif from > 0:
		# Asked once where he was, he remembers it the next time.
		var back: int = _back_to(name, piece, from)
		var lead: Array = _lead_in(KitTalkText.TOPICS[name]) if _cuts <= 1 else []
		if lead.is_empty() and back < from:
			lead = _again(piece[back][0])
		_lines = lead + piece.slice(back)
	_said = piece.size() - (_lines.size() - _lead)
	heard.append([])
	began.emit(name, index)
	_next_line()


## Where they go on: at the teller's own last line, or from the beginning. A whole
## conversation goes on a line or two before the place where it was cut.
func _back_to(name: StringName, piece: Array, from: int) -> int:
	if runs_on(name):
		var at: int = maxi(from - tuning.runs_back, 0)
		# "Two." says nothing to anybody who has fought for a minute.
		while at > 0 and (piece[at][1] as String).split(" ").size() < tuning.runs_words:
			at -= 1
		return at
	var teller: StringName = KitTalkText.TOPICS[name].get("tells", &"")
	for i in range(mini(from, piece.size() - 1), 0, -1):
		if piece[i][0] == teller:
			return i
	return 0


func _lead_in(about: Dictionary) -> Array:
	if not about.has("tells"):
		return []
	_lead = 2
	var other: StringName = KitTalkText.TOAUMA if about.tells == KitTalkText.TALN else KitTalkText.TALN
	return [[about.tells, KitTalkText.WHERE_WAS_I], [other, about.word]]


## So that nobody says the same thing twice as if it were new.
func _again(who: StringName) -> Array:
	_lead = 1
	return [[who, KitTalkText.AGAIN[who][_turn % KitTalkText.AGAIN[who].size()]]]


func _next_line() -> void:
	if _lines.is_empty():
		_finish()
		return
	var line: Array = _lines.pop_front()
	if _lead > 0:
		_lead -= 1
	else:
		_said += 1
	_left = tuning.seconds(line[1])
	heard[-1].append(line)
	story.spoke.emit(line[0], line[1])
	picks_up = []


func _finish() -> void:
	if _is_talk():
		Meta.state().tell(_name, _index + 1)
		_cuts = 0
		_wholes += int(runs_on(_name))
	# Before the first of them come there is time, and hardly any later.
	_gap = tuning.gap_after_begin if String(_name).ends_with(".begin") else tuning.gap
	_name = &""


## Nobody says anything any more of what they were about to.
func hush() -> void:
	stop()
	_due.clear()


## What they say out of these pools, and were about to say, is out of date.
func leave_off(pools: String) -> void:
	_due = _due.filter(func(one: Dictionary) -> bool: return not String(one.name).begins_with(pools + "."))
	if String(_name).begins_with(pools + "."):
		stop()


## They have looked at something and it is gone: the line on the screen is the
## last one of this pool.
func leave_it(pool: String) -> void:
	if String(_name).begins_with(pool + "."):
		_lines.clear()


## Whether they talk about this bet or are about to, or about bets at all.
func is_about(bet: StringName) -> bool:
	return [KitBets.FIRST, StringName(BET + "." + bet)].any(func(name: StringName) -> bool: return _name == name or will_say(name))


func is_or_will_be(pool: StringName) -> bool:
	return _name == pool or will_say(pool)


## This moment, over everything but a call.
func shout(pool: StringName) -> void:
	if _much() != Much.ALL or KitTalkText.pieces(pool).is_empty() or (is_talking() and is_call()):
		return
	stop()
	_say(pool, pick(pool), 0)


## The last line of a piece of that pool is out.
func is_at_the_end_of(pool: StringName) -> bool:
	return _name == pool and _lines.is_empty()


## With the numbers it is about.
func _filled(piece: Array) -> Array:
	return piece.map(func(line: Array) -> Array: return [line[0], capital((line[1] as String).format(fills))])


## A number may begin a line, or a sentence in it.
static func capital(text: String) -> String:
	var out: String = text.left(1).to_upper() + text.substr(1)
	for i in range(2, out.length()):
		if out[i - 1] == " " and out[i - 2] in [".", "?", "!"]:
			out = out.left(i) + out[i].to_upper() + out.substr(i + 1)
	return out


## Whatever is being said stops there. A talk goes on at that place another time.
func stop() -> void:
	if not is_talking():
		return
	if _is_talk():
		if _lines.is_empty():
			_finish()
			return
		Meta.state().stop_telling(_said)
		_cuts += 1
		_stopped_at = _clock
		stopped.emit(_name, _index, _said)
	_name = &""
	_lines.clear()
	_gap = tuning.gap_after_stop


# --- between runs ----------------------------------------------------------------

## The next piece of the talk they are at, whole, for a screen where he can
## take his time. Empty: nothing left. It counts as told. Was one cut short, it's a
## piece of the other: he has just heard how that one began, and they go on with it
## in the next run. What he can give up comes first here (P2-164), and of that what
## they have begun: in a run there is little time for it beside a whole conversation.
func tell_a_piece() -> Array:
	if _much() != Much.ALL:
		return []
	var id: StringName = topic()
	if id == &"":
		return []
	var state: Meta = Meta.state()
	var was_cut: bool = state.talk_line > 0 and state.talk_topic == id
	var others: Array = open_talks().filter(func(other: StringName) -> bool: return not (was_cut and other == id) and not runs_on(other))
	var nearest: StringName = _nearest(id if was_cut else &"")
	if nearest != &"":
		id = nearest
	elif not others.is_empty() and (was_cut or runs_on(id) or _is_memory(others[0])):
		id = others[0]
	# A whole conversation is too long for a screen.
	if runs_on(id):
		return []
	var index: int = state.talk_told.get(id, 0)
	if was_cut and id != state.talk_topic:
		state.tell_beside(id, index + 1)
	else:
		state.talk_topic = id
		state.tell(id, index + 1)
	shown.emit(id, index)
	return KitTalkText.pieces(id)[index]


## What they say once it is over. Whoever talks of those who got past them is
## wrong when it was the Thunderclast.
func last_words(held: bool) -> Array:
	if _much() != Much.ALL:
		return []
	var pool := StringName("%s.%s" % ["way" if story.march else String(story.station.id), "held" if held else "closed"])
	if not held and run.stone_got_in and not story.is_past():
		for of_it: StringName in [STONE_TROD, STONE_IN] if _has_legs() else [STONE_IN]:
			if has_fresh(of_it):
				return _show(of_it)
	if run.thief.got_away and run.thief.keeps() and has_fresh(THIEF_AWAY):
		fills["name"] = KitText.THIEVES[run.thief.called]
		return _show(THIEF_AWAY)
	# What this run was like, if it was like no other.
	var was: StringName = run.noticed.pool()
	if was != &"":
		return _show(was)
	if KitTalkText.pieces(pool).is_empty():
		return []
	return _show(_or_more(pool))


func _show(pool: StringName) -> Array:
	var index: int = pick(pool)
	shown.emit(pool, index)
	return _filled(KitTalkText.pieces(pool)[index]) if pool.begins_with("was.") or pool.begins_with("thief.") else KitTalkText.pieces(pool)[index]


# --- memories --------------------------------------------------------------------

## Memories he can give up now: told far enough, his name after the others.
func memories_to_give() -> Array[StringName]:
	var state: Meta = Meta.state()
	if not tuning.memories_on or state.memories_due <= 0:
		return []
	var out: Array[StringName] = KitTalkText.memories().filter(func(id: StringName) -> bool:
		return is_known(id) and not state.memories_given.has(id) and (id != &"name" or state.memories_given.size() >= tuning.name_after))
	return out.slice(0, tuning.memories_shown)


## Those that can come back to him now (P2-76): of what he has given up.
func memories_to_come_back() -> Array[StringName]:
	var state: Meta = Meta.state()
	return state.forgotten().slice(-tuning.memories_shown) if tuning.memories_on and state.memories_back_due > 0 else []


## How much harder a kit hits for what he has given up. It stays when it comes back.
static func steps_of(kit: StringName) -> int:
	return Meta.state().memories_given.filter(func(id: StringName) -> bool:
		return KitTalkText.TOPICS[id].get("kit", &"") in [kit, &"all"]).size()
