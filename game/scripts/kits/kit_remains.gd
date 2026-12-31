class_name KitRemains
extends Node3D
## What he leaves on a map of Braize is there when he comes again (P2-94, spec
## v2.08), a kind for each kit: his walls, worn down (Earthshaper raises one
## again for less stone), his last Cairn (Meteor comes down on it), a few of his
## soldiers on one knee where he left them (they get up when the Summoner comes
## near), a bush where he last went down (it bursts among them for
## Plaguebringer), and the stones of the Thunderclasts he has broken. The run
## makes this node itself, so it is in no scene.
##
## By map (KitMapLayout.id) it is in MetaState.left_there. Never on Roshar, and
## a run that he only tries leaves nothing. With somebody else's kit in his hand
## all of it only stands there.

## Something he had left was of use: a wall raised, a Cairn burst, a soldier up.
signal used(what: StringName)

const WALL := &"wall"
const CAIRN := &"cairn"
const SOLDIER := &"soldier"
const BUSH := &"bush"
const HEAP := &"heap"
const KINDS: Array[StringName] = [WALL, CAIRN, SOLDIER, BUSH, HEAP]
## Whose each is.
const KIT_OF: Dictionary[StringName, StringName] = {WALL: &"earth", CAIRN: &"meteor", SOLDIER: &"summon", BUSH: &"plague", HEAP: &"earth"}
const MODELS: PackedScene = preload("res://art/models/kit_remains.glb")
## Which parts of each Thunderclast lie there: its part, where, and how it is
## turned (degrees). By KitLayout.clast.
const HEAPS: Dictionary[StringName, Array] = {
	&"": [[&"Head", Vector3(0.0, 0.7, 0.5), Vector3(-58, 20, 14)], [&"ForeL", Vector3(1.5, 0.5, -0.9), Vector3(78, 40, 10)],
			[&"HandR", Vector3(-1.5, 0.6, -0.6), Vector3(168, -30, 0)]],
	&"ram": [[&"Head", Vector3(0.0, 0.8, 0.4), Vector3(18, -24, 26)], [&"ShinFL", Vector3(1.6, 0.5, -0.6), Vector3(84, 30, 0)],
			[&"ThighBR", Vector3(-1.3, 0.4, -1.0), Vector3(70, -60, 20)]],
	&"hand": [[&"Tip0", Vector3(0.2, 0.3, 0.7), Vector3(-14, 0, 8)], [&"Tip3", Vector3(1.3, 0.0, -0.4), Vector3(22, 60, -16)],
			[&"Mid5", Vector3(-1.1, 0.5, -0.5), Vector3(80, 40, 0)], [&"Tip6", Vector3(-0.7, -0.4, 0.9), Vector3(-30, -50, 0)]],
}
## His soldiers on one knee, and the four-legged ones lying.
const KNEEL := {"thigh": Vector2(1.45, -0.15), "shin": Vector2(-1.5, -1.35), "arm": Vector2(0.5, 0.35), "fore": Vector2(0.5, 0.7), "head": 0.45, "lean": 0.12, "raised": -0.42}
const LIES := {"thigh": Vector2(1.2, 1.1), "shin": Vector2(-2.1, -2.1), "arm": Vector2(1.2, 1.3), "fore": Vector2(-0.4, -0.4), "head": 0.35, "lean": 0.0, "raised": -0.62}

static var tuning: KitRemainsTuning = preload("res://data/tuning/kits/kit_remains_tuning.tres")

## One thing he left.
class Thing:
	var what: StringName
	var at: Vector3
	## A wall's stones, and the way it faces across.
	var places: Array[Vector3] = []
	var facing: float = 0.0
	## A soldier's kind, or a Thunderclast's.
	var sort: StringName = &""
	## Which of its kind's bodies a soldier has: he is the same one when he gets up again.
	var body: int = 0
	var node: Node3D
	## Whether he has come near it, and whether they have said something about it.
	var is_met: bool = false
	var is_said: bool = false
	var waits: float = 0.0

