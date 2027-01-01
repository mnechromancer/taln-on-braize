class_name KitCycle
extends Node
## The cycle of Desolations (P2-173, spec v2.84): five times he is back on Roshar,
## and four times between them he is on Braize. Before they come he has a few days
## to teach people, one thing a day. How many of them live is up to how that place
## stands at the end, and the fewer there are the more they forget. On Braize he
## holds for as long as he can: that many years go by, and more of them live. What
## he has learned from the Fused he has brought down stays with him.
##
## The run makes one for each part of it (KitRun.cycle, null everywhere else) and asks
## it what is different there. The cycle itself (State) goes from scene to scene by
## `chosen` and is kept in MetaState, so he can stop between two parts. Its screens
## are KitCycleScreens'.

## Something it wants said in the middle: a Fused is on its way.
signal comes(kind: StringName)

const TUNING: KitCycleTuning = preload("res://data/tuning/kits/kit_cycle_tuning.tres")
const RETURNS := 5
const KITS: Array[StringName] = [&"meteor", &"plague", &"earth", &"summon"]
## What he can teach, in the order they stand on the screen.
const LESSONS: Array[StringName] = [&"bronze", &"drill", &"masons", &"slings", &"surgeons", &"cellars", &"signals", &"letters"]
## Known, and known well.
const WELL := 2
const KINDS_AT: Array[Array] = [[&"fused_skater"], [&"fused_diver"], [&"fused_lifter"], [&"fused_skater", &"fused_diver"], [&"fused_skater", &"fused_diver", &"fused_lifter"]]
## The two ways he can learn from each of them.
const WAYS_FROM: Dictionary[StringName, Array] = {
	&"fused_skater": [KitKnack.SLIDE, KitKnack.BURST], &"fused_diver": [KitKnack.STONE, KitKnack.DECOY], &"fused_lifter": [KitKnack.HANG, KitKnack.SWAP],
}
const WAYS_OFFERED := 3
## Those who go with him stand so far off, and look for him this often.
const BESIDE := 2.6
const FOLLOWS_EVERY := 0.25
## How far down its road a Fused comes in.
const FUSED_FROM := 46.0
const GUARD: KitUnitTuning = preload("res://data/tuning/kits/units/guard.tres")

## Which part of it is next.
enum Part {
	## He is back, and teaches.
	TEACH,
	## They are here.
	FIGHT,
	## It is over: who lives, and what they forget.
	AFTER,
	## He has brought a Fused down: a new way to do something.
	WAY,
	## Braize.
	HOLD,
	## So many years.
	YEARS,
	## All five are behind him.
	DONE,
	## In a Desolation run (KitRogue): the kit he begins with, one of three things, and
	## where he goes next.
	KIT,
	GETS,
	NEXT,
	## Too few of them are left.
	OVER,
}


