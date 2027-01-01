class_name KitFinal
extends Node
## The Final Desolation (P2-177, spec v2.88): Braize, and it doesn't end. He goes from one
## of his nine places to the next in no order, each with what he does without there. One
## thing has to come down at each, one Well does for all of them, and more of them come every
## time. He has the kits as he has made them in the campaign. Between two places he gets one
## of three things. When the Well goes dark the player is asked whether he breaks: with a no
## it burns again, and he goes on without one thing he had. Only a yes ends it, or a no with
## nothing left to give.
##
## KitStory makes one for a run that is part of it (story.final, null everywhere else) and
## asks it what is different. State goes from scene to scene by `chosen` and is kept in
## MetaState. Its screens are KitFinalScreens'.

## The Well is dark, and he has something to give.
signal break_due

const TUNING: KitFinalTuning = preload("res://data/tuning/kits/kit_final_tuning.tres")
## Seconds between two looks at how it stands, for whoever leaves meanwhile.
const KEEPS_EVERY := 5.0
## What he can pick between two places that is no node of a tree.
const WELL := &"well"
const COMES_BACK := &"back"


class State:
	## Places behind him.
	var legs: int = 0
	var well: float = 1.0
	## Seconds of it, which the years go by.
	var seconds: float = 0.0
	var kills: int = 0
	var downs: int = 0
	var hand: StringName = &""
	## What he has given up, in the order he did, and what he got between two places on top
	## of his trees: "kit.node", a step up as often as he took it.
	var lost: Array[StringName] = []
	var gains: Array[StringName] = []
	## What he may pick from now: "kit.node", or one of the two words above.
	var offer: Array[StringName] = []
	var dice: int = 0
	## The Well is dark, and he hasn't answered yet.
	var asked: bool = false
	## What he was asked for then: the same three if he leaves and comes back.
	var asking: Array[StringName] = []
	## What each thing he brought has done in it (KitWorth).
	var worth: Dictionary[StringName, int] = {}
	## His trees as they were when it began: points he moves later are for the campaign.
	var tree: Dictionary = Meta.state().tree.duplicate()
	## For testers: he has all four kits with everything that has a button, and it isn't kept.
	var only_try: bool = false

	func years() -> int:
		return int(seconds * TUNING.years_a_second)

	func to_save() -> Dictionary:
		var texts := func(from: Array) -> Array: return from.map(func(one: StringName) -> String: return String(one))
		return {"legs": legs, "well": well, "seconds": seconds, "kills": kills, "downs": downs, "hand": String(hand),
				"lost": texts.call(lost), "gains": texts.call(gains), "offer": texts.call(offer), "dice": dice,
				"asked": asked, "asking": texts.call(asking), "tree": tree, "worth": KitWorth.to_save(worth)}

	static func from_save(from: Dictionary) -> State:
		var made := State.new()
		made.legs = maxi(0, int(from.get("legs", 0)))
		made.well = clampf(float(from.get("well", 1.0)), 0.05, 1.0)
		made.seconds = float(from.get("seconds", 0.0))
		made.kills = int(from.get("kills", 0))
		made.downs = int(from.get("downs", 0))
		made.hand = StringName(from.get("hand", ""))
		for one: Variant in from.get("lost", []):
			if KitTree.is_node(StringName(one)):
				made.lost.append(StringName(one))
		for one: Variant in from.get("gains", []):
			if KitTree.is_node(StringName(one)):
				made.gains.append(StringName(one))
		for one: Variant in from.get("offer", []):
			if StringName(one) in [WELL, COMES_BACK] or KitTree.is_node(StringName(one)):
				made.offer.append(StringName(one))
		made.dice = int(from.get("dice", 0))
		made.asked = from.get("asked", false)
		for one: Variant in from.get("asking", []):
			if KitTree.is_node(StringName(one)):
				made.asking.append(StringName(one))
		made.worth = KitWorth.from_save(from.get("worth", {}))
		if from.has("tree"):
			made.tree.clear()
			for one: Variant in from.tree:
				if KitTree.is_node(StringName(one)):
					made.tree[StringName(one)] = int(from.tree[one])
		return made


