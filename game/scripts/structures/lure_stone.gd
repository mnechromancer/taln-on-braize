class_name LureStone
extends Structure
## A bare lure (Carrion Call, P2-19): a low cairn the swarm within
## pull_radius clumps on and attacks instead of hunting Taln. It has no
## Health (max_hp 0), so only its lifetime ends it. With Rot in the Stone,
## what touches it is infected like any structure.

const COLOR := Color("5f6b4e")
const HEIGHT := 0.9


func _init() -> void:
	kind = &"lure_stone"


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = body_radius * 0.6
	cylinder.bottom_radius = body_radius
	cylinder.height = HEIGHT
	mesh.mesh = cylinder
	mesh.position.y = HEIGHT * 0.5
	mesh.material_override = stone_material(COLOR)
	add_child(mesh)