class State:
	var part: Part = Part.TEACH
	## Which of the five he is at, 0 first.
	var at: int = 0
	var people: int = TUNING.people
	## Lesson to how well they know it.
	var lessons: Dictionary[StringName, int] = {}
	var days: int = 0
	var kits: Array[StringName] = []
	var ways: Array[StringName] = []
	## The kinds he brought down in the last one, and all that he ever has.
	var downed: Array[StringName] = []
	var ever: Array[StringName] = []
	## One place for each that is over: how many lived, and how long he held.
	var lived: Array[int] = []
	var years: Array[int] = []
	var held: Array[int] = []
	## How many there were before, what share of the place stood, and how many lessons
	## they still have to let go.
	var before: int = 0
	var stood: float = 1.0
	var forgets: int = 0
	## The ways he can pick from now.
	var offer: Array[StringName] = []
	var hand: StringName = &""
	var seconds: float = 0.0
	var downs: int = 0
	var kills: int = 0
	var dice: int = 0
	## Of a Desolation run alone (P2-178, KitRogue): its level, where he has been and is,
	## what is harder there, where he can go next ("place.twist"), what he has got
	## ("kit.node") and can get now, how often he still picks and what comes then.
	var rogue: bool = false
	var level: int = 0
	var route: Array[StringName] = []
	var twist: StringName = &"usual"
	var next: Array[StringName] = []
	var gains: Array[StringName] = []
	var gets: Array[StringName] = []
	var owed: int = 0
	var then: Part = Part.NEXT
	var rare: bool = false
	var ways_due: int = 0
	## How often he can still ask for three others, and how often he has.
	var others: int = 0
	var rolled: int = 0
	## What each thing he picked has done in it (KitWorth).
	var worth: Dictionary[StringName, int] = {}

	## The place he is at, or the last one he was at.
	func place() -> StringName:
		return TUNING.places[at] if not rogue else route[-1] if not route.is_empty() else &""

	## Nothing comes after this but its last screen.
	func is_finished() -> bool:
		return part in [Part.DONE, Part.OVER]

	func days_there() -> int:
		return TUNING.days[at] + int(people >= TUNING.day_more_from)

	func knows(lesson: StringName) -> int:
		return lessons.get(lesson, 0)

	func taught() -> int:
		return lessons.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0)

	func to_save() -> Dictionary:
		var texts := func(from: Array) -> Array: return from.map(func(one: StringName) -> String: return String(one))
		var known: Dictionary = {}
		for one in lessons:
			known[String(one)] = lessons[one]
		return {"part": part, "at": at, "people": people, "lessons": known, "days": days, "kits": texts.call(kits), "ways": texts.call(ways),
				"downed": texts.call(downed), "ever": texts.call(ever), "lived": lived, "years": years, "held": held, "before": before, "stood": stood,
				"forgets": forgets, "offer": texts.call(offer), "hand": String(hand), "seconds": seconds, "downs": downs, "kills": kills, "dice": dice,
				"rogue": rogue, "level": level, "route": texts.call(route), "twist": String(twist), "next": texts.call(next), "gains": texts.call(gains),
				"gets": texts.call(gets), "owed": owed, "then": then, "ways_due": ways_due, "rare": rare, "others": others, "rolled": rolled, "worth": KitWorth.to_save(worth)}

	static func from_save(from: Dictionary) -> State:
		var made := State.new()
		made.part = clampi(int(from.get("part", 0)), 0, Part.OVER) as Part
		made.at = clampi(int(from.get("at", 0)), 0, RETURNS - 1)
		made.people = maxi(1, int(from.get("people", TUNING.people)))
		var known: Dictionary = from.get("lessons", {})
		for one: Variant in known:
			if StringName(one) in LESSONS:
				made.lessons[StringName(one)] = clampi(int(known[one]), 1, WELL)
		made.days = int(from.get("days", 0))
		for one: Variant in from.get("kits", []):
			if StringName(one) in KITS:
				made.kits.append(StringName(one))
		for one: Variant in from.get("ways", []):
			if KitKnack.kit_of(StringName(one)) != &"":
				made.ways.append(StringName(one))
		for one: Variant in from.get("offer", []):
			if KitKnack.kit_of(StringName(one)) != &"":
				made.offer.append(StringName(one))
		for one: Variant in from.get("downed", []):
			made.downed.append(StringName(one))
		for one: Variant in from.get("ever", []):
			made.ever.append(StringName(one))
		for one: Variant in from.get("lived", []):
			made.lived.append(int(one))
		for one: Variant in from.get("years", []):
			made.years.append(int(one))
		for one: Variant in from.get("held", []):
			made.held.append(int(one))
		made.before = int(from.get("before", made.people))
		made.stood = float(from.get("stood", 1.0))
		made.forgets = int(from.get("forgets", 0))
		made.hand = StringName(from.get("hand", ""))
		made.seconds = float(from.get("seconds", 0.0))
		made.downs = int(from.get("downs", 0))
		made.kills = int(from.get("kills", 0))
		made.dice = int(from.get("dice", 0))
		made.rogue = bool(from.get("rogue", false))
		made.worth = KitWorth.from_save(from.get("worth", {}))
		made.level = int(from.get("level", 0))
		for one: Variant in from.get("route", []):
			if TUNING.places.has(StringName(one)):
				made.route.append(StringName(one))
		made.twist = StringName(from.get("twist", "usual"))
		for one: Variant in from.get("next", []):
			if TUNING.places.has(StringName(String(one).get_slice(".", 0))):
				made.next.append(StringName(one))
		for one: Variant in from.get("gains", []):
			if _is_known(StringName(one)):
				made.gains.append(StringName(one))
		for one: Variant in from.get("gets", []):
			if _is_known(StringName(one)):
				made.gets.append(StringName(one))
		made.owed = int(from.get("owed", 0))
		made.then = clampi(int(from.get("then", Part.NEXT)), 0, Part.OVER) as Part
		made.ways_due = int(from.get("ways_due", 0))
		made.rare = bool(from.get("rare", false))
		made.others = int(from.get("others", 0))
		made.rolled = int(from.get("rolled", 0))
		return made

	static func _is_known(id: StringName) -> bool:
		var parts: PackedStringArray = String(id).split(".")
		return KitWorth.is_known(id) or (parts.size() == 2 and parts[1] == KitRogue.NEW)


