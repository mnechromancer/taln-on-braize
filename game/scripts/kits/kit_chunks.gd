class_name KitChunks
extends Node3D
## What he built comes down (P2-170, spec v2.81): a wall, a tower or a Cairn that
## is broken falls apart into stones, which lie there for a moment before the
## ground takes them. One that is only taken away goes back into the ground
## whole. Whoever goes tells it (`apart`, `sink`), before it is freed. Looks only.

static var tuning: KitChunksTuning = preload("res://data/tuning/kits/kit_chunks_tuning.tres")

## All stones of one look.
class Lot:
	var node: MultiMeshInstance3D
	var next: int = 0
	var pieces: Dictionary[int, Piece] = {}

class Piece:
	var at: Transform3D
	var going: Vector3
	var spin: Vector3
	## How high its middle lies when it is down.
	var low: float
	var left: float
	## It has been on the ground once.
	var is_down: bool = false

## What goes into the ground whole: {node, high, left}.
var sinking: Array[Dictionary] = []

var _run: KitRun
var _lots: Dictionary[StringName, Lot] = {}
var _rng := RandomNumberGenerator.new()


func _init(run: KitRun) -> void:
	_run = run
	name = "KitChunks"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## How many stones there are now.
func count() -> int:
	var sum: int = 0
	for lot: Lot in _lots.values():
		sum += lot.pieces.size()
	return sum


## This stone breaks into so many, about the way it was pushed. look: `earth` or
## `cairn`. shade: how bright they are. hard: how much faster than usual they go.
func apart(stone: MeshInstance3D, into: Vector3i, look: StringName, pushed: Vector3 = Vector3.ZERO, shade: float = 1.0, hard: float = 1.0) -> void:
	if not tuning.on or _run.clears_away or not stone.is_inside_tree():
		return
	var place: KitPlaceTuning = _run.layout.place
	if look == &"earth" and place and place.day:
		shade *= tuning.by_day
	var lot: Lot = _lot_of(look)
	var box: AABB = stone.mesh.get_aabb()
	var there: Transform3D = stone.global_transform
	var middle: Vector3 = there * box.get_center()
	var part: Vector3 = box.size / Vector3(into)
	lot.node.visible = true
	for x in into.x:
		for y in into.y:
			for z in into.z:
				var piece := Piece.new()
				var size: Vector3 = part * Vector3(_rng.randf_range(0.8, 1.05), _rng.randf_range(0.8, 1.05), _rng.randf_range(0.8, 1.05))
				# The mesh is as uneven as it is, so it is turned over for some of them.
				var turned := Basis(Vector3.UP, PI * float(_rng.randi() % 2)) * Basis(Vector3.RIGHT, PI * float(_rng.randi() % 2))
				piece.at = there * Transform3D(turned.scaled(size), box.position + part * (Vector3(x, y, z) + Vector3.ONE * 0.5))
				var out: Vector3 = piece.at.origin - middle
				out.y = 0.0
				piece.going = out.normalized() * tuning.apart * hard * _rng.randf_range(0.4, 1.4) + pushed * tuning.pushed * _rng.randf_range(0.5, 1.3) \
						+ Vector3.UP * tuning.up * hard * _rng.randf_range(0.0, 1.3)
				piece.spin = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, 1.0)) * tuning.spins
				piece.low = minf(size.x, minf(size.y, size.z)) * 0.42
				piece.left = tuning.lies + tuning.sinks
				var which: int = lot.next
				lot.next = (lot.next + 1) % tuning.many
				lot.pieces[which] = piece
				var bright: float = shade * _rng.randf_range(0.85, 1.12)
				lot.node.multimesh.set_instance_color(which, Color(bright, bright, bright))
				lot.node.multimesh.set_instance_transform(which, piece.at)