var run: KitRun
## What is still there of what he left.
var things: Array[Thing] = []
## The same, as it is kept (MetaState.left_there).
var _cairn_at: Variant = null
var _down_at: Variant = null
var _fell: Array[Dictionary] = []
var _said: int = 0


func _init(of: KitRun) -> void:
	run = of
	name = "KitRemains"
	run.structures().raised.connect(func(one: Structure) -> void:
		if one is KitCairn and not (one as KitCairn).is_old:
			_cairn_at = one.global_position)
	run.structures().lost.connect(_on_lost)
	run.taln().went_down.connect(func() -> void: _down_at = run.taln().global_position)


## Whether anything stays on this map, in this run.
func is_here() -> bool:
	return tuning.on and run.layout.goal == KitMapLayout.Goal.WELL and not run.story.is_past() and not run.practice.on and run.cycle == null


func of_kind(what: StringName) -> Array[Thing]:
	return things.filter(func(one: Thing) -> bool: return one.what == what)


# --- the beginning of a run ------------------------------------------------------

func lay_out() -> void:
	for one in things:
		if is_instance_valid(one.node):
			one.node.queue_free()
	things.clear()
	_cairn_at = null
	_down_at = null
	_fell.clear()
	_said = 0
	if not is_here():
		return
	var there: Dictionary = Meta.state().left_there.get(run.layout.id, {})
	for wall: Dictionary in there.get("walls", []):
		var one := Thing.new()
		one.what = WALL
		one.facing = wall.face
		for place: Array in wall.at:
			var at: Vector3 = _place(place)
			if _is_free(at, 0.5):
				one.places.append(at)
		if one.places.size() > 1:
			one.at = one.places[one.places.size() / 2]
			_show_wall(one)
			things.append(one)
	for soldier: Dictionary in there.get("soldiers", []):
		_lay(SOLDIER, soldier.at, 0.4, StringName(soldier.sort), float(soldier.get("face", 0.0)), int(soldier.get("body", 0)))
	if there.has("cairn"):
		_lay(CAIRN, there.cairn, 0.7)
	if there.has("bush"):
		_lay(BUSH, there.bush, 0.4)
	for heap: Dictionary in there.get("heaps", []):
		_lay(HEAP, heap.at, 1.0, StringName(heap.clast), float(heap.face))


func _lay(what: StringName, place: Array, room: float, sort: StringName = &"", facing: float = 0.0, body: int = 0) -> void:
	var one := Thing.new()
	one.what = what
	one.at = _place(place)
	one.sort = sort
	one.facing = facing
	one.body = body
	if not _is_free(one.at, room):
		return
	match what:
		CAIRN:
			var cairn := KitCairn.new()
			cairn.run = run
			cairn.is_old = true
			cairn.lifetime_left = INF
			cairn.rotation.y = one.at.x
			one.node = run.structures().add(cairn, one.at, 0)
		BUSH:
			var bush := KitBush.new()
			bush.plague = run.plague()
			one.node = run.structures().add(bush, one.at, 0)
		SOLDIER:
			if not run.summon().UNITS.has(sort):
				return
			_show_soldier(one)
		HEAP:
			var heap := KitHeap.new()
			heap.clast = sort
			heap.rotation.y = facing
			one.node = run.structures().add(heap, one.at, 0)
	things.append(one)


static func _place(from: Array) -> Vector3:
	return Vector3(float(from[0]), 0.0, float(from[1]))


## A map can have changed since.
func _is_free(at: Vector3, room: float) -> bool:
	var home: Vector3 = run.taln().home
	return run.on_map(at, 0.5) and not run.is_stone_at(at, room) and not run.layout.on_ring(Vector2(at.x, at.z), room) and Vector2(at.x - home.x, at.z - home.z).length() > tuning.off_start


func _show_wall(one: Thing) -> void:
	one.node = Node3D.new()
	add_child(one.node)
	var earth: Color = KitLook.kit_color(&"earth")
	for i in one.places.size():
		var stump: MeshInstance3D = piece(StringName("Stump%d" % (posmod(roundi(one.places[i].x * 7.0 + one.places[i].z * 13.0), 4) + 1)), earth)
		one.node.add_child(stump)
		stump.global_position = one.places[i]
		stump.rotation.y = one.facing + (PI if i % 2 else 0.0)


