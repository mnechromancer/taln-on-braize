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

const MOST_HOLES := 12
## The type of whoever isn't there. No kill, no light, no toll.
const NOT_THERE := &"not_there"
## A kit that should change waits this long for him to stand and let go.
const CHANGE_PATIENCE := 4.0

## Where he came down on a station that takes no weight twice.
class Hole:
	var at: Vector3
	var since: float = 0.0
	var ring: MeshInstance3D

## The station the next scene begins with; the menu there takes it.
static var chosen: StringName = &""
## Whether he only tries it: as if he had Held all before it, and nothing is kept.
static var chosen_to_try: bool = false

var tuning: KitStoryTuning = preload("res://data/tuning/kits/kit_story_tuning.tres")
var run: KitRun
## This run's station, or null in free play.
var station: KitStation
var is_trying: bool = false
var holes: Array[Hole] = []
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
	if is_trying and station:
		return tuning.stations.find(tuning.station(id)) < tuning.stations.find(station)
	return Meta.state().stations_held.has(id)


## Stations he can go to now, in their order.
func open_stations() -> Array[KitStation]:
	return tuning.stations.filter(func(one: KitStation) -> bool:
		return not is_held(one.id) and one.after.all(is_held))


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
	var given: Array[StringName] = []
	for one in tuning.stations:
		if one.kit == kit.id and (with_this if one == station else is_held(one.id)):
			given.append_array(one.gives)
	var out: Array[StringName] = []
	for ability in kit.order:
		if given.has(ability):
			out.append(ability)
	return out


func is_on() -> bool:
	return station != null


## Whether this run is one of the Desolations before Braize.
func is_past() -> bool:
	return station != null and tuning.past.has(station)


func has_rule(rule: KitStation.Rule) -> bool:
	return station != null and station.rule == rule


# --- a run -----------------------------------------------------------------------

## Begins a run at this station, or only tries it.
func begin(at: KitStation, only_try: bool = false) -> void:
	reset()
	station = at
	is_trying = only_try and not tuning.past.has(at)
	run.begin(at.kit if at.kit != &"" else &"meteor", at.kit == &"")
	# What he has given up, his kits hit harder for. Back then he had all of it.
	for kit in run.kits:
		kit.step = KitTalk.steps_of(kit.id) if not is_past() else 0
	if not at.gives.is_empty() and kits_held().has(at.kit):
		_gift_left = tuning.gift_after
	kit_left = at.kit_seconds
	if at.rule == KitStation.Rule.SIGHT:
		dark = KitDark.new(run)
		add_child(dark)
	past = KitPast.of_rule(run, at)
	if past:
		add_child(past)
		past.happened.connect(talk.there)
	if not at.watchers.is_empty():
		watchers = KitWatchers.new(run)
		add_child(watchers)
	talk.moment(StringName(at.id + ".begin"), tuning.begin_after)


func reset() -> void:
	station = null
	is_trying = false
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


func tick(delta: float) -> void:
	if station == null:
		return
	talk.tick(delta)
	if past:
		past.tick(delta)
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
	talk.moment(StringName(station.id + ".fortress"), tuning.fortress_after)
	var missing: Array[StringName] = kits_from_before().filter(func(id: StringName) -> bool: return not run.kit(id).owned)
	var left: int = run.outposts.filter(func(one: KitFoeStone) -> bool: return not one.is_down).size()
	run.progress.give_back(missing.slice(0, ceili(missing.size() / (left + 1.0))))
	_send_ghosts_off()


func _on_ended(outcome: Cycle.Outcome) -> void:
	if is_past():
		talk.stop()
		var number: float = past.number() if past else 0.0
		Meta.state().mark_past(station.id, outcome == Cycle.Outcome.HELD, number if number > 0.0 else Cycle.director().play_time, number > 0.0)
	elif is_trying:
		talk.stop()
	elif station:
		talk.stop()
		Meta.state().mark_station(station.id, outcome == Cycle.Outcome.HELD)


# --- where waves come from -------------------------------------------------------

