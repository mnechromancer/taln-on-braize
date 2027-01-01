class_name KitTurns
extends Node3D
## The rings of stone round the Well on a four-kit map that has some
## (KitMapLayout.rings, P2-142, spec v2.56). With the waves a ring goes on by so
## many places, and the ways through it go with it: they shake first, teeth on
## the ground say what will be shut, and whoever stands there when it goes is
## caught by the end of a stone. Each is turned by the Fortress on one road: once
## that is down it is his, and goes on when enough of theirs are in a gap. The
## Thunderclast goes straight through. The run makes it itself, so it is in no scene.

signal started(ring: Ring)
signal turned(ring: Ring)
## So many of theirs were in the way.
signal caught(ring: Ring, many: int)
## Its Fortress is down.
signal taken(ring: Ring)
signal broken(ring: Ring, at: Vector3)

## Only the ground's own rays find what stands for a place: nobody runs into it.
const FOR_THE_GROUND := 1 << 19
## Steeper than anybody walks on, so all of the place counts as shut.
const ROOF := 1.6
## So many of a road's places change with the rings: before a way through and
## behind it, and round to the next one or to the Fortress.
const A_RING := 5
## Before a way through and behind it (m).
const BEFORE := 8.0
## How often one that is his looks for them in its gaps (s).
const LOOKS := 0.2
const BEHIND := 6.0


class Ring:
	var def: KitRing
	var node: Node3D
	var look: ShaderMaterial
	## By number. Null: there is none, or it is broken.
	var stones: Array[KitRingStone] = []
	## What stands for each place while the ground is looked at.
	var stops: Array[CollisionShape3D] = []
	var marks: Array[MeshInstance3D] = []
	## So many places it has gone on: stone i is in place i + at.
	var at: int = 0
	## Seconds until it begins to shake, or -1.
	var waits: float = -1.0
	## Seconds until it goes, or -1.
	var left: float = -1.0
	## Seconds it has been going, how many places it goes this time, and how many of them it has.
	var going: float = -1.0
	var steps: int = 0
	var done: int = 0
	## The places a stone comes into this time, and whether he has been told so.
	var comes: Array[int] = []
	var told: bool = false
	## Its Fortress is down: it goes when that is good for him.
	var his: bool = false
	## Seconds until it may go again for him.
	var rests: float = 0.0
	## Whoever has been caught this time.
	var met: Dictionary[int, bool] = {}


	func is_going() -> bool:
		return going >= 0.0


	## The place a stone is in, or goes to while the ring goes.
	func place_of(number: int, more: int = 0) -> int:
		return posmod(number + at + more, def.places)


	func stone_in(place: int) -> KitRingStone:
		return stones[posmod(place - at, def.places)]


	func is_open(place: int) -> bool:
		return stone_in(place) == null


	func open_places() -> Array[int]:
		var out: Array[int] = []
		for place in def.places:
			if is_open(place):
				out.append(place)
		return out


	## The ways through that a stone goes into if it goes on by one.
	func shut_next(more: int = 0) -> Array[int]:
		var out: Array[int] = []
		for number in stones.size():
			if stones[number] and stones[posmod(number + def.way, def.places)] == null:
				out.append(place_of(number, more + def.way))
		return out


static var tuning: KitTurnsTuning = preload("res://data/tuning/kits/kit_turns_tuning.tres")

var run: KitRun
var rings: Array[Ring] = []
## Counts up whenever a way through is another one, for whoever keeps a map of his own.
var changes: int = 0

var _ground: StationGround
## What of the ground has to be looked at again, one piece a step.
var _again: Array[Rect2] = []
## Broken ones as they lie, and for how long.
var _fallen: Array[Dictionary] = []


func _init(of: KitRun) -> void:
	run = of
	name = "KitTurns"


