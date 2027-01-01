class_name KitSeam
extends Node3D
## A seam of living stone in the ground: a tower can come up here, and the
## seam says which (P2-41). Only Earthshaper makes anything of it, so it shows
## once he has the kit.

const KINDS: Array[StringName] = [&"thrower", &"hammer", &"bell"]
const WIDE := Vector3(1.5, 1.0, 1.5)

@export var kind: StringName = &"thrower"

## The tower that stands on it, if any.
var tower: Node3D
## How big its ring is: more than 1 while a press would bring up a tower here (EarthKit).
var meant: float = 1.0
var _ring: MeshInstance3D


func _ready() -> void:
	var material: ShaderMaterial = KitLook.stone(KitLook.kit_color(&"earth"), KitLook.PALETTE.color(&"bone"), 0.85)
	_ring = KitLook.ring(0.86, KitLook.kit_color(&"earth"), 0.75, Vector3.UP * 0.04)
	_ring.scale = WIDE
	add_child(_ring)
	# What comes up: a point, a square, or a bowl.
	var sign_mesh: Mesh = KitLook.post(0.0, 0.42, 0.9, 4)
	if kind == &"hammer":
		sign_mesh = KitLook.box(Vector3(0.7, 0.5, 0.7))
	elif kind == &"bell":
		sign_mesh = KitLook.post(0.6, 0.2, 0.45, 10)
	_ring.add_child(KitLook.part(sign_mesh, material, Vector3.UP * 0.35))
	visible = false


func is_open() -> bool:
	return tower == null or not is_instance_valid(tower)


func _process(_delta: float) -> void:
	_ring.visible = is_open()
	_ring.scale = WIDE * meant
