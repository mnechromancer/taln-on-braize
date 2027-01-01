class_name Kit
extends Node
## One of Taln's four kits on the four-kit run (P2-41, spec v1.54). In his
## hand it answers his buttons: the left one hits, the right one is its
## special, and Q, E, R and F are its abilities. Out of his hand it goes on by
## itself (help), unless he has switched that off, and never moves him, turns
## his view or uses up what he would miss.

## The way he picked for it did something worth a word (KitKnack).
signal did(knack: StringName)
## An ability went off: by his hand, or by itself.
signal used(ability: StringName, by_itself: bool)

const LEFT := &"left"
const RIGHT := &"right"
## Who struck, for the swarm (SwarmServer.set_striker): one number a kit. What
## belongs to none of them (his coming up, the Well's guards) is 0.
const STRIKERS: Dictionary[StringName, int] = {&"meteor": 1, &"plague": 2, &"earth": 3, &"summon": 4}

var id: StringName = &""
var run: KitRun
var taln: KitTaln
## Whatever a kit does to the swarm through this counts as its own.
var swarm: SwarmServer:
	get:
		if swarm:
			swarm.set_striker(striker)
			if art > 0:
				swarm.set_art(art)
		return swarm
var striker: int = 0
## What he does to them just now by his own hand, for whoever remembers it
## (KitFused): one of arts, or 0.
var art: int = 0
## The numbers of this kit's, by ability.
var arts: Dictionary[StringName, int] = {}
var camera: KitCamera

var owned: bool = false
var in_hand: bool = false
var auto_on: bool = true
## Steps up: everything it does is this much harder.
var step: int = 0
## Which of its two ways to do something he has, if any (KitKnack).
var knack: StringName = &""
## And those he has learned in a cycle (KitCycle): as many as he gets.
var ways: Array[StringName] = []
## Abilities on the letter keys, in the order they come; key of each.
var order: Array[StringName] = []
var keys: Dictionary[StringName, StringName] = {}
## Those of them it has from the start, beside its own two buttons.
var from_the_start: Array[StringName] = []
## Which of its two buttons somebody new is told of first.
var shown_first: StringName = &"left"
var known: Dictionary[StringName, bool] = {}
var cooldowns: Dictionary[StringName, float] = {}
var full_cooldowns: Dictionary[StringName, float] = {}
## Its numbers as they are made. In the campaign a run may have a copy with others (KitTree).
var _made: Resource


func set_up(of: KitRun) -> void:
	run = of
	taln = of.taln()
	swarm = of.swarm()
	camera = of.camera()
	_made = get(&"tuning")
	_set_up()
	striker = STRIKERS[id]
	arts = KitFused.arts_of(id)


## Override: what it needs from the run, once.
func _set_up() -> void:
	pass


## Its own numbers again.
func plain() -> void:
	set(&"tuning", _made)
	if run.worth:
		run.worth.harder(self, 0)


## Everything back to a run's start.
func reset() -> void:
	owned = false
	in_hand = false
	auto_on = true
	step = 0
	knack = &""
	ways.clear()
	plain()
	known.clear()
	for ability in from_the_start:
		known[ability] = true
	cooldowns.clear()
	art = 0
	let_go()
	_reset()


func _reset() -> void:
	pass


## Whether he does it that way: it is the one he picked, or he has learned it.
func has_way(way: StringName) -> bool:
	return knack == way or ways.has(way)


## All of them, the one he picked first.
func all_ways() -> Array[StringName]:
	var out: Array[StringName] = ways.duplicate()
	if knack != &"" and not out.has(knack):
		out.push_front(knack)
	return out


## A button that does something though its ability isn't ready yet (KitKnack.BURST).
func again(_ability: StringName) -> bool:
	return false


## Space with this kit in hand, if it does something else than a leap now (KitKnack.SWAP).
func instead_of_leap() -> bool:
	return false


## Steps up and the way he picked, together.
func steps() -> int:
	return step + int(knack != &"")


func power() -> float:
	return 1.0 + run.tuning.step_power * step


## What strikes from here on is this one's doing, if it is one he can put points into
## (KitWorth). Gives back what it was before, for afterwards.
func counts_as(node: StringName) -> StringName:
	return run.worth.now(KitTree.key(id, node))