func _ready() -> void:
	_ground = run.get_node(^"StationGround")
	for def in run.layout.rings:
		var ring := Ring.new()
		ring.def = def
		ring.node = Node3D.new()
		ring.node.position = KitMapLayout.on_ground(run.layout.well)
		add_child(ring.node)
		ring.look = KitDress.stone_material()
		ring.look.set_shader_parameter("veins", tuning.veins)
		ring.look.set_shader_parameter("vein", KitLook.foe_light())
		var body := StaticBody3D.new()
		body.collision_layer = FOR_THE_GROUND
		body.collision_mask = 0
		body.position = ring.node.position
		add_child(body)
		for place in def.places:
			var stop := CollisionShape3D.new()
			stop.shape = _roofed(def)
			stop.transform = _there(def, place)
			stop.disabled = true
			body.add_child(stop)
			ring.stops.append(stop)
			ring.stones.append(null)
		rings.append(ring)
	run.wave_sent.connect(_on_wave_sent)
	for stone in run.outposts:
		stone.fell.connect(_on_fortress_fell)


## From the Well's foot: a place, turned so that x goes along it as a clock goes.
static func _there(def: KitRing, place: float) -> Transform3D:
	var bearing: float = def.bearing(place)
	var out: Vector2 = KitRing.out(bearing) * def.radius
	return Transform3D(Basis(Vector3.UP, -bearing), Vector3(out.x, 0.0, out.y))


static func _roofed(def: KitRing) -> ConvexPolygonShape3D:
	var shape := ConvexPolygonShape3D.new()
	var points: PackedVector3Array = []
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			points.append(Vector3(x * def.long(), 0.0, z * def.thick))
			points.append(Vector3(x * def.long(), def.high, z * def.thick))
		points.append(Vector3(x * def.long(), def.high + def.thick * 0.5 * ROOF, 0.0))
	shape.points = points
	return shape


## Back to a run's start, every stone in its place.
func reset() -> void:
	for one in _fallen:
		(one.node as Node3D).queue_free()
	_fallen.clear()
	for ring in rings:
		ring.at = 0
		ring.waits = -1.0
		ring.left = -1.0
		ring.going = -1.0
		ring.his = false
		ring.look.set_shader_parameter("vein", KitLook.foe_light())
		ring.met.clear()
		ring.comes.clear()
		ring.told = false
		_hide_marks(ring)
		_fill(ring)
		_turn_to(ring, 0.0)
		_look_again(ring)


func tick(delta: float) -> void:
	for ring in rings:
		if ring.waits >= 0.0:
			ring.waits -= delta
			if ring.waits < 0.0:
				warn(ring)
		elif ring.left >= 0.0:
			ring.left -= delta
			_shake(ring)
			if ring.left < 0.0:
				_set_off(ring)
		elif ring.is_going():
			_go(ring, delta)
		elif ring.his:
			_go_for_him(ring, delta)
		_tell_him(ring)
		_light(ring, delta)
	if not _again.is_empty() and not _ground.is_physics_processing():
		_ground.rebuild_region(_again.pop_front())
	for one in _fallen:
		one.clock += delta
		var pieces: KitFallen = one.node
		if one.clock < tuning.falls:
			pieces.show_falling(one.clock / tuning.falls)
		else:
			pieces.show_lying(one.clock - tuning.falls)


# --- going on ------------------------------------------------------------------------

func _on_wave_sent(index: int) -> void:
	for ring in rings:
		if not ring.his and not ring.is_going() and ring.left < 0.0 and index >= ring.def.from_wave \
				and (index - ring.def.from_wave) % ring.def.waves == 0:
			ring.waits = ring.def.after


## It goes in a moment.
func warn(ring: Ring) -> void:
	ring.waits = -1.0
	ring.left = tuning.his_warns if ring.his else tuning.warns
	ring.steps = 1 if ring.his else ring.def.steps
	_hide_marks(ring)
	ring.comes.clear()
	ring.told = false
	for step in ring.steps:
		for place in ring.shut_next(step * ring.def.way):
			ring.comes.append(place)
			var mark: MeshInstance3D = _mark(KitLook.PALETTE.color(&"honor") if ring.his else KitLook.foe_light())
			var out: Vector2 = KitRing.out(ring.def.bearing(place)) * ring.def.radius
			mark.position = ring.node.position + Vector3(out.x, 0.05, out.y)
			ring.marks.append(mark)
	started.emit(ring)
	if not ring.his:
		run.sounds.play(&"ring_shakes", _nearest_to_him(ring))


