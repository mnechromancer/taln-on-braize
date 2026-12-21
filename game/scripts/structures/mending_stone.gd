class_name MendingStone
extends Structure
## A lane setup's mending stone (P2-33, spec v1.24): gives Health back to the
## Well's constructs within mend_radius, every one at once. A lure with Health.

const HEIGHT := 1.8

var mend_rate: float = 0.0
var mend_radius: float = 0.0
## Health given back so far.
var mended: float = 0.0


func _init() -> void:
	kind = &"setup_mend"
	counted = false
	lifetime_left = INF


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var prism := CylinderMesh.new()
	prism.top_radius = 0.0
	prism.bottom_radius = body_radius
	prism.height = HEIGHT
	prism.radial_segments = 4
	mesh.mesh = prism
	mesh.position.y = HEIGHT * 0.5
	mesh.material_override = SetupSpot.bright(&"well_glow")
	add_child(mesh)


func _act(delta: float) -> void:
	for node: Node in get_parent().get_children():
		var ally := node as AllyConstruct
		if ally == null or ally._gone or ally.hp >= ally.max_hp:
			continue
		if Vector2(ally.global_position.x - global_position.x, ally.global_position.z - global_position.z).length() > mend_radius:
			continue
		var given: float = minf(mend_rate * delta, ally.max_hp - ally.hp)
		ally.hp += given
		mended += given