## What the next scene goes on with; its start screen takes it.
static var chosen: State

var run: KitRun
var state: State
## On Braize, between two of them; null on Roshar.
var hold: KitHold
## The days before they come, or null once they are there.
var days: KitDays
## What stands there for each lesson, or null on Braize.
var taught: KitTaught

var _due: int = 0
var _told: int = 0
## The road the next Fused comes down.
var _road: int = 0
var _clock: float = 0.0
var _with_him: Array[KitUnit] = []
var _with_left: float = 0.0
var _slings: Array[KitUnit] = []
var _slings_left: float = 0.0
var _looks_left: float = 0.0
var _walls: Array[KitWall] = []
var _walls_wait: bool = true
## The kinds he has brought down in this one.
var _downed: Array[StringName] = []


# --- the cycle, whether a run is on or not -----------------------------------------

static func fresh(dice: int = randi()) -> State:
	var made := State.new()
	made.dice = dice
	_come_back(made)
	return made


## The one he is in, or null.
static func kept() -> State:
	return null if Meta.state().cycle.is_empty() else State.from_save(Meta.state().cycle)


static func keep(of: State) -> void:
	Meta.state().keep_cycle(of.to_save())


## He is back on Roshar, and has so many days.
static func _come_back(of: State) -> void:
	of.part = Part.TEACH
	of.days = days_at(of)


static func days_at(of: State) -> int:
	return maxi(1, of.days_there() + (KitRogue.more_days(of) if of.rogue else 0))


## Whether he takes another kit before he teaches.
static func wants_kit(of: State) -> bool:
	return not of.rogue and of.part == Part.TEACH and of.kits.size() < TUNING.kits[of.at]


static func take_kit(of: State, kit: StringName) -> void:
	if not of.kits.has(kit):
		of.kits.append(kit)
	if of.hand == &"":
		of.hand = kit
	keep(of)


static func can_teach(of: State, lesson: StringName) -> bool:
	return of.days > 0 and of.knows(lesson) < WELL


static func teach(of: State, lesson: StringName) -> void:
	if not can_teach(of, lesson):
		return
	of.days -= 1
	of.lessons[lesson] = of.knows(lesson) + 1
	if of.days == 0 or of.taught() >= LESSONS.size() * WELL:
		of.part = Part.FIGHT
	keep(of)


## So many of them live, where so much of it stood at the end.
static func lives(people: int, stood: float) -> int:
	return clampi(roundi(people * lerpf(TUNING.worst, TUNING.best, clampf(stood, 0.0, 1.0))), TUNING.people_least, TUNING.people_most)


## So many lessons go, and never more than there are.
static func forgets(of: State) -> int:
	var gone: float = 1.0 - float(of.people) / maxf(of.before, 1.0)
	var spared: int = of_level(TUNING.letters, of.knows(&"letters"), 0)
	return clampi(TUNING.forget + roundi(gone * TUNING.forget_more) - spared, 0, of.taught())


static func of_level(list: Array, level: int, none: Variant) -> Variant:
	return none if level <= 0 else list[mini(level, list.size()) - 1]


