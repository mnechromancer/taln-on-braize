class_name KitProgress
extends Node
## How the four-kit run hands things to him (P2-41, spec v1.54): one kit at the
## start, its abilities one at a time as he gathers light from whoever goes
## down, another kit with each outpost (or after a while without one), the last
## before the breaker. Never two new things close together, never two kits
## within a minute, and no new thing before he has used the last.
## Once he has everything, light makes a kit hit harder.
##
## The progression pass replaces this node; nobody but the HUD and the run
## asks it anything.

signal learned(kit: Kit, ability: StringName)
signal stepped(kit: Kit)
signal took(kit: Kit)
signal hinted(text: String)
## He may pick another kit now.
signal pick_due(from: Array[Kit])

## Shared buttons he is told of, with what counts as having found it himself.
const HINTS: Array[Array] = [
	[&"space", KitText.HINT_SPACE], [&"under", KitText.HINT_UNDER], [&"over", KitText.HINT_OVER],
]
## He hasn't touched the last new thing: it waits this long, no longer.
const PATIENCE := 45.0
const PICK_AFTER := 2.0
const LAST_KIT_AFTER := 40.0

var run: KitRun
var tuning: KitRunTuning
var light: float = 0.0
var given: int = 0

var _quiet_left: float = 0.0
var _untouched: StringName = &""
var _waited: float = 0.0
var _hints: Array[Array] = []
var _picks: int = 0
var _pick_left: float = 0.0
var _last_left: float = -1.0
## Seconds since he took a kit.
var _since_kit: float = 0.0


func set_up(of: KitRun) -> void:
	run = of
	tuning = run.tuning
	run.swarm().enemy_died.connect(_on_enemy_died)
	run.outpost_fell.connect(func(_stone: KitFoeStone) -> void:
		_picks += 1
		_pick_left = PICK_AFTER)
	run.breaker_opened.connect(func() -> void: _last_left = LAST_KIT_AFTER)
	for kit in run.kits:
		kit.used.connect(func(ability: StringName, _by_itself: bool) -> void:
			if ability == _untouched:
				_untouched = &"")


func begin(first: StringName, everything: bool) -> void:
	light = 0.0
	given = 0
	_picks = 0
	_last_left = -1.0
	_since_kit = 0.0
	_untouched = &""
	_quiet_left = tuning.quiet * 0.5
	_hints = HINTS.duplicate()
	if everything:
		_hints.append([&"switch", KitText.HINT_SWITCH])
		_hints.append([&"auto", KitText.HINT_AUTO])
	for kit in run.kits:
		if everything or kit.id == first:
			kit.owned = true
		if everything:
			for ability in kit.order:
				kit.learn(ability)
	_show_seams()


## What the next ability costs.
func cost() -> float:
	return minf(tuning.light_most, tuning.light_first + tuning.light_more * given)


func share() -> float:
	return clampf(light / maxf(cost(), 1.0), 0.0, 1.0)


func has_everything() -> bool:
	return _next().is_empty()


func _on_enemy_died(type_id: StringName, _at: Vector3, rewarded: bool) -> void:
	if rewarded:
		light += tuning.light_big if type_id == run.brute.id else 1.0


## {kit, ability} he gets next; no ability: a step up. Empty: nothing left.
func _next() -> Dictionary:
	var kits: Array[Kit] = run.owned_kits()
	# The kit in his hand first, then the one with the fewest.
	kits.sort_custom(func(a: Kit, b: Kit) -> bool:
		if a.in_hand != b.in_hand:
			return a.in_hand
		return a.known.size() < b.known.size())
	for kit in kits:
		if kit.next_ability() != &"":
			return {"kit": kit, "ability": kit.next_ability()}
	kits.sort_custom(func(a: Kit, b: Kit) -> bool:
		return a.step < b.step if a.step != b.step else a.in_hand and not b.in_hand)
	for kit in kits:
		if kit.step < tuning.steps_most:
			return {"kit": kit, "ability": &""}
	return {}


func tick(delta: float) -> void:
	_quiet_left -= delta
	_waited += delta
	if _tick_picks(delta):
		return
	if _quiet_left > 0.0:
		return
	if light >= cost() and (_untouched == &"" or _waited > PATIENCE):
		var next: Dictionary = _next()
		if not next.is_empty():
			light -= cost()
			given += 1
			_give(next.kit, next.ability)
			return
	while not _hints.is_empty():
		var hint: Array = _hints.pop_front()
		if not run.hands.done.get(hint[0], false):
			_quiet_left = tuning.quiet
			hinted.emit(hint[1])
			return


## True while a pick only waits for a quiet moment.
func _tick_picks(delta: float) -> bool:
	_since_kit += delta
	if _last_left > 0.0 and not run.breaker_walks:
		_last_left -= delta
		if _last_left <= 0.0:
			_picks += 1
	# Who can't get an outpost down with what he has gets another kit anyway.
	if _picks <= 0 and _since_kit > tuning.kit_latest:
		_picks = 1
	if _picks <= 0:
		return false
	_pick_left -= delta
	if _pick_left > 0.0 or _since_kit < tuning.kit_gap:
		return false
	if _quiet_left > 0.0 or run.taln().state != KitTaln.State.GROUND or run.camera().view != KitCamera.View.BEHIND:
		return true
	_picks -= 1
	var left: Array[Kit] = run.kits.filter(func(kit: Kit) -> bool: return not kit.owned)
	_since_kit = 0.0
	if left.is_empty():
		return false
	pick_due.emit(left)
	return true


## Another kit, into his hand.
func take(kit: Kit) -> void:
	kit.owned = true
	_show_seams()
	_quiet_left = tuning.quiet
	_untouched = &""
	if not run.hands.done.get(&"switch", false):
		_hints.push_front([&"switch", KitText.HINT_SWITCH])
		_hints.insert(1, [&"auto", KitText.HINT_AUTO])
	run.hands.done.erase(&"switch")
	run.take_kit(kit)
	took.emit(kit)


func _give(kit: Kit, ability: StringName) -> void:
	_quiet_left = tuning.quiet
	_waited = 0.0
	run.sounds.tell(&"light", 1.4)
	if ability == &"":
		kit.step += 1
		_untouched = &""
		stepped.emit(kit)
		return
	kit.learn(ability)
	# Only what has a button of its own can wait for him to press it.
	_untouched = ability if kit.keys.has(ability) and kit.in_hand else &""
	learned.emit(kit, ability)


## Seams are lit for whoever can raise something there.
func _show_seams() -> void:
	for seam: Node3D in run.get_node(^"Seams").get_children():
		seam.visible = run.earth().owned