## It is his: it goes when enough of theirs are in its gaps and he is in none.
func _go_for_him(ring: Ring, delta: float) -> void:
	ring.rests -= delta
	if ring.rests > 0.0:
		return
	ring.rests = LOOKS
	var many: int = 0
	var swarm: SwarmServer = run.swarm()
	for place in ring.shut_next():
		var gap: Transform3D = ring.stops[place].global_transform
		var half := Vector2(ring.def.long() * 0.5, ring.def.thick * 0.5 + 1.0)
		for slot: int in swarm.indices_in_radius(gap.origin, half.length()):
			var own: Vector3 = gap.affine_inverse() * swarm.get_enemy_position(slot)
			many += int(absf(own.x) < half.x and absf(own.z) < half.y and swarm.get_enemy_type(slot).id != KitStory.NOT_THERE)
		if _has_him(ring, place):
			return
	if many >= tuning.his_many:
		ring.rests = tuning.his_rest
		warn(ring)


## He stands in this place of the ring, or right before it.
func _has_him(ring: Ring, place: int) -> bool:
	var own: Vector3 = ring.stops[place].global_transform.affine_inverse() * run.taln().global_position
	return absf(own.x) < ring.def.long() * 0.5 + 1.0 and absf(own.z) < ring.def.thick * 0.5 + 2.0 and own.y < ring.def.high and run.taln().in_reach()


## He is told while he stands where a stone comes in, once each time it goes.
func _tell_him(ring: Ring) -> void:
	var is_in: bool = (ring.left >= 0.0 or ring.is_going()) and ring.comes.any(func(place: int) -> bool: return _has_him(ring, place))
	if is_in and not ring.told and ring.left >= 0.0:
		ring.told = true
		run.warn(KitText.RING_COMES)
	elif not is_in and ring.told:
		ring.told = false
		ring.comes.clear()
		run.settle(KitText.RING_COMES)


func _mark(color: Color) -> MeshInstance3D:
	var mark: MeshInstance3D = KitLook.ring(0.9, color, 0.9)
	(mark.material_override as ShaderMaterial).set_shader_parameter("teeth", 0.4)
	mark.scale = Vector3(5.0, 1.0, 5.0)
	add_child(mark)
	return mark


func _hide_marks(ring: Ring) -> void:
	for mark in ring.marks:
		mark.queue_free()
	ring.marks.clear()


func _set_off(ring: Ring) -> void:
	ring.left = -1.0
	ring.going = 0.0
	ring.done = 0
	ring.met.clear()
	run.sounds.play(&"ring_goes", _nearest_to_him(ring))
	run.shake(clampf(0.5 - _nearest_to_him(ring).distance_to(run.taln().global_position) / 60.0, 0.0, 0.4))


func _go(ring: Ring, delta: float) -> void:
	var before: float = _gone(ring)
	ring.going += delta
	var now: float = _gone(ring)
	while ring.done < floori(now + 0.0001):
		# Until now they came through, and into the end of a stone.
		ring.at += ring.def.way
		ring.done += 1
		_look_again(ring)
	_turn_to(ring, now - ring.done)
	_take_along(ring, (now - before) * ring.def.way)
	if ring.done >= ring.steps:
		_stop(ring)


## So many places since it set off: slowly at first, and at the end.
func _gone(ring: Ring) -> float:
	return smoothstep(0.0, 1.0, ring.going / (tuning.seconds * ring.steps)) * ring.steps


func _stop(ring: Ring) -> void:
	ring.going = -1.0
	_turn_to(ring, 0.0)
	_hide_marks(ring)
	var many: int = ring.met.values().count(true)
	if many > 0:
		caught.emit(ring, many)
	turned.emit(ring)


