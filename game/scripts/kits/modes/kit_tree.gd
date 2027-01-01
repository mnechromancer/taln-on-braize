class_name KitTree
extends RefCounted
## What each kit can become in the campaign (P2-176, spec v2.87). Every chapter he goes
## through gives points, and he puts them into one of his kits: abilities first, then
## other ways to do something, and one big thing at the foot of each. There are never
## enough for all four, and between two chapters he can take all of it back.
##
## What he has bought is MetaState.tree, by "kit.node"; where his points come from is
## MetaState.chapters. This only says what follows from those. Numbers are in
## kit_tree_tuning.tres, words in KitText, the screen is KitTreeScreen's.

const HARDER := &"harder"
## Number nodes: what they change is in _more.
const WIDE := &"wide"
const THORNS := &"thorns"
const DEEP := &"deep"
const ROOM := &"room"
const MORE: Dictionary[StringName, StringName] = {WIDE: &"meteor", THORNS: &"plague", DEEP: &"earth", ROOM: &"summon"}
const KITS: Array[StringName] = [&"meteor", &"plague", &"earth", &"summon"]
## Row by row, from the top.
const ROWS: Dictionary[StringName, Array] = {
	&"meteor": [[&"cairn", WIDE], [HARDER, KitKnack.SLIDE], [KitKnack.HANG, KitKnack.AHEAD, KitKnack.TWICE], [KitKnack.STAR]],
	&"plague": [[&"spores", &"burst", THORNS], [HARDER, KitKnack.DECOY], [KitKnack.CLOUDS, KitKnack.GAZE], [KitKnack.OUTBREAK]],
	&"earth": [[&"push", &"walk", DEEP], [HARDER, KitKnack.BURST], [KitKnack.BACK, KitKnack.STONE, KitKnack.RUBBLE], [KitKnack.KEEP]],
	&"summon": [[&"hound", &"call", &"sling"], [HARDER, &"giant", &"bull", ROOM], [KitKnack.SWAP, &"lantern", KitKnack.SICK, KitKnack.LAST], [KitKnack.MUSTER]],
}
## What does nothing for him without another one of that kit.
const NEEDS: Dictionary[StringName, StringName] = {KitKnack.TWICE: &"cairn", KitKnack.BURST: &"push", KitKnack.BACK: &"push", KitKnack.MUSTER: &"call"}
## What a chapter has given him, one bit a point: the first quiet spell, the first Fortress,
## the Thunderclast, and once he has gone back there and done without more.
enum Point { QUIET = 1, FORTRESS = 2, HELD = 4, AGAIN = 8, TWICE = 16 }
const HELD_ALL := Point.QUIET | Point.FORTRESS | Point.HELD

## Asked for each of his soldiers at every tick (KitWorth), so each is put together once.
static var _keys: Dictionary[StringName, Dictionary] = {}
## While he tries them out (P2-180, KitPractice): what he has there. It costs nothing, needs
## no row over it, and is gone afterwards unless he keeps it.
static var on_trial: bool = false
static var trial: Dictionary[StringName, int] = {}
static var tuning: KitTreeTuning = preload("res://data/tuning/kits/kit_tree_tuning.tres")


static func key(kit: StringName, node: StringName) -> StringName:
	if not _keys.has(kit):
		_keys[kit] = {}
	if not _keys[kit].has(node):
		_keys[kit][node] = StringName("%s.%s" % [kit, node])
	return _keys[kit][node]


static func is_node(id: StringName) -> bool:
	var parts: PackedStringArray = String(id).split(".")
	return parts.size() == 2 and row_of(StringName(parts[0]), StringName(parts[1])) >= 0


static func row_of(kit: StringName, node: StringName) -> int:
	var rows: Array = ROWS.get(kit, [])
	for i in rows.size():
		if (rows[i] as Array).has(node):
			return i
	return -1


## How often he can have it.
static func most(node: StringName) -> int:
	return tuning.harder.size() if node == HARDER else 1


static func rank(kit: StringName, node: StringName) -> int:
	return (trial if on_trial else Meta.state().tree).get(key(kit, node), 0)


static func _put(kit: StringName, node: StringName, many: int) -> void:
	if not on_trial:
		Meta.state().set_node(key(kit, node), many)
	elif many > 0:
		trial[key(kit, node)] = many
	else:
		trial.erase(key(kit, node))


