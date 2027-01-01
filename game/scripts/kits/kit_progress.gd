class_name KitProgress
extends Node
## How the four-kit run hands things to him (P2-41, spec v1.54; P2-43, spec
## v1.57): one kit at the start, its abilities one at a time, another kit after
## an outpost. KitRunTuning.comes says when he gets something new (as light
## comes in, in the quiet spell after a set of waves, or when he asks for it),
## and KitRunTuning.many how many kits a run has. Once he has everything, a kit
## hits harder instead.
##
## The kit in his hand comes first, and no new thing comes before he has used
## the last. Nobody but the run, the HUD and the menu asks this node anything.

signal learned(kit: Kit, ability: StringName)
signal stepped(kit: Kit)
signal took(kit: Kit)
## A kit from an earlier station is his again, out of his hand (P2-51).
signal came_back(kit: Kit)
signal hinted(text: String)
## He may pick another kit now.
signal pick_due(from: Array[Kit])
## In place of a kit's first step up he picks one of its two ways (KitKnack), and
## then it is his.
signal knack_due(kit: Kit)
signal knew(kit: Kit)
## He asked for something new: one of these, each {kit, ability}; no ability: a step up.
signal offer_due(from: Array[Dictionary])
## In the campaign he has a point to put into one of his kits, or wants to see them (KitTree).
signal point_due

## Shared buttons he is told of, with what counts as having found it himself.
const HINTS: Array[Array] = [
	[&"space", KitText.HINT_SPACE], [&"under", KitText.HINT_UNDER], [&"over", KitText.HINT_OVER],
]
const HINTS_KITS: Array[Array] = [[&"switch", KitText.HINT_SWITCH], [&"auto", KitText.HINT_AUTO]]
## He hasn't touched the last new thing: it waits this long, no longer.
const PATIENCE := 45.0
const PICK_AFTER := 2.0
const LAST_KIT_AFTER := 40.0
## A Thunderclast has come down and the run goes on: he sees it lie there first.
const NEXT_AFTER := 4.0

## Which one he knows now, where he can have several (KitChapter).
var knew_way: StringName = &""
var run: KitRun
var tuning: KitRunTuning
var light: float = 0.0
var given: int = 0
## Kits this run has in all.
var kits_most: int = 4
## And how many it had room for as it began: it can be more where a run goes on.
var kits_first: int = 4
## Whether this run, Held, gives the next one a kit more.
var counts: bool = false
## Everything he got: {at, kit, what, used}. at and used are seconds of play,
## used is -1 until he has used it himself; what is &"kit", &"step" or an ability.
var book: Array[Dictionary] = []

var _quiet_left: float = 0.0
var _untouched: StringName = &""
var _waited: float = 0.0
var _hints: Array[Array] = []
var _picks: int = 0
var _pick_left: float = 0.0
var _last_left: float = -1.0
var _looks_left: float = 0.0
## Seconds since he took a kit.
var _since_kit: float = 0.0
var _clock: float = 0.0
var _since_wave: float = 0.0
var _in_spell: bool = false
## He has had what this quiet spell gives, and what this set may tell him.
var _had: bool = false
var _told: bool = false
## Whose two ways he is asked about as soon as he stands and nothing is on the screen.
var _knack_for: Kit = null


func set_up(of: KitRun) -> void:
	run = of
	tuning = run.tuning
	run.swarm().enemy_died.connect(_on_enemy_died)
	run.wave_sent.connect(func(_index: int) -> void:
		_since_wave = 0.0
		_in_spell = false
		if _wave_of_set() == 1:
			_had = false
			_told = false)
	run.outpost_fell.connect(func(_stone: KitFoeStone) -> void:
		_picks += 1
		_pick_left = PICK_AFTER)
	run.breaker_opened.connect(func() -> void:
		if _has_room():
			_last_left = LAST_KIT_AFTER)
	run.ended.connect(_on_ended)
	for kit in run.kits:
		kit.used.connect(_on_used.bind(kit))