## share: how far it is from one place to the next.
func _turn_to(ring: Ring, share: float) -> void:
	ring.node.rotation.y = -ring.def.bearing(posmod(ring.at, ring.def.places) + share * ring.def.way)


func _shake(ring: Ring) -> void:
	var much: float = tuning.trembles / ring.def.radius * (1.0 - ring.left / maxf(tuning.warns, 0.01))
	ring.node.rotation.y = -ring.def.bearing(posmod(ring.at, ring.def.places)) + sin(ring.left * 61.0) * much


func _light(ring: Ring, delta: float) -> void:
	var to: float = tuning.glow_going if ring.left >= 0.0 or ring.is_going() else tuning.glow_his if ring.his else tuning.glow
	var now: float = ring.look.get_shader_parameter("vein_lit") if ring.look.get_shader_parameter("vein_lit") != null else tuning.glow
	if now != to:
		ring.look.set_shader_parameter("vein_lit", move_toward(now, to, delta * 2.0))


## Its Fortress is down. It finishes what it has begun.
func _on_fortress_fell(stone: KitFoeStone) -> void:
	for ring in rings:
		if ring.def.road == stone.road and not ring.his:
			ring.his = true
			ring.rests = tuning.his_first
			ring.look.set_shader_parameter("vein", KitLook.PALETTE.color(&"honor"))
			ring.waits = -1.0
			if ring.left >= 0.0:
				ring.left = -1.0
				_hide_marks(ring)
				_turn_to(ring, 0.0)
			taken.emit(ring)


## Its Fortress stands again (KitOnward): the ring is theirs, and whole.
func give_back(stone: KitFoeStone) -> void:
	for ring in rings:
		if ring.def.road != stone.road:
			continue
		ring.his = false
		ring.told = false
		ring.waits = -1.0
		ring.look.set_shader_parameter("vein", KitLook.foe_light())
		if _fill(ring):
			_look_again(ring)


## Every stone that was broken stands again. True if there was one.
func _fill(ring: Ring) -> bool:
	var some: bool = false
	for number in ring.def.places:
		if number in ring.def.open or ring.stones[number] != null:
			continue
		var stone := KitRingStone.new(ring.def, number, ring.look)
		stone.transform = _there(ring.def, number)
		ring.node.add_child(stone)
		ring.stones[number] = stone
		some = true
	return some


# --- whoever is in the way -------------------------------------------------------------

## by: how many places it has gone on just now.
func _take_along(ring: Ring, by: float) -> void:
	var ends: Array[KitRingStone] = []
	for number in ring.stones.size():
		var stone: KitRingStone = ring.stones[number]
		if stone and ring.stones[posmod(number + ring.def.way, ring.def.places)] == null:
			ends.append(stone)
	for stone in ends:
		_catch(ring, stone)
	_carry_him(ring, by, ends)


## The way that stone goes, and the way in from it.
func _along(ring: Ring, stone: KitRingStone) -> Vector3:
	return stone.global_basis.x * ring.def.way


func _catch(ring: Ring, stone: KitRingStone) -> void:
	var middle: Vector3 = stone.global_position
	var reach: float = stone.size.length() * 0.5 + 1.0
	var along: Vector3 = _along(ring, stone)
	var swarm: SwarmServer = run.swarm()
	swarm.set_striker(0)
	for slot: int in swarm.indices_in_radius(middle, reach):
		var there: Vector3 = swarm.get_enemy_position(slot)
		if there.y > stone.height or not stone.inside(there, 0.3):
			continue
		var key: int = swarm.get_enemy_serial(slot)
		if not ring.met.has(key):
			swarm.lift_enemy(slot, tuning.lift)
			# Whoever wasn't there is caught by nothing.
			var is_there: bool = swarm.get_enemy_type(slot).id != KitStory.NOT_THERE
			ring.met[key] = is_there
			if is_there and ring.met.size() == 1:
				run.sounds.play(&"ring_caught", there)
			if is_there and swarm.strike(slot, tuning.crush, Damage.Type.KINETIC, along * tuning.push):
				continue
		swarm.move_enemy(slot, _out_of(stone, there, 0.6))
	for unit in run.units_near(middle, reach):
		if stone.inside(unit.global_position, unit.body_radius):
			unit.global_position += _out_of(stone, unit.global_position, unit.body_radius + 0.3)
	for block in run.blocks_near(middle, reach):
		if stone.inside(block.global_position, 0.4):
			block.take_damage(9999.0)
	for tower in run.towers_near(middle, reach):
		if stone.inside(tower.global_position, 0.4):
			tower.take_damage(9999.0)