## One of them is over: he goes on to who lives, and to whatever comes after that.
static func fought(of: State, stood: float, downed: Array[StringName]) -> void:
	of.before = of.people
	of.stood = stood
	of.people = lives(of.people, stood)
	of.lived.append(of.people)
	of.downed = downed
	for one in downed:
		if not of.ever.has(one):
			of.ever.append(one)
	of.part = Part.AFTER
	of.forgets = forgets(of) if of.at < RETURNS - 1 else 0
	if of.at == RETURNS - 1:
		of.part = Part.DONE
	if of.rogue and KitRogue.is_over(of):
		of.part = Part.OVER


static func let_go(of: State, lesson: StringName) -> void:
	if of.forgets <= 0 or of.knows(lesson) <= 0:
		return
	of.forgets -= 1
	of.lessons[lesson] -= 1
	if of.lessons[lesson] <= 0:
		of.lessons.erase(lesson)
	keep(of)


## On from who lives.
static func after(of: State) -> void:
	if of.rogue:
		KitRogue.after(of)
		return
	of.offer = ways_for(of)
	of.part = Part.HOLD if of.offer.is_empty() else Part.WAY
	keep(of)


## What he can learn now: one of the two each of those he brought down knew, and others for
## the kits he has. Nothing where he brought none of them down.
static func ways_for(of: State) -> Array[StringName]:
	var out: Array[StringName] = []
	if of.downed.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ways%d.%d" % [of.dice, of.at])
	var fits := func(way: StringName) -> bool: 
		var kit: StringName = KitKnack.kit_of(way)
		return kit in of.kits and not of.ways.has(way) and not of.gains.has(KitTree.key(kit, way)) and (not of.rogue or KitTree.has_need(kit, way, KitRogue.rank.bind(of)))
	var theirs: Array[StringName] = []
	for kind in of.downed:
		for way: StringName in WAYS_FROM[kind]:
			if fits.call(way) and not theirs.has(way):
				theirs.append(way)
	var others: Array[StringName] = []
	for kit in of.kits:
		for way: StringName in KitKnack.OF[kit]:
			if fits.call(way):
				others.append(way)
	_shuffle(theirs, rng)
	_shuffle(others, rng)
	for way: StringName in theirs + others:
		if out.size() < WAYS_OFFERED and (out.size() < WAYS_OFFERED - 1 or not way in theirs or others.is_empty()):
			out.append(way)
	return out