func begin(first: StringName, everything: bool) -> void:
	light = 0.0
	given = 0
	_picks = 0
	_last_left = -1.0
	_looks_left = 0.0
	_since_kit = 0.0
	_clock = 0.0
	_since_wave = 0.0
	_in_spell = false
	_had = false
	_told = false
	_untouched = &""
	_knack_for = null
	_quiet_left = tuning.quiet * 0.5
	book.clear()
	# In the campaign he has the kits he has come to, and what he has bought for them.
	var all: bool = everything and not is_settled()
	kits_most = run.kits.size() if all else kits_in_a_run()
	kits_first = kits_most
	if run.cycle:
		kits_most = run.cycle.state.kits.size()
		kits_first = kits_most
	counts = not everything and not run.story.is_on() and run.layout.kits_most == 0 and tuning.many == KitRunTuning.Many.ONE_MORE_EACH_TIME and kits_most < run.kits.size()
	_hints.clear()
	_add_hints(HINTS)
	if all or (kits_most > 1 and (run.story.has_all() or run.cycle)):
		_add_hints(HINTS_KITS)
	for kit in run.kits:
		if run.cycle and not run.cycle.has_kit(kit.id):
			continue
		if all or kit.id == first or run.cycle or run.story.begins_with(kit):
			kit.owned = true
			_write_down(kit, &"kit")
			# What he could do with it before he came here.
			if run.story.is_on() and not all and run.cycle == null:
				for ability in run.story.abilities_of(kit, run.story.has_all()):
					kit.learn(ability)
		if all:
			for ability in kit.order:
				kit.learn(ability)
		# At his stations he has those he picked for good.
		if run.story.is_on() and not run.story.is_past() and KitKnack.tuning.on and run.cycle == null and not is_settled():
			kit.knack = Meta.state().knacks.get(kit.id, &"")
	if is_trial():
		kits_most = run.practice.trial_kits().size()
		kits_first = kits_most
		for id in run.practice.trial_kits():
			run.kit(id).owned = true
			KitTree.give(run.kit(id), KitTalk.steps_of(id))
	_show_seams()


## What came when, for a report: "0 meteor, 58 cairn (71), ...". In brackets:
## when he used it first.
func book_text() -> String:
	return ", ".join(book.map(func(one: Dictionary) -> String:
		var what: String = one.kit if one.what == &"kit" else ("%s harder" % one.kit if one.what == &"step" else String(one.what))
		return "%d %s%s" % [one.at, what, "" if one.used < 0.0 else " (%d)" % one.used]))


## How many kits the next run has, the one he starts with included.
func kits_in_a_run() -> int:
	if run.story.is_on():
		if run.story.final:
			return maxi(1, run.story.kits_held().size())
		return maxi(1, run.story.kits_from_before().size() + int(run.story.station.kit != &""))
	if run.layout.kits_most > 0:
		return run.layout.kits_most
	match tuning.many:
		KitRunTuning.Many.TWO:
			return 2
		KitRunTuning.Many.ONE_MORE_EACH_TIME:
			return mini(run.kits.size(), 2 + Meta.state().kit_runs_held)
	return run.kits.size()


## What the next ability costs.
func cost() -> float:
	return minf(tuning.light_most, tuning.light_first + tuning.light_more * given)


## What he can do here is said before it begins, and nothing comes by itself: in the
## campaign, the Final Desolation and a Desolation run.
func is_settled() -> bool:
	return run.story.chapter != null or run.story.final != null or (run.cycle != null and run.cycle.state.rogue) or is_trial()


## He tries out what he could put his points into (KitTree.begin_trial).
func is_trial() -> bool:
	return KitTree.on_trial and run.practice.on


## For the HUD's bar: how near the next new thing is.
func share() -> float:
	if run.practice.on:
		return run.practice.again_share()
	if tuning.comes == KitRunTuning.Comes.BETWEEN_WAVES:
		return 1.0 if in_spell() else float(_wave_of_set()) / tuning.set_waves
	return clampf(light / maxf(cost(), 1.0), 0.0, 1.0)


## And what the bar says.
func share_text() -> String:
	if is_trial():
		return KitText.TRY_NOW
	if run.practice.on:
		return KitText.PRACTICE_AGAIN if run.practice.again_share() > 0.0 else KitText.PRACTICE_BAR
	if run.story.chapter and KitTree.points_left() > 0:
		return KitText.counted(KitText.POINTS_NOW % KitTree.points_left())
	if has_everything():
		return KitText.ALL_KNOWN
	match tuning.comes:
		KitRunTuning.Comes.BETWEEN_WAVES:
			if in_spell() and not run.story.has_rule(KitStation.Rule.SLEEP):
				return KitText.SPELL
			if run.story.has_rule(KitStation.Rule.SLEEP):
				return KitText.WAVE_NOW % maxi(run.wave, 1)
			var more: int = tuning.set_waves - maxi(_wave_of_set(), 1)
			return KitText.counted(KitText.WAVES_LEFT % more) if more > 0 else KitText.LAST_WAVE
		KitRunTuning.Comes.WHEN_ASKED:
			return KitText.ASK_NOW if light >= cost() else KitText.LIGHT
	return KitText.LIGHT


