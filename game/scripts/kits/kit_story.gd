class_name KitStory
extends Node
## Taln's story on the four-kit run (P2-51, spec v1.66): one station a run.
## It knows which station this run is, which ones are open and what he has from
## those he Held, and it does what is different there. The run makes it itself,
## so it is in no scene. Without a station (free play) it does nothing.
##
## What he has Held and the count of his runs are kept in MetaState. What is
## seen in the dark is KitDark's, and the nine who stand at the back are
## KitWatchers' (P2-56, spec v1.71).

## Somebody says something: &"taln" or &"toauma".
signal spoke(who: StringName, text: String)
## He fell through where he had come down.
signal fell_through(at: Vector3)

## He has broken a Fortress with that kit, so he knows how (MetaState.kit_hints; "_<kit>" comes after it).
const HOW := &"fortress_how"
const MOST_HOLES := 12
## The type of whoever isn't there. No kill, no light, no toll.
const NOT_THERE := &"not_there"
## A kit that should change waits this long for him to stand and let go.
const CHANGE_PATIENCE := 4.0
## What can't be taken along to another station: it takes that one's own walls.
const ONLY_THERE: Array[KitStation.Rule] = [KitStation.Rule.WAY_OUT]
## In the dark his map shows only what he sees, so there is nothing left to warn him.
const THE_SAME: Array[KitStation.Rule] = [KitStation.Rule.SIGHT, KitStation.Rule.WARNING]

## Where he came down on a station that takes no weight twice.
class Hole:
	var at: Vector3
	var since: float = 0.0
	var ring: MeshInstance3D

## The station the next scene begins with; the menu there takes it.
static var chosen: StringName = &""
## Whether he only tries it: as if he had Held all before it, and nothing is kept.
static var chosen_to_try: bool = false
## And the station whose thing he does without there as well (P2-76), or empty.
static var chosen_also: StringName = &""

var tuning: KitStoryTuning = preload("res://data/tuning/kits/kit_story_tuning.tres")
var run: KitRun
## This run's station, or null in free play.
var station: KitStation
## Back at a station he has Held, he does without one more thing: this one's
## (P2-76, spec v1.90). Null on his first time there.
var also: KitStation
## What the run that is over has opened: stations, or the whole way.
var opened: Array[KitStation] = []
var opened_way: bool = false
## And on Roshar, in the campaign.
var opened_past: Array[StringName] = []
## His best of this run on Roshar before now, 0 for none.
var past_before: float = 0.0
## Everything he does without on top of the station's own thing: that one, or all
## he has given up on the whole way.
var without: Array[KitStation] = []
## The whole way (P2-81), where this run is part of it; null elsewhere.
var march: KitMarch
## So many times as many of them, since the Well closed here before.
var eased: float = 1.0
var is_trying: bool = false
var holes: Array[Hole] = []
## How often he has landed on the Fortress in this run, as fast as it takes.
var _landed_on_it: int = 0
## Where the last wave came from, on a station with places of its own.
var wave_place: int = -1
## Who says what (P2-54).
var talk: KitTalk
## What he sees where it is dark, and the nine at the back; null elsewhere.
var dark: KitDark
var watchers: KitWatchers
## Where his kits change by themselves: which comes next (null: he isn't told
## yet), and in how long.
var next_kit: Kit
var kit_left: float = 0.0
## What is different on Roshar; null on Braize (P2-57).
var past: KitPast
## This run is a chapter of the campaign (P2-176); null everywhere else.
var chapter: KitChapter
## It is part of the Final Desolation (P2-177); null everywhere else.
var final: KitFinal

var _fallen_left: float = -1.0
## Seconds until he gets what this station has for a kit he knows already.
var _gift_left: float = -1.0
var _ghost_types: Dictionary[StringName, SwarmType] = {}
var _ghost_share: float = 0.0


func set_up(of: KitRun) -> void:
	run = of
	run.landed_hard.connect(_on_landed_hard)
	run.outpost_fell.connect(_on_outpost_fell)
	run.ended.connect(_on_ended)
	talk = KitTalk.new(self)


# --- what is open, and what he has ------------------------------------------------

func is_held(id: StringName) -> bool:
	if march or (final and final.state.only_try):
		return true
	if is_trying and station:
		return tuning.stations.find(tuning.station(id)) < tuning.stations.find(station)
	return Meta.state().stations_held.has(id)