static func _shuffle(what: Array[StringName], rng: RandomNumberGenerator) -> void:
	for i in range(what.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var one: StringName = what[i]
		what[i] = what[j]
		what[j] = one


static func learn(of: State, way: StringName) -> void:
	if of.rogue:
		KitRogue.learn(of, way)
		return
	of.ways.append(way)
	of.offer.clear()
	of.part = Part.HOLD
	keep(of)


## So many years, from how long he has held.
static func years_for(at: int, seconds: float) -> int:
	return maxi(1, roundi(TUNING.years[at] * seconds / TUNING.hold_usual))


static func grown(people: int, seconds: float) -> int:
	return mini(TUNING.people_most, roundi(people * (1.0 + TUNING.grows * seconds / TUNING.hold_usual)))


## The Well went dark after so long.
static func was_held(of: State, seconds: float) -> void:
	of.held.append(roundi(seconds))
	of.years.append(years_for(of.at, seconds))
	of.before = of.people
	of.people = grown(of.people, seconds)
	of.part = Part.YEARS


static func next_return(of: State) -> void:
	if of.rogue:
		KitRogue.next_return(of)
		return
	of.at += 1
	_come_back(of)
	keep(of)


## Where the next run is.
static func map_of(of: State) -> StringName:
	return TUNING.hold_maps[of.at] if of.part == Part.HOLD else (preload("res://data/tuning/kits/kit_story_tuning.tres") as KitStoryTuning).station(of.place()).map


# --- a run of it -------------------------------------------------------------------

func _init(of: KitRun, with: State) -> void:
	name = "KitCycle"
	run = of
	state = with


func is_hold() -> bool:
	return state.part == Part.HOLD


## The kits he has here, with everything they can do and every way he has learned.
func has_kit(kit: StringName) -> bool:
	return state.kits.has(kit)


func first() -> StringName:
	return state.hand if state.kits.has(state.hand) else state.kits[0]


func give_ways() -> void:
	run.pairs.has.assign(state.gains.filter(KitPair.is_one))
	for kit in run.kits:
		if state.rogue and kit.owned:
			KitTree.give(kit, 0, KitRogue.rank.bind(state))
			for way in state.ways:
				if KitKnack.kit_of(way) == kit.id and not kit.ways.has(way):
					kit.ways.append(way)
			continue
		kit.ways.assign(state.ways.filter(func(way: StringName) -> bool: return KitKnack.kit_of(way) == kit.id))


## Once the run has begun.
func begin() -> void:
	give_ways()
	run.fused.fell.connect(_on_fused_fell)
	if not is_hold():
		taught = KitTaught.new(self)
		add_child(taught)
		taught.set_out(true)
	if state.part == Part.TEACH:
		days = KitDays.new(self)
		add_child(days)
	if is_hold():
		hold = KitHold.new(self)
		add_child(hold)
		hold.begin()


func tick(delta: float) -> void:
	_clock += delta
	if hold:
		hold.tick(delta)
		return
	_send_fused()
	_mend(delta)
	show_lessons(delta)


## Whoever stands with him or before the place, and the walls.
func show_lessons(delta: float) -> void:
	_tick_with_him(delta)
	_tick_slings(delta)
	_tick_walls()


## They have learned something: whatever there is more of now comes at once.
func lay_out() -> void:
	_with_left = 0.0
	_slings_left = 0.0
	_walls_wait = true
	taught.set_out(false)


# --- what is different ------------------------------------------------------------

func level(lesson: StringName) -> int:
	return 0 if hold or is_hold() else state.knows(lesson)


func crowd() -> float:
	return TUNING.crowds[state.at] * TUNING.place_crowds.get(state.place(), 1.0) * (KitRogue.crowd(state) if state.rogue else 1.0)


func tougher() -> float:
	return TUNING.toughers[state.at] * TUNING.place_toughers.get(state.place(), 1.0) * (KitRogue.tougher(state) if state.rogue else 1.0)


func stones() -> float:
	return TUNING.stones[state.at] * (KitRogue.stones(state) if state.rogue else 1.0)


func guards() -> float:
	return clampf(float(state.people) / TUNING.people, TUNING.guards_least, TUNING.guards_most)


## How much harder whoever fights beside him hits, and how much more each takes.
func bronze() -> float:
	return of_level(TUNING.bronze, level(&"bronze"), 1.0)


func toll() -> float:
	return of_level(TUNING.cellars, level(&"cellars"), 1.0)


func mends_him() -> float:
	return of_level(TUNING.surgeons_him, level(&"surgeons"), 1.0)


## What he should do now, or "" where it is the place's own to say.
func aim_text() -> String:
	return hold.aim_text() if hold else ""


## For the HUD, as KitPast.shown.
func shown() -> Dictionary:
	return hold.shown() if hold else {}


# --- the Fused ----------------------------------------------------------------------

func _send_fused() -> void:
	var times: PackedFloat32Array = fused_times()
	if _due >= times.size() or run.over:
		return
	var early: float = TUNING.signals_before if level(&"signals") > 0 else 0.0
	if _told <= _due and _clock >= times[_due] - early:
		_told = _due + 1
		_road = run.rng.randi() % run.layout.roads.size()
		taught.light(_road)
		comes.emit(kind_at(_due))
		run.say(KitText.FUSED_COMES % KitText.FUSED[kind_at(_due)][0] if early <= 0.0 else KitText.FUSED_SOON % [roundi(early), KitText.FUSED[kind_at(_due)][0]])
	if _clock < times[_due] or run.fused.ones.size() >= TUNING.fused_most:
		return
	var kind: StringName = kind_at(_due)
	_due += 1
	send_one(kind, TUNING.fused_tougher[state.at], _road)


## When each of them comes. In a run with more of them, two come close behind others.
func fused_times() -> PackedFloat32Array:
	var times: PackedFloat32Array = TUNING.fused_at[state.at].duplicate()
	if state.rogue and state.twist == KitRogue.FUSED:
		for i in TUNING.run_fused:
			times.append(times[i % TUNING.fused_at[state.at].size()] + TUNING.run_fused_after)
		times.sort()
	return times


func kind_at(which: int) -> StringName:
	return KINDS_AT[state.at][which % KINDS_AT[state.at].size()]


## One of them comes down a road, some way off from him.
func send_one(kind: StringName, tougher: float, road: int = run.rng.randi() % run.layout.roads.size()) -> KitFused.One:
	var lights: int = maxi(1, TUNING.fused_lights[state.at])
	var one: KitFused.One = run.fused.send(kind, _on_the_way(road), tougher, lights)
	if one == null:
		return null
	# Whoever saw it coming has thrown at it already.
	for i in mini(of_level(TUNING.signals, level(&"signals"), 0), lights - 1):
		run.fused.starts_without_one(one)
	return one


## Down that road as far as he can see who it is.
func _on_the_way(road: int) -> Vector3:
	var on_it: Variant = _along(run.layout.roads[road].points, FUSED_FROM)
	if on_it != null:
		return on_it[0]
	var well: Vector3 = run.well_at()
	var way: Vector3 = run._wave_from(road) - well
	way.y = 0.0
	return well + way.normalized() * minf(way.length(), FUSED_FROM)


func _on_fused_fell(kind: StringName, _seconds: float) -> void:
	if hold:
		hold.fused_fell()
	if not _downed.has(kind):
		_downed.append(kind)


# --- what they know -----------------------------------------------------------------

func _mend(delta: float) -> void:
	var share: float = of_level(TUNING.surgeons, level(&"surgeons"), 0.0)
	if share <= 0.0:
		return
	for unit in run.units():
		unit.mend(unit.max_hp * share * delta)


## A few with spears go where he goes. One that fell comes again after a while.
func _tick_with_him(delta: float) -> void:
	var many: int = of_level(TUNING.drill, level(&"drill"), 0)
	if many == 0:
		return
	_with_him = _who_stands(_with_him)
	var him: KitTaln = run.taln()
	_with_left -= delta
	if _with_him.size() < many and _with_left <= 0.0 and him.state == KitTaln.State.GROUND:
		# All of them at the start, one after the other later.
		_with_left = TUNING.drill_again if _clock > 4.0 else 0.0
		_with_him.append(_somebody(&"guard", GUARD, him.global_position + _place(_with_him.size())))
	_looks_left -= delta
	if _looks_left > 0.0:
		return
	_looks_left = FOLLOWS_EVERY
	for i in _with_him.size():
		var unit: KitUnit = _with_him[i]
		var to: Vector3 = him.global_position + _place(i)
		unit.post = Vector3(to.x, 0.0, to.z)
		unit.post_face = him.looks
		if him.state == KitTaln.State.GROUND and unit.global_position.distance_to(unit.post) > KitUnit.TOO_FAR:
			unit.slot_at = unit.post
			unit._come_up_beside_him()


## Those of them who haven't fallen.
func _who_stands(all: Array[KitUnit]) -> Array[KitUnit]:
	var out: Array[KitUnit] = []
	for one: Variant in all:
		if is_instance_valid(one) and (one as KitUnit).hp > 0.0:
			out.append(one)
	return out


func _place(which: int) -> Vector3:
	var angle: float = run.taln().looks + PI + (which - 2.5) * 0.6
	return Vector3(-sin(angle), 0.0, -cos(angle)) * (BESIDE + 0.7 * (which % 2))


func _somebody(sort: StringName, def: KitUnitTuning, at: Vector3) -> KitUnit:
	var unit: KitUnit = run.add_unit(sort, def, run.open_near(at))
	unit.is_free = true
	unit.road = -1
	unit.order(unit.global_position, 0.0)
	run.fx.puff(unit.global_position + Vector3.UP * 0.2, 6, KitLook.kit_color(&"summon"), 4.0)
	return unit


## With slings, round what they guard, on the side they come from.
func _tick_slings(delta: float) -> void:
	var many: int = of_level(TUNING.slings, level(&"slings"), 0)
	if many == 0:
		return
	_slings = _who_stands(_slings)
	_slings_left -= delta
	if _slings.size() < many and _slings_left <= 0.0:
		_slings_left = TUNING.drill_again if _clock > 4.0 else 0.0
		_slings.append(_somebody(&"sling", SummonKit.UNITS[&"sling"], sling_place(_slings.size(), many)))
	for i in _slings.size():
		_slings[i].post = sling_place(i, many)


func sling_place(which: int, many: int) -> Vector3:
	var well: Vector3 = run.well_at()
	var ahead: Vector3 = run._wave_from(0) - well
	ahead.y = 0.0
	var across := ahead.normalized().rotated(Vector3.UP, PI * 0.5)
	return run.within_map(well + ahead.normalized() * TUNING.slings_out + across * (which - (many - 1) * 0.5) * 3.2, 1.0)


## Walls across the roads, up again in each quiet spell.
func _tick_walls() -> void:
	var many: int = of_level(TUNING.masons, level(&"masons"), 0)
	if many == 0 or run.over:
		return
	var quiet: bool = run.wave == 0 or run.progress.in_spell()
	if quiet and _walls_wait and (_clock > 1.0 or days):
		_walls_wait = false
		_raise(many)
	elif not quiet:
		_walls_wait = true


func _raise(many: int) -> void:
	_walls = _walls.filter(func(wall: KitWall) -> bool: return run.earth().walls.has(wall))
	for place in wall_places(many):
		if _walls.any(func(wall: KitWall) -> bool: return wall.middle().distance_to(place[0]) < 5.0):
			continue
		if run.taln().global_position.distance_to(place[0]) < 4.0 or run.is_shut_at(place[0]):
			continue
		var wall: KitWall = run.earth().build(run.earth().across(place[0], place[1], TUNING.mason_blocks))
		if wall:
			_walls.append(wall)


## [middle, bearing] for each wall: on every road, the first one so far before what he
## stands before. Where people go by, beside them and never in their way.
func wall_places(many: int) -> Array[Array]:
	var out: Array[Array] = []
	var well: Vector3 = run.well_at()
	if run.story.past is KitWalk:
		for i in many:
			for side: float in [-1.0, 1.0] as Array[float]:
				out.append([run.within_map(well + Vector3(side * 9.0, 0.0, -10.0 - i * 9.0), 2.0), PI * 0.5])
		return out
	for road in run.layout.roads.size():
		var line: PackedVector2Array = run.layout.roads[road].points
		for i in many:
			var at: Variant = _along(line, TUNING.mason_from + i * TUNING.mason_apart)
			if at != null:
				out.append(at)
	return out


## So far from what he guards down that road: where, and which way it goes there. A road's
## points begin at the near end (KitRoad).
func _along(line: PackedVector2Array, far: float) -> Variant:
	var a := Vector2(run.well_at().x, run.well_at().z)
	for b in line:
		var long: float = a.distance_to(b)
		if long >= far:
			var at: Vector2 = a.lerp(b, far / long)
			return [Vector3(at.x, 0.0, at.y), KitTaln.bearing_of(Vector3(b.x - a.x, 0.0, b.y - a.y))]
		far -= long
		a = b
	return null


# --- it is over ---------------------------------------------------------------------

## How much of what he stood before is left, 0 to 1.
func stood() -> float:
	var past: KitPast = run.story.past
	return past.stood() if past else run.well_health / run.tuning.well_health


## The run is over, whichever way. What comes of it is kept at once.
func over() -> void:
	state.seconds += Cycle.director().play_time
	state.downs += run.taln().downs
	state.kills += run.kills
	state.hand = run.hand.id if run.hand else state.hand
	if hold:
		was_held(state, hold.seconds)
	else:
		fought(state, stood(), _downed)
	if state.rogue and state.part in [Part.DONE, Part.OVER]:
		KitRogue.finish(state)
	elif state.part == Part.DONE:
		Meta.state().end_cycle(state.people, state.years.reduce(func(sum: int, one: int) -> int: return sum + one, 0))
	else:
		keep(state)
