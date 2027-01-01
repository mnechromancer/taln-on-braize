class_name KitNoticed
extends RefCounted
## What stood out in a run (P2-118, spec v2.32): who threw him down, a landing with
## thirty under it, the Well with hardly any light left, a run twice as long as his
## others. It counts while the run goes on. Once it is over they talk about whatever
## stood out farthest (KitTalk.last_words), and a best of his that he has beaten gets a
## line on the end screen. KitRun makes it and ticks it.
##
## What is unusual is measured against numbers (kit_noticed_tuning.tres) or against his
## other runs (MetaState.usual, most_ever, broken_ever). Only at his stations, on
## Braize; not where nobody counts, and not on the whole way, which has words of its own.

## What they can talk about. A kit's own is its id.
const DOWN := &"down"
const DUELIST := &"duelist"
const BRUTE := &"brute"
const SLINGER := &"slinger"
const THEY := &"they"
const FORT := &"fort"
const CLEAN := &"clean"
const CLOSE := &"close"
const WHOLE := &"whole"
const ONE_SIDE := &"one_side"
const CROWD := &"crowd"
const NEAR := &"near"
const RAMS := &"stones"
const UNDER := &"under"
const LONG := &"long"
const QUICK := &"quick"
const TOTAL := &"total"
const AGAIN := &"again"
const ELITES := &"elites"
const BOTH := &"both"
## Up on a Thunderclast, again and again (KitRide).
const ON_IT := &"on_it"
const ALL: Array[StringName] = [DOWN, DUELIST, BRUTE, SLINGER, THEY, FORT, CLEAN, CLOSE, WHOLE, ONE_SIDE, CROWD, NEAR, RAMS, UNDER, LONG, QUICK, TOTAL, AGAIN, ELITES, BOTH, ON_IT]
## Who struck him, by the picture that goes with the blow (KitTaln.struck_by).
const WHO: Dictionary[StringName, StringName] = {
	&"kit_duelist": DUELIST, &"kit_brute": BRUTE, &"kit_slinger": SLINGER, &"they": THEY, &"fortress": FORT,
}
## His best: so many under one landing, one wall, and of the sick in one go.
const CRUSH := &"crush"
const SICK := &"sick"
## Of what a run is usually like: how long it is, and how much he takes.
const SECONDS := &"seconds"
const TOOK := &"took"

static var tuning: KitNoticedTuning = preload("res://data/tuning/kits/kit_noticed_tuning.tres")

var run: KitRun
## How far each thing stood out, 1 where it begins to. Empty until the run is over.
var stands_out: Dictionary[StringName, float] = {}
## The most he ever had of something, had in this run, and how many that was.
var beaten: Dictionary[StringName, int] = {}
## He Held this station for the first time.
var is_first: bool = false
## This run's: how much he took and how often he went down, by whom.
var took: Dictionary[StringName, float] = {}
var downs_by: Dictionary[StringName, int] = {}
var unders: int = 0
var rams: int = 0
var elites: int = 0
## How often he got up on a Thunderclast.
var rides: int = 0
## A Duelist and a Porter at once.
var both: bool = false
## The most in one go.
var most: Dictionary[StringName, int] = {}
## Metres the Thunderclast had left at its nearest.
var near: float = INF
## Seconds with each kit in his hand.
var in_hand: Dictionary[StringName, float] = {}

var _number: int = 0
var _dice := RandomNumberGenerator.new()


func _init(of: KitRun) -> void:
	run = of
	var him: KitTaln = run.taln()
	him.struck.connect(func(amount: float, _from: Vector3) -> void: took[him.struck_by] = took.get(him.struck_by, 0.0) + amount)
	him.went_down.connect(func() -> void: downs_by[him.struck_by] = downs_by.get(him.struck_by, 0) + 1)
	him.went_under.connect(func() -> void: unders += 1)
	# Not the edge of the map, and not one he threw himself off.
	him.met_stone.connect(func(speed: float, _normal: Vector3, stone: Object, bounced: bool) -> void: rams += int(speed >= tuning.ram_speed and stone != null and not bounced))
	run.ride.got_on.connect(func() -> void: rides += 1)
	run.landed_hard.connect(func(_at: Vector3, _speed: float, hits: int) -> void: _count(CROWD, hits))
	run.wall_crushed.connect(func(hits: int) -> void: _count(CRUSH, hits))
	run.plague().went_off.connect(func(chain: int) -> void: _count(SICK, chain))
	run.foes.met.connect(func(kind: StringName) -> void:
		elites += int(KitFoes.ELITES.has(kind))
		var there: Array = run.foes.elites().map(func(foe: KitFoes.Foe) -> StringName: return foe.type.id)
		both = both or (there.has(KitFoes.DUELIST.id) and there.has(KitFoes.PORTER.id)))
	run.began.connect(func(_first: StringName, _everything: bool) -> void: begin())


func begin() -> void:
	stands_out.clear()
	beaten.clear()
	took.clear()
	downs_by.clear()
	most.clear()
	in_hand.clear()
	is_first = false
	unders = 0
	rams = 0
	elites = 0
	rides = 0
	both = false
	near = INF
	_dice.seed = Cycle.director().seed_for("noticed")