## Whether he has Held all nine.
func has_been_everywhere() -> bool:
	return tuning.stations.all(func(one: KitStation) -> bool: return is_held(one.id))


## Stations he can go to now, in their order.
func open_stations() -> Array[KitStation]:
	return tuning.stations.filter(func(one: KitStation) -> bool:
		return not is_held(one.id) and one.after.all(is_held))


## What else he could do without at a station he has Held: the things he knows
## from the others he Held, or from any of them if he only tries it.
func things_for(at: KitStation, only_try: bool = false) -> Array[KitStation]:
	var kits: Array[StringName] = _kits_until(at) if only_try else kits_held()
	return tuning.stations.filter(func(one: KitStation) -> bool:
		if one == at or one.rule in ONLY_THERE or not (only_try or is_held(one.id)):
			return false
		if [at.rule, one.rule].all(func(rule: KitStation.Rule) -> bool: return rule in THE_SAME):
			return false
		match one.rule:
			KitStation.Rule.COMPANY:
				return kits.has(&"summon")
			KitStation.Rule.NAMES:
				return kits.size() > 1
		return true)


## The kits he has at a station that he only tries.
func _kits_until(at: KitStation) -> Array[StringName]:
	var out: Array[StringName] = []
	for one in tuning.stations.slice(0, tuning.stations.find(at) + 1):
		if one.kit != &"" and not out.has(one.kit):
			out.append(one.kit)
	return out


## The stations he can go back to.
func stations_again() -> Array[KitStation]:
	return held_stations().filter(func(one: KitStation) -> bool: return not things_for(one).is_empty())


## The stations he has Held, in their order.
func held_stations() -> Array[KitStation]:
	return tuning.stations.filter(func(one: KitStation) -> bool: return is_held(one.id))


## The kits of the stations he has Held, each once.
func kits_held() -> Array[StringName]:
	var out: Array[StringName] = []
	for one in held_stations():
		if one.kit != &"" and not out.has(one.kit):
			out.append(one.kit)
	return out


## Kits he has from before, without the one he has from the start here.
func kits_from_before() -> Array[StringName]:
	return kits_held().filter(func(id: StringName) -> bool: return station == null or id != station.kit)


## A kit's abilities from the stations he has Held and, with_this, from this
## one, in the kit's order.
func abilities_of(kit: Kit, with_this: bool = true) -> Array[StringName]:
	if chapter:
		return KitTree.abilities_of(kit)
	if final:
		return final.abilities_of(kit)
	var given: Array[StringName] = []
	for one in tuning.stations:
		if one.kit == kit.id and (with_this if one == station else is_held(one.id)):
			given.append_array(one.gives)
	var out: Array[StringName] = []
	for ability in kit.order:
		if given.has(ability):
			out.append(ability)
	return out


## Whose two ways he picks from for a station he went back to: its own kit's, or
## where it has none of its own one's he has picked for the least.
func knack_kit(id: StringName) -> Kit:
	var at: KitStation = tuning.station(id)
	if at and at.kit != &"":
		return run.kit(at.kit)
	for kit in run.kits:
		if not Meta.state().knacks.has(kit.id):
			return kit
	return run.hand if run.hand else run.kits[0]


func is_on() -> bool:
	return station != null


## Whether this run is one of the Desolations before Braize.
func is_past() -> bool:
	return station != null and tuning.past.has(station)


## How much is left of his time with the kit he has, where they change by themselves; 0 elsewhere.
func kit_share() -> float:
	return clampf(kit_left / by(KitStation.Rule.NAMES).kit_seconds, 0.0, 1.0) if has_rule(KitStation.Rule.NAMES) else 0.0


func has_rule(rule: KitStation.Rule) -> bool:
	return station != null and (station.rule == rule or without.any(func(one: KitStation) -> bool: return one.rule == rule))


## Whose numbers go for a rule here: the station's own, or the other's.
func by(rule: KitStation.Rule) -> KitStation:
	for one in without:
		if one.rule == rule:
			return one
	return station


## Whether he has been here and Held it, and does without more this time. He has
## all his kits from the start then.
func is_again() -> bool:
	return also != null


## Whether he has everything he ever got from the start here.
func has_all() -> bool:
	return is_again() or march != null or chapter != null or final != null