## True while it goes on by itself.
func helps() -> bool:
	return owned and auto_on and not in_hand


func knows(ability: StringName) -> bool:
	return owned and (ability == LEFT or ability == RIGHT or known.get(ability, false))


## The next ability it would get, or none.
func next_ability() -> StringName:
	for ability in order:
		if not known.get(ability, false):
			return ability
	return &""


func learn(ability: StringName) -> void:
	known[ability] = true
	_learned(ability)


func _learned(_ability: StringName) -> void:
	pass


func ability_on(key: StringName) -> StringName:
	for ability: StringName in keys:
		if keys[ability] == key:
			return ability
	return &""


func is_ready(ability: StringName) -> bool:
	return knows(ability) and cooldowns.get(ability, 0.0) <= 0.0


func cool(ability: StringName, seconds: float) -> void:
	cooldowns[ability] = seconds
	full_cooldowns[ability] = seconds


## 0 just used, 1 ready.
func readiness(ability: StringName) -> float:
	var left: float = cooldowns.get(ability, 0.0)
	return 1.0 if left <= 0.0 else 1.0 - left / maxf(full_cooldowns.get(ability, 1.0), 0.01)


## Every physics frame, owned or not in his hand: things in the world go on.
func tick(delta: float) -> void:
	var quicker: float = 1.0 + 0.2 * step
	for ability: StringName in cooldowns:
		cooldowns[ability] = maxf(0.0, cooldowns[ability] - delta * quicker)
	_tick(delta)
	if in_hand:
		_in_hand(delta)
	elif helps() and taln.is_up():
		help(delta)


func _tick(_delta: float) -> void:
	pass


## What he needs before this can do anything, in the words he is told if he presses
## it anyway: a wall before him, somebody who is ill. Empty while it would do
## something. The HUD shows such a button as one he can't use now (P2-122).
func lacks(_ability: StringName) -> String:
	return ""


## Every physics frame while it is in his hand.
func _in_hand(_delta: float) -> void:
	pass


## Every picture while it is in his hand: where what he aims would stand (KitAims).
func shows() -> void:
	pass


## Every physics frame while it is out of his hand and may go on by itself.
func help(_delta: float) -> void:
	pass


## His buttons: LEFT, RIGHT, or an ability by name; down and up.
func press(_button: StringName) -> void:
	pass


func release(_button: StringName) -> void:
	pass


## Does something of his by itself and leaves his own wait for it as it was:
## whenever he takes the kit, it is as ready as he left it.
func by_itself(ability: StringName, does: Callable) -> bool:
	var left: float = cooldowns.get(ability, 0.0)
	var full: float = full_cooldowns.get(ability, 1.0)
	var done: bool = does.call()
	cooldowns[ability] = left
	full_cooldowns[ability] = full
	return done


## Whatever he held, dropped: he went down, or switched, or a menu came up.
func let_go() -> void:
	pass


func take() -> void:
	in_hand = true


func put_away() -> void:
	let_go()
	in_hand = false


## What the HUD writes beside the kit's name: stone, motes, how many are ill.
func count_text() -> String:
	return ""


## The line under the crosshair, if it has something to say.
func hint_text() -> String:
	return ""


## Its color.
func color() -> Color:
	return KitLook.kit_color(id)


## The live enemies' slots in a radius.
func near(at: Vector3, radius: float) -> PackedInt32Array:
	return swarm.indices_in_radius(at, radius)


## The thickest crowd in range of him: where, and how many, or nothing.
func thickest(from: float, to: float, radius: float, least: int) -> Dictionary:
	var best := {}
	var most: int = least - 1
	var me: Vector3 = taln.global_position
	var slots: PackedInt32Array = swarm.indices_in_radius(me, to)
	# Every one of them needn't be asked: a crowd has many who would answer.
	var stride: int = maxi(1, slots.size() / 24)
	for k in range(0, slots.size(), stride):
		var at: Vector3 = swarm.get_enemy_position(slots[k])
		if me.distance_to(at) < from:
			continue
		var count: int = swarm.query_count_in_radius(at, radius)
		if count > most:
			most = count
			best = {"at": at, "count": count}
	return best