## The shortest way out of it, to the Well's side or the other.
func _out_of(stone: KitRingStone, at: Vector3, room: float) -> Vector3:
	var own: float = stone.to_local(at).z
	var side: float = 1.0 if own >= 0.0 else -1.0
	return stone.global_basis.z * (side * (stone.size.z * 0.5 + room) - own)


## On top of it he goes round with it. Before its end he is thrown ahead of it,
## beside it he gives way.
func _carry_him(ring: Ring, by: float, ends: Array[KitRingStone]) -> void:
	var him: KitTaln = run.taln()
	if not him.in_reach():
		return
	var at: Vector3 = him.global_position
	var from: Vector3 = at - ring.node.global_position
	if not ring.def.covers(Vector2(from.x, from.z).length(), 1.0) or at.y > ring.def.high + 0.6:
		return
	for stone in ring.stones:
		if stone == null or not stone.inside(at, 0.5):
			continue
		if at.y > ring.def.high - 0.3:
			if him.state == KitTaln.State.GROUND:
				var turn: float = -ring.def.bearing(by)
				him.global_position = ring.node.global_position + from.rotated(Vector3.UP, turn)
			return
		if stone in ends and stone.to_local(at).x * ring.def.way > stone.size.x * 0.5 - 1.5:
			var inward: Vector3 = Vector3(-from.x, 0.0, -from.z).normalized()
			him.global_position = Vector3(at.x, at.y, at.z) + _along(ring, stone) * 0.6
			him.launch(_along(ring, stone) * tuning.throws * 0.6 + inward * tuning.throws + Vector3.UP * tuning.throws_up)
		else:
			him.global_position += _out_of(stone, at, 0.5)
		return


# --- a stone that is broken --------------------------------------------------------------

## The Thunderclast is here, this wide, and goes this way: whatever stands there
## comes down. How many did.
func go_through(at: Vector3, wide: float, toward: Vector3) -> int:
	var many: int = 0
	for ring in rings:
		for number in ring.stones.size():
			var stone: KitRingStone = ring.stones[number]
			if stone and stone.inside(at, wide):
				_break(ring, number, toward)
				many += 1
	return many


func _break(ring: Ring, number: int, toward: Vector3) -> void:
	var stone: KitRingStone = ring.stones[number]
	var there: Transform3D = stone.global_transform
	ring.stones[number] = null
	# It goes over to one side or the other, not along itself.
	var over: Vector3 = there.basis.z * (1.0 if toward.dot(there.basis.z) >= 0.0 else -1.0)
	var columns: Array[KitDress.Column] = []
	for i in 9:
		var foot: Vector3 = there * Vector3(((i + 0.5) / 9.0 - 0.5) * stone.size.x, 0.0, 0.0)
		columns.append(KitDress.Column.new(foot, stone.size.x / 17.0, stone.height, i * 0.7, Vector2.ZERO, 0.86 + 0.03 * (i * 4 % 9)))
	var pieces := KitFallen.new(columns, there.origin, over, 0.0, ring.look, run.rng)
	add_child(pieces)
	_fallen.append({"node": pieces, "clock": 0.0})
	stone.queue_free()
	_look_again(ring)
	run.fx.puff(there.origin + Vector3.UP * 1.5, 40, KitLook.PALETTE.color(&"bone"), 10.0, 0.4, 1.0)
	run.sounds.play(&"ninth", there.origin)
	run.shake(clampf(0.8 - there.origin.distance_to(run.taln().global_position) / 60.0, 0.0, 0.6))
	broken.emit(ring, there.origin)