## Whether he has a kit from the start.
func begins_with(kit: Kit) -> bool:
	return has_all() and kits_held().has(kit.id)


## Nobody comes any more, at the end of the whole way.
func is_quiet() -> bool:
	return march != null and march.is_quiet()


## How many of them come, how much they and their stones take, against the map without the story.
func crowd() -> float:
	if not is_on():
		return 1.0
	if march:
		return station.crowd * march.crowd()
	if final:
		return station.crowd * final.crowd()
	return station.crowd * eased * (chapter.crowd() if chapter else 1.0) * (tuning.again_crowd * station.again_crowd * also.also_crowd if is_again() else station.fewer)


func tougher() -> float:
	return station.tougher * (march.tougher() if march else chapter.tougher() if chapter else final.tougher() if final else 1.0) if is_on() else 1.0


func stones() -> float:
	if march:
		return station.stones * march.stones()
	if final:
		return station.stones * final.stones()
	return station.stones * eased * (chapter.stones() if chapter else 1.0) * (tuning.again_stones * station.again_stones if is_again() else 1.0) if is_on() else 1.0


## At a station for its own sake, not back at it and not on the whole way (P2-172).
func is_first_time() -> bool:
	return is_on() and march == null and final == null and past == null and not is_again()


## How much of a blow counts here.
func taken() -> float:
	return station.taken if is_first_time() else 1.0


func guards() -> float:
	return station.guards if is_first_time() else 1.0


func fortress() -> float:
	return station.fortress if is_first_time() else 1.0


func is_plain() -> bool:
	return is_first_time() and station.is_plain


func throws_rest() -> float:
	return station.throws_rest if is_first_time() else 1.0


## What he does without here hasn't begun yet.
func rule_waits() -> bool:
	return is_first_time() and station.rule_waits and not run.outposts.any(func(one: KitFoeStone) -> bool: return one.is_down)


## How he breaks the Fortress with the kit of this station, in the goal's place, until
## he has broken one with it. Meteor: he throws himself at it from far off, and once he
## stands before it, away again.
func how_text() -> String:
	if not (is_first_time() and station.says_how) or Meta.state().kit_hints.has(_how()):
		return ""
	var stone: KitFoeStone = run.goal_stone()
	if stone == null or stone.is_breaker or stone.is_down:
		return ""
	match station.kit:
		&"plague":
			return KitText.HOW_EYE
		&"earth":
			var is_near: bool = run.earth().walls.any(func(wall: KitWall) -> bool:
				return is_instance_valid(wall) and not wall.blocks.is_empty() and stone.gap_to(wall.middle()) < tuning.wall_near)
			return KitText.HOW_WALL if not is_near else KitText.HOW_PUSH if chapter == null or run.earth().knows(&"push") else KitText.HOW_POINT if run.story.chapter and KitTree.can_buy(&"earth", &"push") else KitText.HOW_SPIKES
		&"summon":
			return KitText.HOW_ARMY
	if stone.gap_to(run.taln().global_position) < tuning.how_near:
		return KitText.HOW_AWAY
	return KitText.HOW_AGAIN if _landed_on_it > 0 else KitText.HOW


## What is kept once he has broken one with this kit.
func _how() -> StringName:
	return StringName("%s_%s" % [HOW, station.kit])


func _count_landing(at: Vector3, speed: float) -> void:
	var stone: KitFoeStone = run.goal_stone()
	if stone and not stone.is_breaker and stone.gap_to(at) < tuning.how_near and speed >= tuning.how_fast:
		_landed_on_it += 1


# --- a run -----------------------------------------------------------------------

