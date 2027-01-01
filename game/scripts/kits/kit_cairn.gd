class_name KitCairn
extends Structure
## Meteor's Cairn on the four-kit run (P2-41): a stone they crowd round. He
## lands on it, or comes off it, and it bursts and throws him on.

const RADIUS := 0.8
const HEIGHT := 1.7

var body: StaticBody3D
var run: KitRun
## Left from an earlier run (KitRemains): they don't care for it, and it stands
## until he uses it or sets a new one.
var is_old: bool = false
## He has landed on it once and it still stands (KitKnack.TWICE).
var is_cracked: bool = false
var _ring: MeshInstance3D
## Its stones, the lowest first.
var _stones: Array[Node3D] = []


func _init() -> void:
	kind = &"kit_cairn"
	body_radius = RADIUS


func _ready() -> void:
	body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = RADIUS
	post.height = HEIGHT
	shape.shape = post
	shape.position.y = HEIGHT * 0.5
	body.add_child(shape)
	add_child(body)
	_ring = KitLook.ring(0.95, KitLook.kit_color(&"meteor"), 0.5, Vector3.UP * 0.05)
	_ring.scale = Vector3(2.6, 1.0, 2.6)
	add_child(_ring)
	if is_old:
		_ring.visible = false
		_stones.append(KitRemains.piece(&"Cairn"))
		add_child(_stones[0])
		return
	var material: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"bone"), KitLook.kit_color(&"meteor"))
	for i in 3:
		_stones.append(KitLook.part(KitLook.box(Vector3(1.3 - i * 0.35, 0.5, 1.2 - i * 0.3)), material,
				Vector3.UP * (0.25 + i * 0.5), Vector3(0.0, i * 0.7, 0.0)))
		add_child(_stones[i])


## He came down on it: it bursts. Any other way it goes back into the ground.
func burst() -> void:
	if run and run.chunks:
		for stone in _stones:
			if stone is MeshInstance3D:
				run.chunks.apart(stone, KitChunks.tuning.cairn_into, &"cairn", (stone.position * Vector3(1, 0, 1) + Vector3.UP).normalized())
		_stones.clear()
	crumble(false)


func crumble(by_swarm: bool) -> void:
	if not _gone and run and run.chunks:
		for stone in _stones:
			run.chunks.sink(stone, HEIGHT)
	super.crumble(by_swarm)


## Its top is off and the rest stands crooked: one more landing.
func crack() -> void:
	is_cracked = true
	if _stones.size() > 2:
		_stones[2].position = Vector3(1.15, 0.22, 0.5)
		_stones[2].rotation = Vector3(0.3, 1.1, 0.2)
	_stones[mini(1, _stones.size() - 1)].rotation.z = 0.2


## He has Meteor: an old one is of use to him.
func light() -> void:
	_ring.visible = true
