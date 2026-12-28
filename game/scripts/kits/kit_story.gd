class_name KitStory
extends Node
## Taln's story on the four-kit run (P2-51, spec v1.66): one station a run.
## It knows which station this run is, which ones are open and what he has from
## those he Held, and it does what is different there. The run makes it itself,
## so it is in no scene. Without a station (free play) it does nothing.
##
## What he has Held and the count of his runs are kept in MetaState.

## Somebody says something: &"taln" or &"toauma".
signal spoke(who: StringName, text: String)
## He fell through where he had come down.
signal fell_through(at: Vector3)

const MOST_HOLES := 12

## Where he came down on a station that takes no weight twice.
class Hole:
	var at: Vector3
	var since: float = 0.0
	var ring: MeshInstance3D

## The station the next scene begins with; the menu there takes it.
static var chosen: StringName = &""

var tuning: KitStoryTuning = preload("res://data/tuning/kits/kit_story_tuning.tres")
var run: KitRun
## This run's station, or null in free play.
var station: KitStation
var holes: Array[Hole] = []
## Where the last wave came from, on a station with places of its own.
var wave_place: int = -1

var _due: Array[Dictionary] = []
var _fallen_left: float = -1.0


func set_up(of: KitRun) -> void:
	run = of
	run.landed_hard.connect(_on_landed_hard)
	run.outpost_fell.connect(_on_outpost_fell)
	run.ended.connect(_on_ended)


# --- what is open, and what he has ------------------------------------------------

func is_held(id: StringName) -> bool:
	return Meta.state().stations_held.has(id)


## Stations he can go to now, in their order.
func open_stations() -> Array[KitStation]:
	return tuning.stations.filter(func(one: KitStation) -> bool:
		return not is_held(one.id) and one.after.all(is_held))


## The stations he has Held, in their order.
func held_stations() -> Array[KitStation]:
	return tuning.stations.filter(func(one: KitStation) -> bool: return is_held(one.id))


## Kits he has from before, without the one he comes to here.
func kits_from_before() -> Array[StringName]:
	var out: Array[StringName] = []
	for one in held_stations():
		if station == null or one.kit != station.kit:
			out.append(one.kit)
	return out


## How many of a kit's abilities he can have in this run.
func abilities_of(kit: Kit) -> int:
	for one in tuning.stations:
		if one.kit == kit.id:
			return mini(one.abilities, kit.order.size())
	return kit.order.size()


func is_on() -> bool:
	return station != null


func has_rule(rule: KitStation.Rule) -> bool:
	return station != null and station.rule == rule


# --- a run -----------------------------------------------------------------------

## Begins a run at this station.
func begin(at: KitStation) -> void:
	reset()
	station = at
	run.begin(at.kit)
	_say_soon(&"taln", KitText.STATIONS[at.id].taln, tuning.begin_after)


func reset() -> void:
	station = null
	wave_place = -1
	_fallen_left = -1.0
	_due.clear()
	for hole in holes:
		hole.ring.queue_free()
	holes.clear()


func tick(delta: float) -> void:
	if station == null:
		return
	for i in range(_due.size() - 1, -1, -1):
		_due[i].left -= delta
		if _due[i].left <= 0.0:
			var line: Dictionary = _due.pop_at(i)
			spoke.emit(line.who, line.text)
	_tick_holes(delta)


func _say_soon(who: StringName, text: String, after: float) -> void:
	_due.append({"who": who, "text": text, "left": after})


## With the Fortress down he has his other kits back, and all they could do.
func _on_outpost_fell(_stone: KitFoeStone) -> void:
	if station == null:
		return
	_say_soon(&"toauma", KitText.STATIONS[station.id].toauma, tuning.fortress_after)
	run.progress.give_back(kits_from_before())


func _on_ended(outcome: Cycle.Outcome) -> void:
	if station:
		Meta.state().mark_station(station.id, outcome == Cycle.Outcome.HELD)


# --- where waves come from -------------------------------------------------------

## The next wave's place, where the station has places of its own.
func pick_wave_place() -> void:
	if not has_rule(KitStation.Rule.WARNING):
		return
	var next: int = run.rng.randi() % maxi(station.wave_places.size() - (1 if wave_place >= 0 else 0), 1)
	wave_place = next + 1 if wave_place >= 0 and next >= wave_place else next


## Whether his map shows somebody who stands here.
func shows(at: Vector3) -> bool:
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