## Begins a run at this station, or only tries it. without: he has Held it, and
## does without this one's thing as well. way: this run is part of the whole way.
func begin(at: KitStation, only_try: bool = false, that_too: KitStation = null, way: KitMarch.State = null, last: KitFinal.State = null) -> void:
	reset()
	station = at
	if last:
		final = KitFinal.new(self, last)
		add_child(final)
	also = that_too
	if also:
		without.append(also)
	if way:
		march = KitMarch.new(self, way)
		add_child(march)
		for id in way.without:
			without.append(tuning.station(id))
	is_trying = only_try and not tuning.past.has(at)
	eased = eases(at.id) if not march and not is_trying and not tuning.past.has(at) else 1.0
	# Not for whoever only tries it, and not in the five Desolations.
	if KitTree.tuning.on and not march and not final and not is_trying and run.cycle == null:
		chapter = KitChapter.new(self)
	run.begin(run.cycle.first() if run.cycle else final.first() if final else at.kit if at.kit != &"" else KitChapter.first_kit(kits_held()) if chapter else &"meteor", at.kit == &"")
	# What he has given up, his kits hit harder for. Back then he had all of it.
	for kit in run.kits:
		kit.step = KitTalk.steps_of(kit.id) if not is_past() else kit.step if run.cycle else 0
	if chapter:
		chapter.give()
	if not has_all() and not at.gives.is_empty() and kits_held().has(at.kit):
		_gift_left = tuning.gift_after
	kit_left = by(KitStation.Rule.NAMES).kit_seconds
	if has_rule(KitStation.Rule.SIGHT):
		dark = KitDark.new(run)
		add_child(dark)
	past = KitPast.of_rule(run, at)
	if past:
		add_child(past)
		past.happened.connect(talk.there)
	if not at.watchers.is_empty():
		watchers = KitWatchers.new(run)
		add_child(watchers)
	if march:
		march.begin()
	if final:
		final.begin()
		return
	talk.moment(march.first_words() if march else &"fewer.begin" if eased < 1.0 and talk.has_fresh(&"fewer.begin") else &"again.begin" if is_again() else StringName(at.id + ".begin"), tuning.begin_after)


## A place of the Final Desolation.
func begin_final(of: KitFinal.State) -> void:
	begin(KitFinal.place(of), of.only_try, null, null, of)


## How many of them come there now, against the first time.
func eases(id: StringName) -> float:
	return maxf(pow(tuning.closed_eases, Meta.state().stations_closed.get(id, 0)), tuning.closed_least)


func reset() -> void:
	station = null
	also = null
	without.clear()
	if march:
		march.queue_free()
		march = null
	if final:
		final.queue_free()
		final = null
	if chapter:
		chapter.let_go()
		chapter = null
	is_trying = false
	eased = 1.0
	wave_place = -1
	_fallen_left = -1.0
	_gift_left = -1.0
	_ghost_share = 0.0
	next_kit = null
	if dark:
		dark.queue_free()
		dark = null
	if watchers:
		watchers.queue_free()
		watchers = null
	if past:
		past.queue_free()
		past = null
	if talk:
		talk.reset()
	for hole in holes:
		hole.ring.queue_free()
	holes.clear()
	_landed_on_it = 0


func tick(delta: float) -> void:
	if station == null:
		return
	if not run.is_looking():
		talk.tick(delta)
	if march:
		march.tick(delta)
		if march.is_quiet():
			return
	if past:
		past.tick(delta)
	if chapter:
		chapter.tick()
	if final:
		final.tick(delta)
	_tick_holes(delta)
	if _gift_left > 0.0:
		_gift_left -= delta
		if _gift_left <= 0.0:
			run.progress.give_next()
	if has_rule(KitStation.Rule.NAMES):
		_tick_names(delta)


## With the Fortress down he has his other kits back, and all they could do.
## Where there are more, each has its share of them.
func _on_outpost_fell(_stone: KitFoeStone) -> void:
	if station == null:
		return
	if final == null:
		talk.moment(StringName(station.id + ".fortress"), tuning.fortress_after)
	if station.says_how:
		Meta.state().know_kit_hint(_how())
	_send_ghosts_off()
	# Not in the Desolations: there he has what he picked, whatever he has Held here.
	if run.cycle:
		return
	var missing: Array[StringName] = kits_from_before().filter(func(id: StringName) -> bool: return not run.kit(id).owned)
	var left: int = run.outposts.filter(func(one: KitFoeStone) -> bool: return not one.is_down).size()
	run.progress.give_back(missing.slice(0, ceili(missing.size() / (left + 1.0))))