func has_everything() -> bool:
	return _next().is_empty() and not is_settled()


# --- the waves' part in it -------------------------------------------------------

func _in_sets() -> bool:
	return tuning.comes == KitRunTuning.Comes.BETWEEN_WAVES


## 1 to set_waves; 0 before the first.
func _wave_of_set() -> int:
	return 0 if run.wave <= 0 else (run.wave - 1) % tuning.set_waves + 1


## Seconds until the wave after this one.
func wave_wait(index: int) -> float:
	if run.story.has_rule(KitStation.Rule.SLEEP) or not _in_sets() or index % tuning.set_waves != 0:
		return tuning.wave_interval
	return tuning.set_interval_open if run.breaker_kneels() else tuning.set_interval


## How many come, against a wave of a run with all four kits and no sets.
func wave_size(index: int) -> float:
	var size: float = _by_kits(tuning.waves_by_kits)
	if _in_sets() and not tuning.set_sizes.is_empty():
		size *= tuning.set_sizes[mini((index - 1) / tuning.set_waves, tuning.set_sizes.size() - 1)]
	return size


## The Health of the outposts and the breaker, the same way.
func stone_size() -> float:
	return _by_kits(tuning.stones_by_kits)


func _by_kits(sizes: PackedFloat32Array) -> float:
	return 1.0 if sizes.is_empty() else sizes[clampi(kits_most, 1, sizes.size()) - 1]


## A set is through, and nobody much is on him. It lasts until the next set.
func in_spell() -> bool:
	return _in_spell


func _look_for_spell() -> void:
	if _in_spell or not _in_sets() or _wave_of_set() != tuning.set_waves or _since_wave < tuning.spell_after:
		return
	# Nobody asks him anything while they are getting into the Well (P2-133).
	if run.watch.presses and _since_wave < tuning.spell_latest:
		return
	# Without a quiet spell he still gets what it would have brought.
	_in_spell = run.story.has_rule(KitStation.Rule.SLEEP) or _since_wave >= tuning.spell_latest \
			or run.swarm().query_count_in_radius(run.taln().global_position, tuning.spell_near) < tuning.spell_few


## A Thunderclast is down and the run goes on (KitOnward): a quiet spell, with another kit
## in it if the map takes one, or else a step up. A new set of waves comes after it.
func goes_on() -> void:
	if run.layout.kits_most == 0:
		kits_most = mini(kits_most + 1, run.kits.size())
	run.wave = ceili(float(run.wave) / tuning.set_waves) * tuning.set_waves
	_in_spell = _in_sets()
	_had = false
	_last_left = -1.0
	_picks += 1
	_pick_left = 0.0
	_looks_left = NEXT_AFTER
	# Now, and not when it is over: he may quit before that.
	if counts and run.onward.fell == 1:
		Meta.state().hold_kit_run()


# --- what he gets ----------------------------------------------------------------

func _on_enemy_died(type_id: StringName, _at: Vector3, rewarded: bool) -> void:
	if rewarded and type_id != KitStory.NOT_THERE:
		light += tuning.light_big if run.is_big(type_id) else 1.0


func _on_used(ability: StringName, by_itself: bool, kit: Kit) -> void:
	if ability == _untouched:
		_untouched = &""
	if by_itself:
		return
	for one in book:
		if one.kit == kit.id and one.what == ability and one.used < 0.0:
			one.used = _clock


func _on_ended(outcome: Cycle.Outcome) -> void:
	# A run that goes on was counted as its first one fell.
	if counts and run.onward.fell == 0 and run.is_as_held(outcome):
		Meta.state().hold_kit_run()


func _write_down(kit: Kit, what: StringName) -> void:
	book.append({"at": _clock, "kit": kit.id, "what": what, "used": -1.0})


## Kits he could still get in this run.
func _kits_left() -> Array[Kit]:
	return run.kits.filter(func(kit: Kit) -> bool: return not kit.owned)


