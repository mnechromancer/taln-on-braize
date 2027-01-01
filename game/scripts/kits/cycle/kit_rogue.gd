class_name KitRogue
extends RefCounted
## The Desolation run (P2-178, spec v2.89): the five Desolations as a run that is another
## one each time. He begins with one kit of three and one thing it does. Where he goes next
## he picks himself, each place with something that makes it harder there and what he gets
## for it. Afterwards he picks one of three things, a few times. It is over once too few of
## his people are left, and whoever is through all five can go a level up.
##
## Only the rules: what happens when, and what he is offered. What he is in is
## KitCycle.State, whose run is played by KitCycle; its screens are KitCycleScreens'. What
## he gets is a node of a kit's tree (KitTree), or NEW for the kit itself, as "kit.node",
## and it has nothing to do with what he has bought in the campaign.

const NEW := &"new"
## What makes a place harder, and what he gets for it (KitText.TWISTS).
const USUAL := &"usual"
const MANY := &"many"
const STONE := &"stone"
const EARLY := &"early"
const FUSED := &"fused"
const TOUGH := &"tough"
const TWISTS: Array[StringName] = [MANY, STONE, EARLY, FUSED, TOUGH]
const BEFORE_IT: Array[StringName] = [STONE, TOUGH]
## What a pick can be, for how often each comes.
const ABILITY := &"ability"
const STEP := &"step"
const WAY := &"way"
const SMALL := &"small"
const BIG := &"big"
const KIT := &"kit"
const PAIR := &"pair"

## Checks and older suites play the five as they were before.
static var on: bool = KitCycle.TUNING.rogue


static func _tuning() -> KitCycleTuning:
	return KitCycle.TUNING