## A piece of the model in its stone, or in this kit's.
static func piece(called: StringName, tint: Color = Color.TRANSPARENT) -> MeshInstance3D:
	var model: Node3D = MODELS.instantiate()
	var from := model.find_child(called, true, false) as MeshInstance3D
	var out := MeshInstance3D.new()
	out.mesh = from.mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.free()
	var bone: Color = KitLook.PALETTE.color(&"bone")
	var look: ShaderMaterial = KitLook.stone(bone if tint.a <= 0.0 else tint, bone, 0.3)
	look.set_shader_parameter("toned", true)
	out.material_override = look
	return out


func _show_soldier(one: Thing) -> void:
	var card: FigureCard = run.figures.card_for(one.sort, one.body)
	if card == null:
		one.node = KitLook.part(KitLook.box(Vector3(0.7, 0.9, 0.7)), KitLook.stone(KitLook.kit_color(&"summon"), KitLook.PALETTE.color(&"bone"), 0.25), one.at + Vector3.UP * 0.45)
		add_child(one.node)
		return
	one.node = card
	add_child(card)
	card.global_position = one.at
	card.face = one.facing
	card.rooted = 0.75
	card.take(&"kneel", down_on_one_knee(one.sort), 0.0)


## How one of his is when it rests: on one knee, the four-legged ones lying.
static func down_on_one_knee(sort: StringName) -> PackedFloat32Array:
	var how: Dictionary = LIES if sort in [&"hound", &"bull"] else KNEEL
	return FigurePoses.pose(how.thigh, how.shin, how.arm, how.fore, how.head, 0.0, how.lean, how.raised)


func _process(delta: float) -> void:
	for one in things:
		if is_instance_valid(one.node) and one.node is FigureCard:
			(one.node as FigureCard).show_now(delta)


# --- a run -----------------------------------------------------------------------

func tick(delta: float) -> void:
	for one in things.duplicate() as Array[Thing]:
		if one.what != WALL and not _stands(one):
			things.erase(one)
			used.emit(one.what)
			continue
		match one.what:
			CAIRN:
				run.meteor().find_cairn(one.node as KitCairn)
			SOLDIER:
				_wake(one, delta)
			HEAP:
				_dig(one)
	_tell()


func _stands(one: Thing) -> bool:
	return is_instance_valid(one.node) and not (one.node is Structure and (one.node as Structure)._gone)


func _off(at: Vector3) -> float:
	var me: Vector3 = run.taln().global_position
	return Vector2(at.x - me.x, at.z - me.z).length()


## They get up when he comes near, if he has room for them.
func _wake(one: Thing, delta: float) -> void:
	var army: SummonKit = run.summon()
	var may: bool = army.owned and run.taln().is_up() and _off(one.at) < tuning.wake_near and army.has_room(one.sort)
	one.waits = one.waits + delta if may else 0.0
	if one.waits < tuning.wake_seconds:
		return
	one.node.queue_free()
	things.erase(one)
	army.stand_again(one.sort, one.at, tuning.wake_share, one.body)
	used.emit(SOLDIER)


## Earthshaper finds stone in what is left of a Thunderclast, once a run.
func _dig(one: Thing) -> void:
	var heap := one.node as KitHeap
	if not heap.is_dug and run.earth().owned and _off(one.at) < tuning.heap_near and run.taln().is_up():
		heap.is_dug = true
		run.earth().find_stone(tuning.heap_stone, one.at + Vector3.UP * 2.0)
		run.fx.puff(one.at + Vector3.UP, 12, KitLook.PALETTE.color(&"bone"), 5.0)
		used.emit(HEAP)


## The old wall he looks at (EarthKit), or null.
func wall_at(at: Vector3) -> Thing:
	for one in things:
		if one.what == WALL and one.places.any(func(place: Vector3) -> bool: return Vector2(place.x - at.x, place.z - at.z).length() < tuning.wall_find):
			return one
	return null