func _has_room() -> bool:
	return run.owned_kits().size() < kits_most


## {kit, ability} he gets next; no ability: a step up. Empty: nothing left.
func _next() -> Dictionary:
	if is_settled():
		return {}
	var kits: Array[Kit] = run.owned_kits()
	# The kit in his hand first, then the one with the fewest.
	kits.sort_custom(func(a: Kit, b: Kit) -> bool:
		if a.in_hand != b.in_hand:
			return a.in_hand
		return a.known.size() < b.known.size())
	for kit in kits:
		var ability: StringName = _next_of(kit)
		if ability != &"":
			return {"kit": kit, "ability": ability}
	return _next_step()


## At a station he gets what it has for him and no more.
func _next_of(kit: Kit) -> StringName:
	if not run.story.is_on():
		return kit.next_ability()
	for ability in run.story.abilities_of(kit):
		if not kit.known.get(ability, false):
			return ability
	return &""


## The next thing now, whatever the waves do.
func give_next() -> void:
	var next: Dictionary = _next()
	if not next.is_empty():
		_give(next.kit, next.ability)


func _next_step() -> Dictionary:
	if run.story.is_on() or run.cycle:
		return {}
	var kits: Array[Kit] = run.owned_kits()
	kits.sort_custom(func(a: Kit, b: Kit) -> bool:
		return a.steps() < b.steps() if a.steps() != b.steps() else a.in_hand and not b.in_hand)
	for kit in kits:
		if kit.step < tuning.steps_most + run.onward.steps_more():
			return {"kit": kit, "ability": &""}
	return {}


func tick(delta: float) -> void:
	_clock += delta
	_quiet_left -= delta
	_waited += delta
	_since_wave += delta
	_look_for_spell()
	if _looks_left > 0.0:
		_looks_left -= delta
		return
	if _knack_for:
		if _is_calm():
			knack_due.emit(_knack_for)
			_knack_for = null
		return
	if _tick_picks(delta):
		return
	if _in_sets():
		_tick_sets()
		return
	if _quiet_left > 0.0:
		return
	if tuning.comes == KitRunTuning.Comes.AS_THEY_COME and light >= cost() and _is_through():
		var next: Dictionary = _next()
		if not next.is_empty():
			light -= cost()
			_give(next.kit, next.ability)
			return
	_hint()


## One new thing a quiet spell, and at most one hint while a set comes.
func _tick_sets() -> void:
	if not _in_spell:
		if not _told and _quiet_left <= 0.0:
			_told = _hint()
		return
	if _had or not _is_through():
		return
	if run.story.chapter:
		_ask_point()
		return
	var next: Dictionary = _next()
	if not next.is_empty():
		_had = true
		_give(next.kit, next.ability)


## A point he has just earned: he is asked once he stands, if there is anything he could buy.
func _ask_point() -> void:
	var chapter: KitChapter = run.story.chapter
	if run.over or not chapter.asks or not _is_calm():
		return
	chapter.asks = false
	_had = true
	var kits: Array[StringName] = []
	kits.assign(run.owned_kits().map(func(kit: Kit) -> StringName: return kit.id))
	if KitTree.can_buy_any(kits):
		point_due.emit()


## He has used the last new thing, or has had long enough to.
func _is_through() -> bool:
	return _untouched == &"" or _waited > PATIENCE


## Told once, ever, and never what he has found himself. False: nothing to tell.
func _hint() -> bool:
	while not _hints.is_empty():
		var hint: Array = _hints.pop_front()
		if Meta.state().know_kit_hint(hint[0]) and not run.hands.done.get(hint[0], false):
			_quiet_left = tuning.quiet
			hinted.emit(hint[1])
			return true
	return false


func _add_hints(from: Array[Array], in_front: bool = false) -> void:
	var fresh: Array[Array] = from.filter(func(hint: Array) -> bool:
		return not Meta.state().kit_hints.has(hint[0]) and not _hints.has(hint))
	_hints = fresh + _hints if in_front else _hints + fresh