## What the next one costs, or this one if he says which.
static func cost(kit: StringName, node: StringName, which: int = -1) -> int:
	if node == HARDER:
		return tuning.harder[clampi(which if which >= 0 else rank(kit, node), 0, tuning.harder.size() - 1)]
	if MORE.has(node):
		return tuning.more
	if KitKnack.BIG[kit].has(node):
		return tuning.big
	return tuning.way if KitKnack.kit_of(node) != &"" else tuning.ability


## Points he has in this kit, over this row only where one is given.
static func spent(kit: StringName, over: int = 99) -> int:
	var sum: int = 0
	var rows: Array = ROWS[kit]
	for i in mini(over, rows.size()):
		for node: StringName in rows[i]:
			for which in rank(kit, node):
				sum += cost(kit, node, which)
	return sum


static func spent_all() -> int:
	return KITS.reduce(func(sum: int, kit: StringName) -> int: return sum + spent(kit), 0)


static func points_all() -> int:
	var sum: int = 0
	for id in chapters():
		sum += points_of(id)
	return sum


static func points_left() -> int:
	return points_all() - spent_all()


static func chapters() -> Array[StringName]:
	var out: Array[StringName] = []
	for one in stations().stations:
		out.append(one.id)
	out.append_array(tuning.roshar)
	return out


static func stations() -> KitStoryTuning:
	return preload("res://data/tuning/kits/kit_story_tuning.tres")


## What a chapter has given him. Whoever Held it before there was a tree has all of it.
static func bits_of(id: StringName) -> int:
	var meta: Meta = Meta.state()
	var bits: int = meta.chapters.get(id, 0)
	if meta.stations_held.has(id) or meta.past_best.has(id):
		bits |= HELD_ALL
	if not (meta.stations_again.get(id, []) as Array).is_empty():
		bits |= Point.AGAIN
	return bits


static func points_of(id: StringName) -> int:
	var bits: int = bits_of(id)
	var sum: int = 0
	while bits > 0:
		sum += bits & 1
		bits >>= 1
	return sum


## The most a chapter can give: nobody goes back to Roshar for another.
static func points_in(id: StringName) -> int:
	return bits_in(id).size()


## Each of them, in the order he is shown them.
static func bits_in(id: StringName) -> Array[int]:
	var out: Array[int] = [Point.QUIET, Point.FORTRESS, Point.HELD]
	if not tuning.roshar.has(id) and stations().again_on:
		out.append(Point.AGAIN)
	if tuning.twice > 1.0:
		out.append(Point.TWICE)
	return out


# --- buying ----------------------------------------------------------------------

## Whether he has enough in the rows over it.
static func is_open(kit: StringName, node: StringName) -> bool:
	var row: int = row_of(kit, node)
	return row >= 0 and (on_trial or spent(kit, row) >= tuning.rows[row]) and has_need(kit, node)


## has: how often he has a node, as for give.
static func has_need(kit: StringName, node: StringName, has: Callable = rank) -> bool:
	return not NEEDS.has(node) or has.call(kit, NEEDS[node]) > 0


## Whether something he has does nothing without this one.
static func is_needed(kit: StringName, node: StringName, has: Callable = rank) -> bool:
	return NEEDS.keys().any(func(one: StringName) -> bool: return NEEDS[one] == node and row_of(kit, one) >= 0 and has.call(kit, one) > 0)


static func can_buy(kit: StringName, node: StringName) -> bool:
	return is_open(kit, node) and rank(kit, node) < most(node) and (on_trial or cost(kit, node) <= points_left())


static func buy(kit: StringName, node: StringName) -> bool:
	if not can_buy(kit, node):
		return false
	_put(kit, node, rank(kit, node) + 1)
	return true


## Whether the rows under it would still be open without it.
static func can_take_back(kit: StringName, node: StringName) -> bool:
	var has: int = rank(kit, node)
	if has == 0 or is_needed(kit, node):
		return false
	if on_trial:
		return true
	var less: int = cost(kit, node, has - 1)
	var rows: Array = ROWS[kit]
	for i in range(row_of(kit, node) + 1, rows.size()):
		if (rows[i] as Array).any(func(one: StringName) -> bool: return rank(kit, one) > 0) and spent(kit, i) - less < tuning.rows[i]:
			return false
	return true


static func take_back(kit: StringName, node: StringName) -> bool:
	if not can_take_back(kit, node):
		return false
	_put(kit, node, rank(kit, node) - 1)
	return true


static func take_all_back() -> void:
	if on_trial:
		trial.clear()
	else:
		Meta.state().clear_tree()


# --- trying them out --------------------------------------------------------------

## From what he has put in so far.
static func begin_trial() -> void:
	trial = Meta.state().tree.duplicate()
	on_trial = true