## It goes back into the ground as it is, so far down.
func sink(look: Node3D, high: float) -> void:
	if not tuning.on or _run.clears_away or not look.is_inside_tree():
		return
	look.reparent(self)
	look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# It bars nobody's way any more (StationGround.WALL_BLOCK_GROUP).
	for part: Node in [look] + look.find_children("*", "Node", true, false):
		for group: StringName in part.get_groups():
			part.remove_from_group(group)
	sinking.append({"node": look, "high": high, "left": tuning.goes_in})


func clear() -> void:
	for one in sinking:
		(one.node as Node).queue_free()
	sinking.clear()
	for lot: Lot in _lots.values():
		for which: int in lot.pieces:
			_hide(lot, which)
		lot.pieces.clear()


func _process(delta: float) -> void:
	for one in sinking:
		(one.node as Node3D).global_position.y -= float(one.high) * delta / tuning.goes_in
		one.left -= delta
		if one.left <= 0.0:
			(one.node as Node).queue_free()
	sinking = sinking.filter(func(one: Dictionary) -> bool: return one.left > 0.0)
	for lot: Lot in _lots.values():
		lot.node.visible = not lot.pieces.is_empty()
		for which: int in lot.pieces.keys():
			var piece: Piece = lot.pieces[which]
			_move(piece, delta)
			if piece.left <= 0.0:
				lot.pieces.erase(which)
				_hide(lot, which)
			else:
				lot.node.multimesh.set_instance_transform(which, piece.at)


func _move(piece: Piece, delta: float) -> void:
	if piece.is_down:
		piece.left -= delta
		if piece.left < tuning.sinks:
			piece.at.origin.y -= piece.low * 2.6 * delta / tuning.sinks
	if piece.is_down and piece.going == Vector3.ZERO:
		return
	piece.going.y -= tuning.gravity * delta
	piece.at = Transform3D(Basis.from_euler(piece.spin * delta) * piece.at.basis, piece.at.origin + piece.going * delta)
	# He builds on the map's own floor, never on a stone.
	if piece.at.origin.y > piece.low or piece.going.y > 0.0:
		return
	piece.at.origin.y = piece.low
	piece.is_down = true
	piece.going = Vector3(piece.going.x * 0.5, -piece.going.y * tuning.bounces, piece.going.z * 0.5)
	piece.spin *= 0.4
	if piece.going.y < 0.6:
		piece.going = Vector3.ZERO


func _hide(lot: Lot, which: int) -> void:
	lot.node.multimesh.set_instance_transform(which, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.DOWN * 50.0))


func _lot_of(look: StringName) -> Lot:
	if _lots.has(look):
		return _lots[look]
	var lot := Lot.new()
	lot.node = MultiMeshInstance3D.new()
	lot.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.node.custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 160, 800))
	var of := MultiMesh.new()
	of.transform_format = MultiMesh.TRANSFORM_3D
	of.use_colors = true
	of.mesh = _uneven()
	of.instance_count = tuning.many
	lot.node.multimesh = of
	var bone: Color = KitLook.PALETTE.color(&"bone")
	var stone: ShaderMaterial = KitLook.stone(KitLook.kit_color(&"earth"), bone, 0.5) if look == &"earth" else KitLook.stone(bone, KitLook.kit_color(&"meteor"))
	stone.set_shader_parameter("toned", true)
	lot.node.material_override = stone
	add_child(lot.node)
	_lots[look] = lot
	for which in tuning.many:
		_hide(lot, which)
	return lot


## A block one metre wide with its corners knocked in, each side flat.
func _uneven() -> ArrayMesh:
	var corners: PackedVector3Array = []
	for i in 8:
		var corner := Vector3(0.5 if i & 1 else -0.5, 0.5 if i & 2 else -0.5, 0.5 if i & 4 else -0.5)
		corners.append(corner * Vector3(1.0 - _rng.randf() * tuning.rough * 2.0, 1.0 - _rng.randf() * tuning.rough * 2.0, 1.0 - _rng.randf() * tuning.rough * 2.0))
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(-1)
	for side: Array in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			made.add_vertex(corners[side[i]])
	made.generate_normals()
	return made.commit()