## True while a pick only waits for a quiet moment.
func _tick_picks(delta: float) -> bool:
	# There the kits come with the stations.
	if run.story.is_on() or run.cycle:
		return false
	_since_kit += delta
	if _last_left > 0.0 and not run.breaker_walks:
		_last_left -= delta
		if _last_left <= 0.0:
			_picks += 1
	# Who can't get an outpost down with what he has gets another kit anyway.
	if _picks <= 0 and _since_kit > tuning.kit_latest and _has_room():
		_picks = 1
	if _picks <= 0:
		return false
	_pick_left -= delta
	if _pick_left > 0.0:
		return false
	if _in_sets():
		if _had or not _in_spell:
			return false
	elif _since_kit < tuning.kit_gap and _has_room():
		return false
	elif _quiet_left > 0.0:
		return true
	if not _has_room():
		_picks -= 1
		_step_instead()
		return true
	if not _is_calm():
		return true
	_picks -= 1
	_since_kit = 0.0
	_had = true
	pick_due.emit(_kits_left())
	return true


## A menu may come up: he stands, and looks at nothing far off.
func _is_calm() -> bool:
	return run.taln().state == KitTaln.State.GROUND and run.camera().view == KitCamera.View.BEHIND


## An outpost down, and this run has no more kits: one of his hits harder.
func _step_instead() -> void:
	var next: Dictionary = _next_step()
	if not next.is_empty():
		_had = true
		_give(next.kit, &"")


## Another kit, into his hand.
func take(kit: Kit) -> void:
	kit.owned = true
	_write_down(kit, &"kit")
	_show_seams()
	_quiet_left = tuning.quiet
	_untouched = &""
	_add_hints(HINTS_KITS, true)
	run.hands.done.erase(&"switch")
	run.take_kit(kit)
	took.emit(kit)


## Kits he has from before, with all they could do. They go on by themselves.
func give_back(ids: Array[StringName]) -> void:
	for id in ids:
		var kit: Kit = run.kit(id)
		if kit.owned:
			continue
		kit.owned = true
		_write_down(kit, &"kit")
		for ability in run.story.abilities_of(kit):
			kit.learn(ability)
		came_back.emit(kit)
	if not ids.is_empty():
		_show_seams()
		_add_hints(HINTS_KITS, true)
		run.hands.done.erase(&"switch")


## F: something new, if he has the light for it. False: not yet.
func ask() -> bool:
	if (run.story.chapter or is_trial()) and not run.over:
		point_due.emit()
		return true
	if tuning.comes != KitRunTuning.Comes.WHEN_ASKED or run.over:
		return false
	var first: Dictionary = _next()
	if light < cost() or first.is_empty():
		run.say(KitText.ALL_KNOWN if first.is_empty() else KitText.ASK_LATER)
		return false
	var offer: Array[Dictionary] = [first]
	for kit in run.owned_kits():
		if kit != first.kit and kit.next_ability() != &"":
			offer.append({"kit": kit, "ability": kit.next_ability()})
			break
	if offer.size() < 2 and first.ability != &"" and not _next_step().is_empty():
		offer.append(_next_step())
	offer_due.emit(offer)
	return true


## His answer to an offer.
func choose(one: Dictionary) -> void:
	light -= cost()
	_give(one.kit, one.ability)


func _give(kit: Kit, ability: StringName) -> void:
	given += 1
	_quiet_left = tuning.quiet
	_waited = 0.0
	if ability == &"" and takes_knack(kit):
		_untouched = &""
		_knack_for = kit
		return
	_write_down(kit, &"step" if ability == &"" else ability)
	if ability == &"":
		kit.step += 1
		_untouched = &""
		stepped.emit(kit)
		return
	kit.learn(ability)
	# Only what has a button of its own can wait for him to press it.
	_untouched = ability if kit.keys.has(ability) and kit.in_hand else &""
	learned.emit(kit, ability)


## Its next step is a pick between its two ways.
func takes_knack(kit: Kit) -> bool:
	return KitKnack.tuning.on and kit.knack == &"" and not run.story.is_on()


func take_knack(kit: Kit, knack: StringName) -> void:
	kit.knack = knack
	_quiet_left = tuning.quiet
	_write_down(kit, knack)
	knew.emit(kit)


## True while he hasn't used the last new thing, for the HUD's card.
func waits_for(ability: StringName) -> bool:
	return ability != &"" and ability == _untouched and _waited < PATIENCE


## Seams are lit for whoever can raise something there.
func _show_seams() -> void:
	for seam: Node3D in run.get_node(^"Seams").get_children():
		seam.visible = run.earth().owned