func _on_ended(outcome: Cycle.Outcome) -> void:
	if chapter:
		chapter.over(outcome == Cycle.Outcome.HELD)
	if run.cycle:
		talk.stop()
	elif final:
		talk.stop()
		final.leg_over(outcome == Cycle.Outcome.HELD)
	elif march:
		talk.stop()
		march.leg_over(outcome == Cycle.Outcome.HELD)
	elif is_past():
		talk.stop()
		var number: float = past.number() if past else 0.0
		past_before = Meta.state().past_best.get(station.id, 0.0)
		Meta.state().mark_past(station.id, outcome == Cycle.Outcome.HELD, number if number > 0.0 else Cycle.director().play_time, number > 0.0)
	elif is_trying:
		talk.stop()
	elif station:
		talk.stop()
		var before: Array[KitStation] = open_stations()
		var past_open: Array[StringName] = _open_past()
		var all_before: bool = has_been_everywhere()
		Meta.state().count_closed(station.id, outcome == Cycle.Outcome.HELD)
		Meta.state().mark_station(station.id, outcome == Cycle.Outcome.HELD, also.id if also else &"")
		opened = open_stations().filter(func(one: KitStation) -> bool: return not before.has(one))
		opened_way = has_been_everywhere() and not all_before
		opened_past = _open_past().filter(func(id: StringName) -> bool: return not past_open.has(id))


## The places on Roshar he can go to in the campaign.
func _open_past() -> Array[StringName]:
	return KitTree.tuning.roshar.filter(func(id: StringName) -> bool: return CampaignMap.is_open(self, id))


# --- where waves come from -------------------------------------------------------

## The next wave's place, where the station has places of its own.
func pick_wave_place() -> void:
	if station == null or station.wave_places.is_empty() or station.rule != KitStation.Rule.WARNING:
		return
	var next: int = run.rng.randi() % maxi(station.wave_places.size() - (1 if wave_place >= 0 else 0), 1)
	wave_place = next + 1 if wave_place >= 0 and next >= wave_place else next


## Whether anybody can say that the Well is in danger: not where nobody counts,
## not where nothing warns him, and not once they are all away.
func tells_of_well() -> bool:
	return not run.practice.on and not has_rule(KitStation.Rule.COUNT) and not has_rule(KitStation.Rule.WARNING) and (past == null or past.can_be_saved())


## Whether he is told that the Thunderclast has got close to the Well. He is also
## where nobody counts, without a number. On the whole way he is at any place: one Well
## has to do for all nine (P2-133).
func tells_of_stone() -> bool:
	return (march != null or not has_rule(KitStation.Rule.WARNING)) and (past == null or past.can_be_saved())


## Whether his map shows somebody who stands here.
func shows(at: Vector3) -> bool:
	if dark:
		return dark.sees(at)
	if not has_rule(KitStation.Rule.WARNING):
		return true
	return at.distance_to(run.taln().global_position) < by(KitStation.Rule.WARNING).sees


# --- his footing -----------------------------------------------------------------

func _on_landed_hard(at: Vector3, speed: float, _hits: int) -> void:
	_count_landing(at, speed)
	if not has_rule(KitStation.Rule.FOOTING) or at.y > 1.0 or is_quiet() or rule_waits():
		return
	if holes.size() >= MOST_HOLES:
		_close(holes[0])
	var hole := Hole.new()
	hole.at = Vector3(at.x, 0.0, at.z)
	# The floor's own color: it is none of theirs, and their marks look like this else.
	hole.ring = KitLook.ring(0.94, KitLook.PALETTE.color(&"bone"), 0.8)
	(hole.ring.material_override as ShaderMaterial).set_shader_parameter("broken", 0.0)
	(hole.ring.material_override as ShaderMaterial).set_shader_parameter("dark", Color(KitLook.PALETTE.color(&"sky"), 1.0))
	# Its own mesh reaches to the middle, so all of it can be dark.
	hole.ring.mesh = KitLook.ring_mesh(0.0)
	run.fx.add_child(hole.ring)
	hole.ring.global_position = hole.at + Vector3.UP * 0.05
	hole.ring.scale = Vector3(1.0, 0.0, 1.0) * by(KitStation.Rule.FOOTING).hole_radius + Vector3.UP
	holes.append(hole)


## Nothing breaks under him any more, and he comes up out of what did (P2-137): on the
## whole way he lay under the map at its end until he pressed for it.
func mend_ground() -> void:
	for hole: Hole in holes.duplicate():
		_close(hole)
	if _fallen_left > 0.0 and not run.hands.held(&"under"):
		run.hands.come_up()
	_fallen_left = -1.0


func _close(hole: Hole) -> void:
	hole.ring.queue_free()
	holes.erase(hole)