static func _dice(of: KitCycle.State, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d.%d.%d" % [what, of.dice, of.at, of.gains.size()] + (".%d" % of.rolled if what == "gets" and of.rolled > 0 else ""))
	return rng


static func _some(from: Array[StringName], many: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var left: Array[StringName] = from.duplicate()
	var out: Array[StringName] = []
	while out.size() < many and not left.is_empty():
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out


# --- the beginning ------------------------------------------------------------------

static func begin(of: KitCycle.State, level: int = 0) -> void:
	of.rogue = true
	of.level = level
	of.part = KitCycle.Part.KIT
	of.days = 0
	of.others = _tuning().run_others
	var kept: StringName = Meta.state().cycle_keeps
	if kept != &"":
		of.lessons[kept] = 1


## The kits he can begin with.
static func first_kits(of: KitCycle.State) -> Array[StringName]:
	return _some(KitCycle.KITS, _tuning().run_kits, _dice(of, "kits"))


static func take_first(of: KitCycle.State, kit: StringName) -> void:
	_add_kit(of, kit)
	of.hand = kit
	gets(of, _tuning().run_gets_first, KitCycle.Part.NEXT)
	KitCycle.keep(of)


## A kit comes with the first thing it does beside its left button.
static func _add_kit(of: KitCycle.State, kit: StringName) -> void:
	of.kits.append(kit)
	of.gains.append(KitTree.key(kit, KitTree.ROWS[kit][0][0]))


static func rank(kit: StringName, node: StringName, of: KitCycle.State) -> int:
	return of.gains.count(KitTree.key(kit, node))


# --- one of three -------------------------------------------------------------------

## He picks so many times now, and then it goes on with that. rare: the first of them is
## something that doesn't come often.
static func gets(of: KitCycle.State, many: int, then: KitCycle.Part, rare: bool = false) -> void:
	of.owed = many
	of.then = then
	of.rare = rare
	_offer(of)


static func _offer(of: KitCycle.State) -> void:
	of.gets = offers(of, of.rare) if of.owed > 0 else ([] as Array[StringName])
	if of.gets.is_empty():
		of.owed = 0
	of.part = of.then if of.owed == 0 else KitCycle.Part.GETS
	if of.part == KitCycle.Part.NEXT:
		of.next = places(of)


static func take(of: KitCycle.State, what: StringName) -> void:
	var kit: StringName = StringName(String(what).get_slice(".", 0))
	if String(what).get_slice(".", 1) == String(NEW):
		_add_kit(of, kit)
	else:
		of.gains.append(what)
	of.owed -= 1
	of.rare = false
	_offer(of)
	KitCycle.keep(of)


## Three others, none of those he has just seen, as often as he has that left (P2-181).
static func can_see_others(of: KitCycle.State) -> bool:
	return of.others > 0 and _could(of).size() >= of.gets.size() * 2


static func see_others(of: KitCycle.State) -> void:
	if not can_see_others(of):
		return
	of.others -= 1
	of.rolled += 1
	of.gets = offers(of, of.rare, of.gets)
	KitCycle.keep(of)


## What kind of a thing that is.
static func kind_of(id: StringName) -> StringName:
	var kit: StringName = StringName(String(id).get_slice(".", 0))
	var node: StringName = StringName(String(id).get_slice(".", 1))
	if kit == KitPair.PAIR:
		return PAIR
	if node == NEW:
		return KIT
	if node == KitTree.HARDER:
		return STEP
	if KitTree.MORE.has(node):
		return SMALL
	if (KitKnack.BIG[kit] as Array).has(node):
		return BIG
	return WAY if KitKnack.kit_of(node) != &"" else ABILITY


static func is_rare(id: StringName) -> bool:
	return kind_of(id) in [BIG, WAY, KIT, PAIR]


## Everything that could come now.
static func _could(of: KitCycle.State) -> Array[StringName]:
	var out: Array[StringName] = []
	for kit in KitCycle.KITS:
		if not of.kits.has(kit):
			if of.kits.size() < _tuning().run_kits_most:
				out.append(KitTree.key(kit, NEW))
			continue
		var has: int = of.gains.filter(func(id: StringName) -> bool: return String(id).begins_with(String(kit) + ".")).size()
		var all: Array = (KitTree.ROWS[kit] as Array).reduce(func(sum: Array, row: Array) -> Array: return sum + row, [])
		for node: StringName in all:
			if (KitKnack.BIG[kit] as Array).has(node) and has < _tuning().run_big_from:
				continue
			if rank(kit, node, of) < KitTree.most(node) and not of.ways.has(node) and KitTree.has_need(kit, node, rank.bind(of)):
				out.append(KitTree.key(kit, node))
	out.append_array(KitPair.for_kits(of.kits).filter(func(id: StringName) -> bool: return not of.gains.has(id)))
	return out


## Three different ones, the kinds by how often each comes, and not all for one kit if he
## has more than one.
## seen: those he didn't want.
static func offers(of: KitCycle.State, rare: bool = false, seen: Array[StringName] = []) -> Array[StringName]:
	var rng: RandomNumberGenerator = _dice(of, "gets")
	var left: Array[StringName] = _could(of).filter(func(id: StringName) -> bool: return not seen.has(id))
	if rare and left.any(is_rare):
		left = left.filter(is_rare)
	var out: Array[StringName] = []
	# Once he has two kits, what they do together is among them until he has taken one (P2-182).
	if not of.gains.any(KitPair.is_one):
		out.append_array(_some(left.filter(KitPair.is_one), 1, rng))
	# A second kit is always among them, until he has one.
	if of.kits.size() < 2 and of.at > 0:
		out.append_array(_some(left.filter(func(id: StringName) -> bool: return kind_of(id) == KIT), 1, rng))
	while out.size() < _tuning().run_offers and not left.is_empty():
		left = left.filter(func(id: StringName) -> bool: return not out.has(id) and not (kind_of(id) == KIT and out.any(func(one: StringName) -> bool: return kind_of(one) == KIT)))
		var sum: float = 0.0
		for id in left:
			sum += _weight(of, id, out)
		var dice: float = rng.randf() * sum
		for id in left:
			dice -= _weight(of, id, out)
			if dice <= 0.0:
				out.append(id)
				break
	return out


static func _weight(of: KitCycle.State, id: StringName, out: Array[StringName]) -> float:
	var kit: String = String(id).get_slice(".", 0) + "."
	var weight: float = _tuning().run_weights.get(kind_of(id), 1.0)
	# The fewer of that kit's are among the three already, and the more he has for it.
	weight *= pow(0.4, out.filter(func(one: StringName) -> bool: return String(one).begins_with(kit)).size())
	return weight * (1.0 + 0.08 * of.gains.filter(func(one: StringName) -> bool: return String(one).begins_with(kit)).size())


# --- where next ----------------------------------------------------------------------

## "place.twist" for each he can go to. Once there are fewer places left than he picks
## from, one comes twice, with something else there.
static func places(of: KitCycle.State) -> Array[StringName]:
	var rng: RandomNumberGenerator = _dice(of, "next")
	var left: Array[StringName] = _tuning().places.filter(func(id: StringName) -> bool: return not of.route.has(id))
	var order: Array[StringName] = _some(left, left.size(), rng)
	# After the last one nothing comes any more: there only what he gets before it counts.
	var twists: Array[StringName] = _some(TWISTS if of.at < KitCycle.RETURNS - 1 else BEFORE_IT, TWISTS.size(), rng)
	if of.days_there() <= 1:
		twists.erase(EARLY)
	var out: Array[StringName] = []
	for i in _tuning().run_next:
		# The first one is a place as it always is.
		out.append(StringName("%s.%s" % [order[i % order.size()], USUAL if i == 0 else twists[i - 1]]))
	return out


static func go_to(of: KitCycle.State, where: StringName) -> void:
	of.route.append(StringName(String(where).get_slice(".", 0)))
	of.twist = StringName(String(where).get_slice(".", 1))
	of.next.clear()
	if of.twist == TOUGH:
		of.people = mini(_tuning().people_most, of.people + _tuning().run_people)
	# Nobody waits for lessons once they know all of them.
	of.part = KitCycle.Part.TEACH if of.taught() < KitCycle.LESSONS.size() * KitCycle.WELL else KitCycle.Part.FIGHT
	of.days = KitCycle.days_at(of)
	KitCycle.keep(of)


static func more_days(of: KitCycle.State) -> int:
	return 1 if of.twist == STONE else -1 if of.twist == EARLY else 0


static func crowd(of: KitCycle.State) -> float:
	return (_tuning().run_many if of.twist == MANY else 1.0) * (1.0 + _tuning().run_level_crowd * of.level)


static func tougher(of: KitCycle.State) -> float:
	return (_tuning().run_tough if of.twist == TOUGH else 1.0) * (1.0 + _tuning().run_level_tougher * of.level)


## A Fortress and the Thunderclast: what there is of him so far counts too, since he has
## next to nothing at the first place.
static func stones(of: KitCycle.State) -> float:
	return (_tuning().run_stone if of.twist == STONE else 1.0) * lerpf(_tuning().run_stone_bare, 1.0, clampf(float(of.gains.size()) / _tuning().run_gains_usual, 0.0, 1.0)) * (1.0 + _tuning().run_level_stones * of.level)


# --- what comes of it -----------------------------------------------------------------

## A place is over, and he has seen who lives. Ways from the Fused first, then his picks.
static func after(of: KitCycle.State) -> void:
	of.others += _tuning().run_others_more
	of.ways_due = mini(2 if of.twist == FUSED else 1, of.downed.size() + int(of.twist == FUSED and not of.downed.is_empty()))
	_way_or_gets(of)
	KitCycle.keep(of)


static func _way_or_gets(of: KitCycle.State) -> void:
	of.offer = KitCycle.ways_for(of) if of.ways_due > 0 else ([] as Array[StringName])
	if of.offer.is_empty():
		gets(of, _tuning().run_gets + (_tuning().run_gets_more if of.twist == MANY else 1 if of.twist == EARLY else 0), KitCycle.Part.HOLD, of.twist == EARLY)
	else:
		of.part = KitCycle.Part.WAY


static func learn(of: KitCycle.State, way: StringName) -> void:
	of.ways.append(way)
	of.ways_due -= 1
	_way_or_gets(of)
	KitCycle.keep(of)


static func next_return(of: KitCycle.State) -> void:
	of.at += 1
	of.twist = USUAL
	gets(of, _tuning().run_gets_hold, KitCycle.Part.NEXT)
	KitCycle.keep(of)


static func is_over(of: KitCycle.State) -> bool:
	return of.people < _tuning().run_people_least


## The highest level he can begin at.
static func level_most() -> int:
	return mini(Meta.state().cycle_level, _tuning().run_levels)


## All of it is behind him, or too few are left. What is kept: how many live, the next
## level if he got through, and one lesson he says (keep_lesson).
static func finish(of: KitCycle.State) -> void:
	var meta: Meta = Meta.state()
	# One that ended early is none he has been through.
	if of.part == KitCycle.Part.DONE:
		meta.end_cycle(of.people, 0)
	# It stays in his file until he leaves the last screen, which asks him for a lesson.
	meta.keep_cycle(of.to_save())
	if of.part == KitCycle.Part.DONE and of.level >= meta.cycle_level:
		meta.open_level(mini(of.level + 1, _tuning().run_levels))
