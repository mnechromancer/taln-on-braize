class_name KitHeap
extends Structure
## What is left of a Thunderclast he broke on a map (P2-94): parts of its own
## body, cold. It is stone like any other there: he can stand behind it or fly
## off it. Earthshaper finds some to use in it, once a run (KitRemains).

## Which one it was (KitRun.clast_kind).
var clast: StringName = &""
var is_dug: bool = false
var body: StaticBody3D


func _init() -> void:
	kind = &"kit_heap"
	lifetime_left = INF


func _ready() -> void:
	var wide: float = KitRemains.tuning.heap_radius
	body_radius = wide
	body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = wide
	post.height = KitRemains.tuning.heap_height
	shape.shape = post
	shape.position.y = post.height * 0.5
	body.add_child(shape)
	add_child(body)
	var whole: KitClast = KitClast.of(clast)
	var stone: ShaderMaterial = KitLook.stone(KitLook.sides.stone_of_theirs(), KitLook.PALETTE.color(&"ground_mid"))
	stone.set_shader_parameter("toned", true)
	for one: Array in KitRemains.HEAPS.get(clast, KitRemains.HEAPS[&""]):
		var from: MeshInstance3D = whole.parts[one[0]]
		var part: MeshInstance3D = KitLook.part(from.mesh, stone)
		var turned: Vector3 = one[2]
		part.basis = Basis.from_euler(Vector3(deg_to_rad(turned.x), deg_to_rad(turned.y), deg_to_rad(turned.z)))
		# Where it lies is where its middle is, not its joint.
		part.position = (one[1] as Vector3) - part.basis * from.mesh.get_aabb().get_center()
		add_child(part)
	whole.free()
