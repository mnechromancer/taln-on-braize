class_name KitRingStone
extends KitStone
## One stone of a ring that turns (KitTurns, P2-142, spec v2.56). It is a child
## of its ring and goes round with it, so it is never square with the map: ask
## `inside`, not its size. The swarm goes by the ring's places, not by it.

## Its own number in its ring, which it keeps wherever the ring has got to.
var number: int = 0
var _look: ShaderMaterial
var _dressed: Array[MultiMeshInstance3D] = []


## of: its ring. material: every stone of that ring has the same one, since they light up together.
func _init(of: KitRing, which: int, material: ShaderMaterial) -> void:
	number = which
	size = Vector3(of.long(), 0.0, of.thick)
	height = of.high
	_look = material


func _ready() -> void:
	var block := BoxShape3D.new()
	block.size = Vector3(size.x, height, size.z)
	_shape = CollisionShape3D.new()
	_shape.shape = block
	_shape.position.y = height * 0.5
	add_child(_shape)
	var by_shape: Dictionary[KitDress.Shape, Array] = {}
	for one in KitDress.ring_stone(size.x, height, size.z, number):
		if not by_shape.has(one.shape):
			by_shape[one.shape] = [] as Array[KitDress.Column]
		by_shape[one.shape].append(one)
	for shape in by_shape:
		var node: MultiMeshInstance3D = KitDress.columns(by_shape[shape], _look)
		_dressed.append(node)
		add_child(node)
	set_process(false)


func show_plain(_on: bool) -> void:
	pass


## A place as it sees it: x along it, the way a clock goes; z toward the Well.
func inside(at: Vector3, room: float) -> bool:
	var own: Vector3 = to_local(at)
	return absf(own.x) < size.x * 0.5 + room and absf(own.z) < size.z * 0.5 + room


func stand_on(at: Vector3, wide: float) -> Vector3:
	var own: Vector3 = to_local(at)
	var half := Vector2(maxf(size.x * 0.5 - wide, 0.0), maxf(size.z * 0.5 - wide, 0.0))
	return to_global(Vector3(clampf(own.x, -half.x, half.x), height, clampf(own.z, -half.y, half.y)))