func _tick_holes(delta: float) -> void:
	var body: KitTaln = run.taln()
	var from: KitStation = by(KitStation.Rule.FOOTING)
	if _fallen_left > 0.0:
		_fallen_left -= delta
		if body.state != KitTaln.State.UNDER:
			_fallen_left = -1.0
		elif _fallen_left <= 0.0 and not run.hands.held(&"under"):
			run.hands.come_up()
	for hole: Hole in holes.duplicate():
		hole.since += delta
		var left: float = from.hole_seconds - hole.since
		(hole.ring.material_override as ShaderMaterial).set_shader_parameter("left", clampf(left, 0.0, 1.0))
		(hole.ring.material_override as ShaderMaterial).set_shader_parameter("broken", hole.since / from.hole_grace)
		if left <= 0.0:
			_close(hole)
		elif hole.since > from.hole_grace and body.state == KitTaln.State.GROUND and body.global_position.y < 1.0 \
				and Vector2(body.global_position.x - hole.at.x, body.global_position.z - hole.at.z).length() < from.hole_radius * 0.8:
			_close(hole)
			_fall(body)


## How much of the time is left that the ground keeps him, 0 to 1.
func fallen_share() -> float:
	return clampf(_fallen_left / maxf(by(KitStation.Rule.FOOTING).fall_seconds, 0.01), 0.0, 1.0) if _fallen_left > 0.0 else 0.0


func _fall(body: KitTaln) -> void:
	var at: Vector3 = body.global_position
	body.health.damage(by(KitStation.Rule.FOOTING).fall_damage, Damage.Type.KINETIC)
	if body.state != KitTaln.State.GROUND:
		return
	body.under_left = 0.0
	run.hands.go_under(false)
	_fallen_left = by(KitStation.Rule.FOOTING).fall_seconds
	run.say(KitText.FELL_THROUGH)
	run.shake(0.4)
	fell_through.emit(at)


# --- his certainty ---------------------------------------------------------------

## The type of the next one of a wave: some of them look the same and aren't there.
func one_of(type: SwarmType) -> SwarmType:
	if not has_rule(KitStation.Rule.CERTAINTY):
		return type
	_ghost_share += by(KitStation.Rule.CERTAINTY).ghosts
	if _ghost_share < 1.0:
		return type
	_ghost_share -= 1.0
	if not _ghost_types.has(type.id):
		var ghost: SwarmType = type.duplicate()
		ghost.id = NOT_THERE
		ghost.hp = 1.0
		ghost.contact_damage = 0.0
		ghost.structure_damage_mult = 0.0
		ghost.throw_range = 0.0
		ghost.investiture_drop = 0.0
		_ghost_types[type.id] = ghost
	return _ghost_types[type.id]


## Whoever isn't there doesn't stay once the Fortress is down.
func _send_ghosts_off() -> void:
	if not has_rule(KitStation.Rule.CERTAINTY):
		return
	var swarm: SwarmServer = run.swarm()
	for slot: int in run.everyone():
		if swarm.get_enemy_type(slot).id == NOT_THERE:
			swarm.set_enemy_lifetime(slot, 0.001)


# --- his company -----------------------------------------------------------------

## How long whoever he calls stands.
func unit_seconds() -> float:
	return by(KitStation.Rule.COMPANY).unit_seconds if has_rule(KitStation.Rule.COMPANY) else INF


func unit_cost(cost: float) -> float:
	return cost * by(KitStation.Rule.COMPANY).unit_cost if has_rule(KitStation.Rule.COMPANY) else cost


# --- the names of things ---------------------------------------------------------

## Another kit comes into his hand by itself, once he stands and holds nothing.
func _tick_names(delta: float) -> void:
	kit_left -= delta
	if next_kit == null and kit_left <= by(KitStation.Rule.NAMES).kit_warning:
		var others: Array[Kit] = run.owned_kits().filter(func(kit: Kit) -> bool: return kit != run.hand)
		if not others.is_empty():
			next_kit = others[run.rng.randi() % others.size()]
	if kit_left > 0.0 or next_kit == null:
		return
	var body: KitTaln = run.taln()
	if (body.state != KitTaln.State.GROUND or run.hands.holds_any()) and kit_left > -CHANGE_PATIENCE:
		return
	run.hands.take(next_kit, false)
	next_kit = null
	kit_left = by(KitStation.Rule.NAMES).kit_seconds