func tick(delta: float) -> void:
	near = minf(near, run.watch.stone_left)
	if run.hand:
		in_hand[run.hand.id] = in_hand.get(run.hand.id, 0.0) + delta


func _count(what: StringName, many: int) -> void:
	most[what] = maxi(most.get(what, 0), many)


## Whether they talk about any of it.
func is_on() -> bool:
	var story: KitStory = run.story
	return tuning.on and story.is_on() and not story.is_past() and story.march == null and story.final == null and not story.has_rule(KitStation.Rule.COUNT)


## The run is over, and nothing of it is written down yet (KitRun._end).
func finish(held: bool) -> void:
	stands_out.clear()
	beaten.clear()
	var state: Meta = Meta.state()
	for what in tuning.least:
		var had: int = state.most_ever.get(what, 0)
		var now: int = most.get(what, 0)
		if now >= tuning.least[what] and now > had:
			# Nothing to beat the first time.
			if had > 0:
				beaten[what] = now
			if not run.story.is_trying:
				state.most_ever[what] = now
	if not is_on():
		return
	is_first = held and not state.stations_held.has(run.story.station.id) and run.story.also == null
	_him()
	_them(held)
	_other_runs(held, state)


func _him() -> void:
	var him: KitTaln = run.taln()
	var all: float = _took()
	_stands(DOWN, float(him.downs) / tuning.downs if run.got_in > 0 else 0.0)
	for who: StringName in WHO:
		var share: float = took.get(who, 0.0) / maxf(all, 1.0) / tuning.share_by if all >= him.tuning.max_health and who != THEY else 0.0
		_stands(WHO[who], maxf(float(downs_by.get(who, 0)) / tuning.downs_by, share))
	var few: float = _usual(TOOK) * tuning.unhurt_share if _knows_usual() else tuning.unhurt
	if him.downs == 0 and all <= few:
		_stands(CLEAN, 2.0 - all / maxf(few, 1.0))
	if run.owned_kits().size() > 1 and not run.story.has_rule(KitStation.Rule.NAMES):
		var seconds: float = 0.0
		for id in in_hand:
			seconds += in_hand[id]
		for id in in_hand:
			_stands(id, in_hand[id] / maxf(seconds, 1.0) / tuning.one_kit)


func _them(held: bool) -> void:
	var left: float = run.well_health / run.tuning.well_health
	if held:
		_stands(CLOSE, 2.0 - left / tuning.close)
		if left >= tuning.whole:
			_stands(WHOLE, 1.0)
			_stands(ONE_SIDE, 1.0 if run.layout.roads.size() == 1 else 0.0)
		_stands(NEAR, 2.0 - near / tuning.near)
	_stands(BOTH, 1.2 if both else 0.0)


func _other_runs(held: bool, state: Meta) -> void:
	var seconds: float = Cycle.director().play_time
	var this: Dictionary[StringName, float] = {SECONDS: seconds, TOOK: _took(), RAMS: float(rams), UNDER: float(unders), CROWD: float(most.get(CROWD, 0)), ELITES: float(elites), ON_IT: float(rides)}
	if _knows_usual():
		for what in tuning.more:
			if this[what] >= tuning.more[what]:
				_stands(what, this[what] / maxf(_usual(what), 1.0) / tuning.unusual)
		_stands(LONG, seconds / _usual(SECONDS) / tuning.longer)
		_stands(QUICK, _usual(SECONDS) * tuning.shorter / maxf(seconds, 1.0) if held else 0.0)
	if run.story.is_trying:
		return
	if not held and run.story.open_stations().size() > 1:
		_stands(AGAIN, float(state.stations_closed.get(run.story.station.id, 0) + 1) / tuning.closed)
	var before: int = state.broken_ever
	state.broken_ever += run.kills
	for number in tuning.totals:
		if before < number and state.broken_ever >= number:
			_number = number
			_stands(TOTAL, tuning.farthest)
	state.learn_usual(this)


func _took() -> float:
	var all: float = 0.0
	for who in took:
		all += took[who]
	return all


func _knows_usual() -> bool:
	return Meta.state().usual_runs >= tuning.runs_known


func _usual(what: StringName) -> float:
	return Meta.state().usual.get(what, 0.0)


## So far, if it is far enough. Farthest first is worked out when somebody asks.
func _stands(what: StringName, far: float) -> void:
	if far >= 1.0:
		stands_out[what] = minf(far, tuning.farthest)


## The pool they talk out of now, or empty where nothing stood out: whatever they have
## something new to say about, not the same as after the run before, the farthest first.
func pool() -> StringName:
	var best: StringName = &""
	var most_of_all: float = 0.0
	for what: StringName in stands_out:
		if what == Meta.state().noticed_last or (is_first and stands_out[what] < tuning.first_time) or not KitTalk.has_fresh(pool_of(what)):
			continue
		var far: float = stands_out[what] + _dice.randf() * tuning.dice
		if far > most_of_all:
			most_of_all = far
			best = what
	if best == &"":
		return best
	if not run.story.is_trying:
		Meta.state().noticed_last = best
	run.story.talk.fills = {"n": KitText.thousands(_number) if best == TOTAL else KitText.in_words(most.get(CROWD, 0))}
	return pool_of(best)


static func pool_of(what: StringName) -> StringName:
	return StringName("was.%s" % what)