## What one costs him.
func cost_of(wall: Thing) -> int:
	return ceili(wall.places.size() * tuning.wall_share)


## It has come up again.
func take_wall(wall: Thing) -> void:
	wall.node.queue_free()
	things.erase(wall)
	used.emit(WALL)


## The first time he comes near one of a kind that is of use to him, he is told
## what for; and Taln and Toa'uma may have something to say about it.
func _tell() -> void:
	var is_nameless: bool = run.story.has_rule(KitStation.Rule.NAMES)
	for one in things:
		if _off(one.at) > tuning.talk_near:
			continue
		if not one.is_met:
			one.is_met = true
			if not is_nameless and run.kit(KIT_OF[one.what]).owned and Meta.state().know_kit_hint(StringName("left_%s" % one.what)):
				run.say(KitText.REMAINS_USE[one.what])
				return
		if not one.is_said and _said < tuning.talks_most and run.story.talk.is_quiet() and run.story.talk.remark(pool_of(one), true):
			one.is_said = true
			_said += 1
			return


## What they say about it. With enough given up he doesn't know that it is his.
func pool_of(one: Thing) -> StringName:
	var what: StringName = &"heaps" if one.what == HEAP and of_kind(HEAP).size() > 1 else one.what
	var far := StringName("left.%s_far" % what)
	if Meta.state().forgotten().size() >= tuning.far_given and not KitTalkText.pieces(far).is_empty():
		return far
	# The one that comes out of the ground has no head to talk about.
	if what == HEAP and one.sort == &"hand":
		return &"left.heap_hand"
	return StringName("left.%s" % what)


# --- the end of one --------------------------------------------------------------

func _on_lost(one: Structure, by_swarm: bool) -> void:
	var unit := one as KitUnit
	if by_swarm and unit and unit.army and not unit.is_free and SummonKit.KINDS.has(unit.sort):
		_fell.append({"sort": String(unit.sort), "at": _flat(unit.global_position), "face": snappedf(unit.face, 0.01), "body": unit.body})


static func _flat(at: Vector3) -> Array:
	return [snappedf(at.x, 0.1), snappedf(at.z, 0.1)]


## Keeps what is there now for the next time he comes to this map. What he had
## left before and didn't use stays, as long as there is room.
func keep() -> void:
	if is_here() and not run.story.is_trying:
		Meta.state().leave(run.layout.id, what_stays())


func what_stays() -> Dictionary:
	var out: Dictionary = {}
	var walls: Array[Dictionary] = _his_walls()
	for one in of_kind(WALL):
		if walls.all(func(new: Dictionary) -> bool: return not _touch(new.at, one.places)):
			walls.append({"at": one.places.map(_flat), "face": one.facing})
	if not walls.is_empty():
		out["walls"] = walls.slice(0, tuning.walls_most)
	var soldiers: Array[Dictionary] = _his_soldiers()
	for one in of_kind(SOLDIER):
		soldiers.append({"sort": String(one.sort), "at": _flat(one.at), "face": snappedf(one.facing, 0.01), "body": one.body})
	if not soldiers.is_empty():
		out["soldiers"] = soldiers.slice(0, tuning.soldiers_most)
	for pair: Array in [["cairn", _cairn_at, CAIRN], ["bush", _down_at, BUSH]]:
		var old: Array[Thing] = of_kind(pair[2])
		if pair[1] != null:
			out[pair[0]] = _flat(pair[1])
		elif not old.is_empty():
			out[pair[0]] = _flat(old[0].at)
	var heaps: Array[Dictionary] = []
	for one in of_kind(HEAP):
		heaps.append({"clast": String(one.sort), "at": _flat(one.at), "face": snappedf(one.facing, 0.01)})
	if run.breaker.is_down:
		var at: Variant = room_for_a_heap(run.breaker.global_position, heaps)
		if at != null:
			heaps.append({"clast": String(run.clast_kind()), "at": _flat(at), "face": snappedf(fposmod((at as Vector3).x * 1.7 + heaps.size(), TAU), 0.01)})
	if not heaps.is_empty():
		out["heaps"] = heaps.slice(-tuning.heaps_most)
	return out


