class_name KitPeople
extends RefCounted
## The people of Roshar as he sees them from there (P2-57): a cloak and a head,
## a hood, a bundle on the back, everybody a little different. KitFerry's wait
## at the landing, KitWalk's go along beside Auntie. One mesh for all of them.


## Room for this many; nobody is there yet.
static func crowd(most: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _person()
	many.instance_count = most
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/kit_people.gdshader")
	node.material_override = look
	return node


## Shows this many, each where `where` says, turned some way of their own.
static func fill(node: MultiMeshInstance3D, n: int, where: Callable) -> void:
	var many: MultiMesh = node.multimesh
	many.visible_instance_count = mini(n, many.instance_count)
	for i in many.visible_instance_count:
		many.set_instance_transform(i, stands(i, where.call(i), i * 2.4))
		many.set_instance_color(i, cloth(i))


## Somebody at this place who looks this way: one in seven is a child.
static func stands(i: int, at: Vector3, turned: float) -> Transform3D:
	var tall: float = 0.6 if i % 7 == 3 else 0.86 + 0.2 * fposmod(i * 0.618, 1.0)
	return Transform3D(Basis(Vector3.UP, turned).scaled(Vector3.ONE * tall), at)


static func cloth(i: int) -> Color:
	return KitLook.PALETTE.color([&"cloth", &"rock_light", &"storm", &"day_high"][i % 4])


static func _person() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A cloak, shoulders, a face, a hood over it, and a bundle on the back.
	for piece: Array in [[KitLook.post(0.17, 0.32, 1.2, 6), Vector3(0.0, 0.6, 0.0), 0.0], [KitLook.box(Vector3(0.46, 0.2, 0.26)), Vector3(0.0, 1.17, 0.0), 0.0],
			[KitLook.box(Vector3(0.22, 0.26, 0.22)), Vector3(0.0, 1.41, -0.03), 1.0], [KitLook.box(Vector3(0.28, 0.16, 0.28)), Vector3(0.0, 1.56, 0.03), 0.5],
			[KitLook.box(Vector3(0.3, 0.42, 0.2)), Vector3(0.05, 0.98, 0.24), 0.5]]:
		var arrays: Array = (piece[0] as PrimitiveMesh).get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.set_uv(Vector2(piece[2], 0.0))
			tool.set_normal(ways[index])
			tool.add_vertex(points[index] + (piece[1] as Vector3))
	return tool.commit()