# --- the ground and the roads -------------------------------------------------------------

## Which of its places are shut now, for the swarm and for whoever walks a road.
func _look_again(ring: Ring) -> void:
	for place in ring.def.places:
		_shut(ring, place, not ring.is_open(place))
	changes += 1
	_lead_the_roads()


func _shut(ring: Ring, place: int, on: bool) -> void:
	var stop: CollisionShape3D = ring.stops[place]
	if stop.disabled != on:
		return
	stop.disabled = not on
	var middle: Vector3 = stop.global_position - _ground.global_position
	var half: float = ring.def.long() * 0.5
	var bearing: float = ring.def.bearing(place)
	var wide := Vector2(absf(cos(bearing)) * half + absf(sin(bearing)) * ring.def.thick * 0.5, absf(sin(bearing)) * half + absf(cos(bearing)) * ring.def.thick * 0.5)
	_again.append(Rect2(Vector2(middle.x, middle.z) - wide, wide * 2.0).grow(0.5))


## Whoever walks a road goes in by the ways that are open now.
func _lead_the_roads() -> void:
	for road in run.layout.roads:
		var ways: Array[float] = []
		var from: float = bearing_of(run.layout.well, road.outpost)
		for i in range(rings.size() - 1, -1, -1):
			from = nearest_way(rings[i], from)
			ways.push_front(from)
		var points: PackedVector2Array = way_in(run.layout, ways, road.outpost)
		for i in points.size():
			road.points[i] = points[i]
	for unit in run.units():
		if unit.on_road:
			unit.leg = _leg_from(run.layout.roads[unit.road], unit.global_position, unit.leg)


static func bearing_of(well: Vector2, at: Vector2) -> float:
	return atan2(at.x - well.x, well.y - at.y)


## The bearing of the way through it that is nearest to this one.
func nearest_way(ring: Ring, bearing: float) -> float:
	var best: float = INF
	var out: float = bearing
	for place in ring.open_places():
		var one: float = ring.def.bearing(place)
		var off: float = absf(angle_difference(bearing, one))
		if off < best:
			best = off
			out = one
	return out


## From the Well out through a way in each ring (bearings, the innermost first)
## to a Fortress: always as many places, A_RING for each ring.
static func way_in(layout: KitMapLayout, ways: Array[float], outpost: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in layout.rings.size():
		var def: KitRing = layout.rings[i]
		var last: bool = i == layout.rings.size() - 1
		var next: float = bearing_of(layout.well, outpost) if last else ways[i + 1]
		out.append(layout.well + KitRing.out(ways[i]) * (def.radius - BEFORE))
		out.append(layout.well + KitRing.out(ways[i]) * (def.radius + BEHIND))
		for k in 3:
			out.append(layout.well + KitRing.out(ways[i] + angle_difference(ways[i], next) * (k + 1.0) / (3.0 if last else 4.0)) * (def.radius + BEHIND + 3.0))
	return out


## Where on its road somebody goes on from: the nearest place on his side of the rings.
func _leg_from(road: KitRoad, at: Vector3, leg: int) -> int:
	var well: Vector2 = run.layout.well
	var here := Vector2(at.x, at.z)
	var off: float = here.distance_to(well)
	if leg >= rings.size() * A_RING:
		return leg
	var past: int = 0
	for ring in rings:
		past += int(off > ring.def.radius)
	if past == 0:
		return 0
	var best: int = (past - 1) * A_RING + 1
	for i in range(best, mini(past * A_RING, road.points.size() - 1) + 1):
		if here.distance_to(road.points[i]) < here.distance_to(road.points[best]):
			best = i
	return best


## The nearest place of it to where he is, for what he should hear.
func _nearest_to_him(ring: Ring) -> Vector3:
	var middle: Vector3 = ring.node.global_position
	var off: Vector3 = run.taln().global_position - middle
	off.y = 0.0
	return middle + (off.normalized() if off.length() > 0.5 else Vector3.FORWARD) * ring.def.radius + Vector3.UP