static func end_trial() -> void:
	on_trial = false
	trial.clear()


## So many points more than he has.
static func trial_lacks() -> int:
	return maxi(0, spent_all() - points_all())


## Whether each thing in it could be bought, one after the other.
static func trial_fits() -> bool:
	return KITS.all(func(kit: StringName) -> bool:
		return range((ROWS[kit] as Array).size()).all(func(row: int) -> bool:
			return spent(kit, row) >= tuning.rows[row] or (ROWS[kit][row] as Array).all(func(node: StringName) -> bool: return rank(kit, node) == 0)))


## His points go in as he has it there.
static func keep_trial() -> bool:
	if not on_trial or trial_lacks() > 0 or not trial_fits():
		return false
	Meta.state().set_tree(trial)
	return true


## Anything he could buy now for one of these kits.
static func can_buy_any(kits: Array[StringName]) -> bool:
	return kits.any(func(kit: StringName) -> bool:
		return (ROWS[kit] as Array).any(func(row: Array) -> bool:
			return row.any(func(node: StringName) -> bool: return can_buy(kit, node))))


# --- what it gives him in a run ---------------------------------------------------

## has: how often he has a node, called with the kit and the node. What he has bought, or
## what another mode says.
static func abilities_of(kit: Kit, has: Callable = rank) -> Array[StringName]:
	return kit.order.filter(func(ability: StringName) -> bool: return has.call(kit.id, ability) > 0)


static func ways_of(kit: StringName, has: Callable = rank) -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Array in ROWS[kit]:
		for node: StringName in row:
			if KitKnack.kit_of(node) != &"" and has.call(kit, node) > 0:
				out.append(node)
	return out


## Everything he has bought for this kit, as it is now: as a run begins, and again when he
## buys something in the middle of it. Says which abilities are new to it.
static func give(kit: Kit, steps_before: int, has: Callable = rank) -> Array[StringName]:
	var fresh: Array[StringName] = []
	var can: Array[StringName] = abilities_of(kit, has)
	for ability in kit.order:
		if not can.has(ability):
			kit.known.erase(ability)
	for ability in can:
		if not kit.known.get(ability, false):
			kit.learn(ability)
			fresh.append(ability)
	kit.ways = ways_of(kit.id, has)
	var harder: int = has.call(kit.id, HARDER)
	kit.step = steps_before + harder
	for node in MORE:
		if MORE[node] == kit.id:
			more(kit, node, has.call(kit.id, node) > 0)
	kit.run.worth.harder(kit, harder)
	return fresh


## The small ones change a kit's own numbers, on a copy, and only for this run.
static func more(kit: Kit, node: StringName, has: bool) -> void:
	kit.plain()
	if not has:
		return
	match node:
		WIDE:
			var with: KitMeteorTuning = (kit as MeteorKit).tuning.duplicate()
			with.radius_base *= tuning.wide
			with.radius_share *= tuning.wide
			(kit as MeteorKit).tuning = with
		THORNS:
			var with: KitPlagueTuning = (kit as PlagueKit).tuning.duplicate()
			with.thorn_interval /= tuning.thorns
			with.thorn_interval_sighted /= tuning.thorns
			(kit as PlagueKit).tuning = with
		DEEP:
			var with: KitEarthTuning = (kit as EarthKit).tuning.duplicate()
			with.stone_most *= tuning.deep
			with.stone_per_second *= tuning.deep
			with.stone_per_kill *= tuning.deep
			(kit as EarthKit).tuning = with
		ROOM:
			var with: KitSummonTuning = (kit as SummonKit).tuning.duplicate()
			with.room += tuning.room
			with.motes_most *= tuning.room_motes
			(kit as SummonKit).tuning = with


## What a node is called, and what it does.
static func words(kit: StringName, node: StringName) -> Array:
	if kit == KitPair.PAIR:
		return KitText.PAIRS[key(kit, node)]
	if node == HARDER:
		return [KitText.TREE_HARDER[0], KitText.TREE_HARDER[1] % KitText.NAMES[kit]]
	if KitText.MORE.has(node):
		return KitText.MORE[node]
	if KitText.KNACKS.has(node):
		return KitText.KNACKS[node]
	return KitText.of(kit, node)


static func icon(kit: StringName, node: StringName) -> StringName:
	if kit == KitPair.PAIR:
		return key(kit, node)
	return node if node == HARDER or KitText.MORE.has(node) or KitText.KNACKS.has(node) else KitIcons.ability(kit, node)
