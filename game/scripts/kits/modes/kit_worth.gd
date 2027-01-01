class_name KitWorth
extends RefCounted
## What each thing he put points into has done (P2-180, spec v2.91; a first version, not
## ruled): how many it brought down, made ill or mended. Whoever strikes with one of them
## says so round the blow, and the swarm counts who falls to it:
##     var was: StringName = counts_as(KitKnack.STAR)
##     swarm.blast(...)
##     run.worth.doing = was
## The end screen shows the three that did most, his kits' screen what each has done so far.

const DOWN := "down"
const ILL := "ill"
const MENDED := "mended"
const MOTES := "motes"
## What is counted of it, where that isn't how many fell to it.
const COUNTS: Dictionary[StringName, String] = {&"plague.spores": ILL, &"plague.clouds": ILL, &"plague.gaze": ILL, &"summon.sick": ILL, &"summon.lantern": MENDED,
	KitPair.SOWN: ILL, KitPair.MOSS: ILL, KitPair.GLEAN: MOTES}
## The swarm's numbers from here on are these things', those before it the four strikers'
## (Kit.STRIKERS): who would have stood if that kit hit no harder than it did at first.
const FIRST := 8
const SHOWN := 3

static var _numbers: Dictionary[StringName, int] = {}

## What strikes just now, "kit.node", or nothing he was given.
var doing: StringName = &"":
	set(id):
		if id != doing or _past > 0.0:
			doing = id
			_past = 0.0
			_run.swarm().set_worth(_numbers.get(id, 0))
var many: Dictionary[StringName, int]:
	get:
		_read()
		return _many
var _many: Dictionary[StringName, int] = {}
var _past: float = 0.0
var _run: KitRun


func _init(run: KitRun) -> void:
	_run = run
	if _numbers.is_empty():
		for kit: StringName in KitTree.ROWS:
			for row: Array in KitTree.ROWS[kit]:
				for node: StringName in row:
					if node != KitTree.HARDER:
						_numbers[KitTree.key(kit, node)] = FIRST + _numbers.size()
		for id in KitPair.OF:
			_numbers[id] = FIRST + _numbers.size()
	run.summon().ranks.mended.connect(func(_unit: KitUnit) -> void: add(&"summon.lantern"))


static func is_known(id: StringName) -> bool:
	return KitTree.is_node(id) or KitPair.is_one(id)


static func counts(id: StringName) -> String:
	return COUNTS.get(id, DOWN)


## Says what strikes from here on, and gives back what did before.
func now(id: StringName) -> StringName:
	var was: StringName = doing
	doing = id
	return was


## The same, for one that only strikes farther than he could without it.
func only_past(id: StringName, from: Vector3, past: float) -> void:
	doing = id
	_past = past
	_run.swarm().set_worth(_numbers.get(id, 0), from, past)


## A kit that hits harder by so many steps of its tree: who falls only for that.
func harder(kit: Kit, by: int) -> void:
	var with: float = kit.power()
	_run.swarm().set_worth_without(Kit.STRIKERS[kit.id], (with - _run.tuning.step_power * by) / with)


func add(id: StringName, more: int = 1) -> void:
	if more > 0 and is_known(id):
		_many[id] = _many.get(id, 0) + more


func _read() -> void:
	var all: PackedInt32Array = _run.swarm().take_worths()
	for id in _numbers:
		if all[_numbers[id]] > 0 and counts(id) == DOWN:
			_many[id] = _many.get(id, 0) + all[_numbers[id]]
	for kit in Kit.STRIKERS:
		if all[Kit.STRIKERS[kit]] > 0:
			var id: StringName = KitTree.key(kit, KitTree.HARDER)
			_many[id] = _many.get(id, 0) + all[Kit.STRIKERS[kit]]


func reset() -> void:
	_run.swarm().take_worths()
	_many.clear()
	doing = &""


## The run is over: it goes to what each has done before, where he put points in or picked them.
func keep() -> void:
	var story: KitStory = _run.story
	if _run.cycle:
		_put(_run.cycle.state.worth)
	elif story.final:
		_put(story.final.state.worth)
		if not story.final.state.only_try:
			Meta.state().add_worth(many)
	elif story.chapter and not story.is_trying:
		Meta.state().add_worth(many)


func _put(into: Dictionary[StringName, int]) -> void:
	var of: Dictionary[StringName, int] = many
	for id in of:
		into[id] = into.get(id, 0) + of[id]


## The ones that did most, the first one first.
static func most(of: Dictionary[StringName, int], shown: int = SHOWN) -> Array[StringName]:
	var all: Array[StringName] = of.keys()
	all.sort_custom(func(a: StringName, b: StringName) -> bool: return of[a] > of[b] if of[a] != of[b] else String(a) < String(b))
	return all.slice(0, shown)


## "Falling stars: 41 down", each with its picture and its kit's color, for a screen.
static func facts(of: Dictionary[StringName, int], run: KitRun, shown: int = SHOWN) -> Array[Array]:
	var out: Array[Array] = []
	for id in most(of, shown):
		var parts: PackedStringArray = String(id).split(".")
		var kit := StringName(parts[0])
		out.append([KitTree.icon(kit, StringName(parts[1])), "%s: %s" % [KitTree.words(kit, StringName(parts[1]))[0], said(id, of[id])], KitPair.color_of(id, run)])
	return out


static func said(id: StringName, how_many: int) -> String:
	return KitText.WORTH[counts(id)] % KitText.grouped(how_many)


static func to_save(of: Dictionary[StringName, int]) -> Dictionary:
	var out: Dictionary = {}
	for id in of:
		out[String(id)] = of[id]
	return out


## Without what isn't there any more.
static func from_save(from: Dictionary) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for id: String in from:
		if is_known(StringName(id)) and int(from[id]) > 0:
			out[StringName(id)] = int(from[id])
	return out