## What the next scene goes on with; its start screen takes it.
static var chosen: State

var run: KitRun
var story: KitStory
var state: State
## Seconds before this place, and how often he has said no here.
var _before: float = 0.0
var _keeps: float = KEEPS_EVERY
var _next_fused: float = 0.0


func _init(of: KitStory, with: State) -> void:
	name = "KitFinal"
	story = of
	run = of.run
	state = with
	_before = with.seconds
	_next_fused = TUNING.fused_first


# --- it, whether a run is on or not --------------------------------------------------

static func fresh(only_try: bool = false) -> State:
	var made := State.new()
	made.dice = randi()
	made.only_try = only_try
	return made


static func kept() -> State:
	return null if Meta.state().final.is_empty() else State.from_save(Meta.state().final)


static func keep(of: State) -> void:
	if not of.only_try:
		Meta.state().keep_final(of.to_save())


## The nine in another order each time he has been to all of them, and never the same
## one twice in a row.
static func place(of: State, leg: int = -1) -> KitStation:
	if leg < 0:
		leg = of.legs
	var all: Array[KitStation] = KitTree.stations().stations
	var order: Array[int] = _order(of.dice, leg / all.size(), all.size())
	return all[order[leg % all.size()]]


static func _order(dice: int, time: int, many: int) -> Array[int]:
	var out: Array[int] = []
	out.assign(range(many))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("final%d.%d" % [dice, time])
	for i in range(many - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var one: int = out[i]
		out[i] = out[j]
		out[j] = one
	if time > 0 and _order(dice, time - 1, many)[-1] == out[0]:
		out.reverse()
	return out


## How many of a node he has here: what he bought, and what he got, without what he gave up.
static func rank(kit: StringName, node: StringName, of: State) -> int:
	var id: StringName = KitTree.key(kit, node)
	var has: int = of.tree.get(id, 0)
	if of.only_try and KitKnack.kit_of(node) == &"" and node != KitTree.HARDER and not KitTree.MORE.has(node):
		has = 1
	return maxi(0, has + of.gains.count(id) - of.lost.count(id))


## All the kits he has, as they are in the campaign.
static func kits_of(of: State, story_of: KitStory) -> Array[StringName]:
	return KitTree.KITS.duplicate() if of.only_try else story_of.kits_held()


## Everything he has now and could do without, "kit.node".
static func things(of: State, kits: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for kit in kits:
		for row: Array in KitTree.ROWS[kit]:
			for node: StringName in row:
				if rank(kit, node, of) > 0:
					out.append(KitTree.key(kit, node))
	return out


static func _dice_for(of: State, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d.%d.%d" % [what, of.dice, of.legs, of.lost.size()])
	return rng


static func _some(from: Array[StringName], many: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var left: Array[StringName] = from.duplicate()
	var out: Array[StringName] = []
	while out.size() < many and not left.is_empty():
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out


## What he can give for the Well: the biggest thing he has is always one of them. Nothing
## that something else of his needs: that one goes first.
static func asks_for(of: State, kits: Array[StringName], did: Dictionary[StringName, int] = {}) -> Array[StringName]:
	var all: Array[StringName] = things(of, kits).filter(func(id: StringName) -> bool:
		return not KitTree.is_needed(StringName(String(id).get_slice(".", 0)), StringName(String(id).get_slice(".", 1)), rank.bind(of)))
	if all.is_empty():
		return all
	var rng: RandomNumberGenerator = _dice_for(of, "no")
	var dear: Array[StringName] = all.duplicate()
	dear.sort_custom(func(a: StringName, b: StringName) -> bool: return _worth(a) > _worth(b))
	var out: Array[StringName] = [dear[0]]
	all.erase(dear[0])
	# The others are of those he has had something from, as far as they go (P2-181).
	var used: Array[StringName] = all.filter(func(id: StringName) -> bool: return did.get(id, 0) >= TUNING.asks_from)
	out.append_array(_some(used, TUNING.asks - 1, rng))
	out.append_array(_some(all.filter(func(id: StringName) -> bool: return not out.has(id)), TUNING.asks - out.size(), rng))
	return out


## What each thing has done since he came, this place counted too.
func did() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = state.worth.duplicate()
	for id: StringName in run.worth.many:
		out[id] = out.get(id, 0) + run.worth.many[id]
	return out


static func _worth(id: StringName) -> float:
	var parts: PackedStringArray = String(id).split(".")
	return KitTree.cost(StringName(parts[0]), StringName(parts[1]), 0) + float(hash(id) % 97) * 0.001


## What he can have between two places: something new for a kit, a kit that hits harder, and
## something for the Well or for what he has given up.
static func offers_for(of: State, kits: Array[StringName]) -> Array[StringName]:
	var rng: RandomNumberGenerator = _dice_for(of, "gets")
	var fresh: Array[StringName] = []
	var harder: Array[StringName] = []
	for kit in kits:
		harder.append(KitTree.key(kit, KitTree.HARDER))
		for row: Array in KitTree.ROWS[kit]:
			for node: StringName in row:
				# The big ones come in the campaign, or after a while.
				if node != KitTree.HARDER and rank(kit, node, of) == 0 and KitTree.has_need(kit, node, rank.bind(of)) and (of.legs >= 4 or not KitKnack.BIG[kit].has(node)) and not of.lost.has(KitTree.key(kit, node)):
					fresh.append(KitTree.key(kit, node))
	var out: Array[StringName] = _some(fresh, 1, rng)
	out.append_array(_some(harder, 1, rng))
	if not of.lost.is_empty() and (of.well > 0.6 or rng.randf() < 0.5):
		out.append(COMES_BACK)
	else:
		out.append(WELL)
	while out.size() < TUNING.offers:
		var more: Array[StringName] = _some(harder.filter(func(id: StringName) -> bool: return not out.has(id)), 1, rng)
		if more.is_empty():
			break
		out.append_array(more)
	return out


## He takes one of them, and goes on.
static func take(of: State, what: StringName) -> void:
	match what:
		WELL:
			of.well = minf(1.0, of.well + TUNING.well_more)
		COMES_BACK:
			of.lost.pop_back()
		_:
			of.gains.append(what)
	of.offer.clear()
	keep(of)


# --- a run of it -----------------------------------------------------------------------

func first() -> StringName:
	var kits: Array[StringName] = kits_of(state, story)
	if kits.has(state.hand):
		return state.hand
	return KitChapter.first_kit(kits)


func abilities_of(kit: Kit) -> Array[StringName]:
	return kit.order.filter(func(ability: StringName) -> bool: return rank(kit.id, ability, state) > 0)


## Once the run has begun.
func begin() -> void:
	run.well_health = run.tuning.well_health * state.well
	_first_waves()
	give()
	if is_clast():
		run.breaker.open_up()
	keep(state)


## How far on the waves are as he comes here, and again after a no: the longer he is at a
## place the bigger they get, and he shouldn't be asked again within a minute.
func _first_waves() -> void:
	run.wave = mini(TUNING.waves_most, TUNING.waves + state.legs * TUNING.waves_more)
	run.first_wave = run.wave + 1


## His kits as they are now.
func give() -> void:
	for kit in run.kits:
		if not kit.owned:
			continue
		KitTree.give(kit, KitTalk.steps_of(kit.id), rank.bind(state))


func _which() -> int:
	return KitTree.stations().stations.find(story.station)


func is_clast() -> bool:
	return TUNING.goals[_which()] == 1


func is_through(stone: KitFoeStone) -> bool:
	return stone.is_breaker or not is_clast()


func crowd() -> float:
	return TUNING.crowds[_which()] * minf(pow(1.0 + TUNING.crowd_grows, state.legs), TUNING.crowd_grows_most)


func tougher() -> float:
	return TUNING.toughers[_which()] * pow(1.0 + TUNING.tougher_grows, state.legs)


func stones() -> float:
	return TUNING.stones[_which()] * pow(1.0 + TUNING.stones_grow, state.legs)


## With this place, which the state has once it is over: whoever leaves in the middle
## begins it again, and its years with it.
func years() -> int:
	return int((_before + Cycle.director().play_time) * TUNING.years_a_second)


func tick(delta: float) -> void:
	# He left as he was asked: he is asked again.
	if state.asked and not run.over:
		break_due.emit()
		return
	_send_fused(delta)
	_keeps -= delta
	if _keeps > 0.0 or run.over:
		return
	_keeps = KEEPS_EVERY
	# Whoever leaves in the middle comes back to the Well as it was.
	state.well = minf(state.well, maxf(0.05, run.well_health / run.tuning.well_health))
	keep(state)


## One of them comes down a road, from some places on.
func _send_fused(delta: float) -> void:
	if state.legs < TUNING.fused_from or run.over:
		return
	_next_fused -= delta
	if _next_fused > 0.0 or run.fused.ones.size() >= TUNING.fused_most:
		return
	_next_fused = TUNING.fused_every
	var kind: StringName = KitFused.KINDS.keys()[run.rng.randi() % KitFused.KINDS.size()]
	var well: Vector3 = run.well_at()
	var way: Vector3 = run._wave_from(run.rng.randi() % run.layout.roads.size()) - well
	way.y = 0.0
	var lights: int = mini(TUNING.fused_lights_most, TUNING.fused_lights + state.legs / TUNING.fused_lights_after)
	if run.fused.send(kind, run.open_near(well + way.normalized() * minf(way.length(), TUNING.fused_off)), tougher(), lights):
		run.say(KitText.FUSED_COMES % KitText.FUSED[kind][0])


## For the HUD, as KitPast.shown.
func shown() -> Dictionary:
	return {"icon": &"years", "text": KitText.counted(KitText.HOLD_YEARS % years()), "share": -1.0, "hot": run.watch.presses}


func aim_text() -> String:
	if is_clast():
		return ""
	if story.has_rule(KitStation.Rule.NAMES):
		return KitText.NAMELESS[&"one" if run.outposts.size() == 1 else &"any"]
	return KitText.AIM_OUTPOSTS[1] if run.outposts.size() == 1 else KitText.MARCH_AIM_ANY


## The Well has just gone dark. True: he is asked, and nothing is over yet.
func asks() -> bool:
	if state.asking.is_empty():
		state.asking = asks_for(state, kits_of(state, story), did())
	if state.asking.is_empty():
		return false
	state.asked = true
	keep(state)
	break_due.emit()
	return true


## No: he goes on without this one, and the Well burns again.
func go_on_without(id: StringName) -> void:
	state.lost.append(id)
	state.asked = false
	state.asking.clear()
	if run.hand:
		run.hand.let_go()
	give()
	run.well_health = run.tuning.well_health * TUNING.well_again
	state.well = TUNING.well_again
	keep(state)
	var at: Vector3 = run.well_at()
	run.swarm().set_striker(0)
	run.thief.drops()
	run.swarm().kill_in_radius(at, TUNING.clears, 999.0)
	_first_waves()
	run._next_wave = TUNING.rests
	run.put_off_blow(TUNING.blow_after)
	run.fx.ring(at + Vector3.UP * 0.2, minf(TUNING.clears, 45.0), KitLook.PALETTE.color(&"honor"), 1.0)
	run.fx.puff(at + Vector3.UP * 0.6, 50, KitLook.PALETTE.color(&"honor"), 14.0, 0.4, 1.2)
	run.sounds.tell(&"fort_fell", 1.3, 0.8)
	run.shake(0.5)
	run.well_back.emit()


## This place is over: through it, or for good.
func leg_over(held: bool) -> void:
	state.seconds = _before + Cycle.director().play_time
	state.kills += run.kills
	state.downs += run.taln().downs
	state.hand = run.hand.id if run.hand else state.hand
	if held:
		state.legs += 1
		state.well = minf(1.0, run.well_health / run.tuning.well_health + TUNING.well_back)
		state.offer = offers_for(state, kits_of(state, story))
		keep(state)
	elif not state.only_try:
		Meta.state().end_final(years(), state.legs)