## The next wave's place, where the station has places of its own.
func pick_wave_place() -> void:
	if not has_rule(KitStation.Rule.WARNING):
		return
	var next: int = run.rng.randi() % maxi(station.wave_places.size() - (1 if wave_place >= 0 else 0), 1)
	wave_place = next + 1 if wave_place >= 0 and next >= wave_place else next


## Whether anybody can say that the Well is in danger: not where nobody counts,
## not where nothing warns him, and not once they are all away.
func tells_of_well() -> bool:
	return not has_rule(KitStation.Rule.COUNT) and not has_rule(KitStation.Rule.WARNING) and (past == null or past.can_be_saved())


## Whether his map shows somebody who stands here.
func shows(at: Vector3) -> bool:
	if dark:
		return dark.sees(at)
	if not has_rule(KitStation.Rule.WARNING):
		return true
	return at.distance_to(run.taln().global_position) < station.sees


# --- his footing -----------------------------------------------------------------

func _on_landed_hard(at: Vector3, _speed: float, _hits: int) -> void:
	if not has_rule(KitStation.Rule.FOOTING) or at.y > 1.0:
		return
	if holes.size() >= MOST_HOLES:
		_close(holes[0])
	var hole := Hole.new()
	hole.at = Vector3(at.x, 0.0, at.z)
	hole.ring = KitLook.ring(0.9, KitLook.foe_light(), 0.8)
	(hole.ring.material_override as ShaderMaterial).set_shader_parameter("teeth", 0.3)
	(hole.ring.material_override as ShaderMaterial).set_shader_parameter("dark", Color(KitLook.PALETTE.color(&"void_dark"), 1.0))
	# Its own mesh reaches to the middle, so all of it can be dark.
	hole.ring.mesh = KitLook.ring_mesh(0.0)
	run.fx.add_child(hole.ring)
	hole.ring.global_position = hole.at + Vector3.UP * 0.05
	hole.ring.scale = Vector3(station.hole_radius, 1.0, station.hole_radius)
	holes.append(hole)


func _close(hole: Hole) -> void:
	hole.ring.queue_free()
	holes.erase(hole)


func _tick_holes(delta: float) -> void:
	var body: KitTaln = run.taln()
	if _fallen_left > 0.0:
		_fallen_left -= delta
		if body.state != KitTaln.State.UNDER:
			_fallen_left = -1.0
		elif _fallen_left <= 0.0 and not run.hands.held(&"under"):
			run.hands.come_up()
	for hole: Hole in holes.duplicate():
		hole.since += delta
		var left: float = station.hole_seconds - hole.since
		(hole.ring.material_override as ShaderMaterial).set_shader_parameter("left", clampf(left, 0.0, 1.0))
		if left <= 0.0:
			_close(hole)
		elif hole.since > station.hole_grace and body.state == KitTaln.State.GROUND and body.global_position.y < 1.0 \
				and Vector2(body.global_position.x - hole.at.x, body.global_position.z - hole.at.z).length() < station.hole_radius * 0.8:
			_close(hole)
			_fall(body)


func _fall(body: KitTaln) -> void:
	var at: Vector3 = body.global_position
	body.health.damage(station.fall_damage, Damage.Type.KINETIC)
	if body.state != KitTaln.State.GROUND:
		return
	body.under_left = 0.0
	run.hands.go_under(false)
	_fallen_left = station.fall_seconds
	run.say(KitText.FELL_THROUGH)
	run.shake(0.4)
	fell_through.emit(at)


# --- his certainty ---------------------------------------------------------------

## The type of the next one of a wave: some of them look the same and aren't there.
func one_of(type: SwarmType) -> SwarmType:
	if not has_rule(KitStation.Rule.CERTAINTY):
		return type
	_ghost_share += station.ghosts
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
	return station.unit_seconds if has_rule(KitStation.Rule.COMPANY) else INF


func unit_cost(cost: float) -> float:
	return cost * station.unit_cost if has_rule(KitStation.Rule.COMPANY) else cost


# --- the names of things ---------------------------------------------------------

## Another kit comes into his hand by itself, once he stands and holds nothing.
func _tick_names(delta: float) -> void:
	kit_left -= delta
	if next_kit == null and kit_left <= station.kit_warning:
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
	kit_left = station.kit_seconds
