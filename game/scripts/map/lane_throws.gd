class_name LaneThrows
extends Node3D
## Shows what the slingers throw (P2-33, spec v1.27): a stone flying from the
## one that threw to what it hit. Presentation only: the damage lands as it
## leaves the hand.

const PALETTE: Palette = preload("res://data/art/palette.tres")
const ROLE := &"voidlight_rim"
const FLIGHT := 0.3
const RISE := 1.6
const HAND := 1.4
const SIZE := 0.35
## At most this many in the air; past it a throw isn't drawn.
const MOST := 48

@export var swarm: SwarmServer

var _stones: Array[MeshInstance3D] = []
## Each flying stone's {stone, from, to, age}.
var _flying: Array[Dictionary] = []


func _ready() -> void:
	swarm.enemy_threw.connect(_on_threw)


func flying() -> int:
	return _flying.size()


func _on_threw(from: Vector3, to: Vector3) -> void:
	if _flying.size() >= MOST:
		return
	var stone: MeshInstance3D = _stones.pop_back() if not _stones.is_empty() else _add_stone()
	_flying.append({"stone": stone, "from": from + Vector3.UP * HAND, "to": to + Vector3.UP * HAND * 0.5, "age": 0.0})


func _process(delta: float) -> void:
	for shot: Dictionary in _flying.duplicate():
		shot.age += delta
		var stone: MeshInstance3D = shot.stone
		var share: float = shot.age / FLIGHT
		stone.visible = share < 1.0
		if share >= 1.0:
			_flying.erase(shot)
			_stones.append(stone)
			continue
		stone.global_position = (shot.from as Vector3).lerp(shot.to, share) + Vector3.UP * sin(share * PI) * RISE


func _add_stone() -> MeshInstance3D:
	var stone := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * SIZE
	stone.mesh = mesh
	stone.top_level = true
	stone.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stone.material_override = SetupSpot.bright(ROLE)
	add_child(stone)
	return stone