## The Thunderclast is down and another one comes (KitOnward): what is left of this
## one lies there from now on, if there is room.
func leave_heap() -> void:
	if not is_here() or of_kind(HEAP).size() >= tuning.heaps_most:
		return
	var others: Array[Dictionary] = []
	for one in of_kind(HEAP):
		others.append({"at": _flat(one.at)})
	var at: Variant = room_for_a_heap(run.breaker.global_position, others)
	if at == null:
		return
	_lay(HEAP, _flat(at), 1.0, run.clast_kind(), fposmod((at as Vector3).x * 1.7 + others.size(), TAU))
	run.fx.puff((at as Vector3) + Vector3.UP * 0.4, 24, KitLook.PALETTE.color(&"rock"), 5.0, 0.4, 0.9)


## Those he raised himself and that still stand, the longest first.
func _his_walls() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wall: KitWall in run.earth().walls:
		var stones: Array[KitBlock] = wall.blocks.filter(func(block: KitBlock) -> bool: return is_instance_valid(block) and not block._gone)
		if not wall.is_auto and stones.size() >= tuning.wall_least:
			out.append({"at": stones.map(func(block: KitBlock) -> Array: return _flat(block.global_position)), "face": snappedf(wall.facing, 0.001)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Array).size() > (b.at as Array).size())
	return out


func _touch(new: Array, old: Array[Vector3]) -> bool:
	return new.any(func(a: Array) -> bool: return old.any(func(b: Vector3) -> bool: return Vector2(a[0] - b.x, a[1] - b.z).length() < 1.3))


## Who stood with him at the end waits where they stood. If those are too few,
## the last who fell lie where they fell.
func _his_soldiers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# Where whoever he calls falls within seconds, nobody waits (P2-128).
	if is_finite(run.story.unit_seconds()):
		return out
	for unit in run.summon().army():
		if SummonKit.KINDS.has(unit.sort) and out.all(func(one: Dictionary) -> bool: return Vector2(one.at[0] - unit.global_position.x, one.at[1] - unit.global_position.z).length() > 1.5):
			out.append({"sort": String(unit.sort), "at": _flat(unit.global_position), "face": snappedf(unit.face, 0.01), "body": unit.body})
	for i in range(_fell.size() - 1, -1, -1):
		out.append(_fell[i])
	return out


## Near where it fell, but off the roads and clear of whatever stands. Null: nowhere.
func room_for_a_heap(from: Vector3, others: Array[Dictionary]) -> Variant:
	for ring in 12:
		for spoke in (1 if ring == 0 else 12):
			var at: Vector3 = from + Vector3(sin(TAU * spoke / 12.0), 0.0, cos(TAU * spoke / 12.0)) * ring * 2.5
			at.y = 0.0
			if _takes_a_heap(at) and others.all(func(one: Dictionary) -> bool: return _place(one.at).distance_to(at) > tuning.heap_apart):
				return at
	return null


func _takes_a_heap(at: Vector3) -> bool:
	if not run.on_map(at, tuning.heap_radius + 1.0) or run.is_stone_at(at, tuning.heap_radius + 0.8) or at.distance_to(run.well_at()) < tuning.off_well \
			or at.distance_to(run.taln().home) < tuning.off_well:
		return false
	var places: Array[Vector2] = [run.layout.breaker]
	for road in run.layout.roads:
		places.append(road.outpost)
		if minf(road.off(at, run.well_at()), road.off_all(at)) < tuning.heap_off_road:
			return false
	for seam in run.layout.seams:
		if seam.distance_to(Vector2(at.x, at.z)) < tuning.heap_radius + 3.0:
			return false
	if run.layout.on_ring(Vector2(at.x, at.z), tuning.heap_radius + 1.0):
		return false
	for gate in run.layout.gates:
		if gate.distance_to(Vector2(at.x, at.z)) < tuning.heap_radius + run.layout.gate_size.length() * 0.5 + 2.0:
			return false
	return places.all(func(place: Vector2) -> bool: return place.distance_to(Vector2(at.x, at.z)) > tuning.heap_off_stones)
