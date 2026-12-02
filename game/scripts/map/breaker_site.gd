class_name BreakerSite
extends Node3D
## Where a region's breaker waits (spec v1.4 #4). Until real breakers fight, a
## siege stands in (P2-10). A ring on the ground at the trigger radius, and a
## tall beacon, unfogged so it reads from across the region. Emissive only:
## no light (spec §12). The station drives its state.
##
## P3-03: a breaker model may stand here as a child named Breaker. Its
## Breaker_Seam surfaces take the site's state colour with the ring and the
## beacon, and the beacon then starts at the model's top, a distant marker
## above it rather than a column through it (spec v1.11).

enum State { WAITING, SIEGE, FALLEN }

const WAITING_COLOR := Color("6b3fa0")
const SIEGE_COLOR := Color("e0581f")
const FALLEN_COLOR := Color("2a2825")
const BEACON_RADIUS := 0.35
const RING_HEIGHT := 0.03
## The breaker model's child and the material name its seams carry.
const BREAKER_NODE := ^"Breaker"
const SEAM_MATERIAL := &"Breaker_Seam"

@export var tuning: RegionTuning

var state: State = State.WAITING

var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.disable_fog = true
	var base_y: float = _dress_breaker()
	var beacon := MeshInstance3D.new()
	beacon.name = "Beacon"
	var column := CylinderMesh.new()
	column.top_radius = BEACON_RADIUS
	column.bottom_radius = BEACON_RADIUS
	column.height = maxf(tuning.beacon_height - base_y, BEACON_RADIUS)
	beacon.mesh = column
	beacon.position.y = base_y + column.height * 0.5
	beacon.material_override = _material
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beacon)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var disc := CylinderMesh.new()
	disc.top_radius = tuning.site_radius
	disc.bottom_radius = tuning.site_radius
	disc.height = RING_HEIGHT
	ring.mesh = disc
	ring.position.y = RING_HEIGHT
	ring.material_override = _material
	ring.transparency = 0.6
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	set_state(State.WAITING)


func set_state(value: State) -> void:
	state = value
	match state:
		State.WAITING:
			_material.albedo_color = WAITING_COLOR
		State.SIEGE:
			_material.albedo_color = SIEGE_COLOR
		State.FALLEN:
			_material.albedo_color = FALLEN_COLOR


## True if at is within the trigger radius on XZ.
func is_inside(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() <= tuning.site_radius


## The material the ring, the beacon and the breaker's seams share.
func state_material() -> StandardMaterial3D:
	return _material


## Gives the breaker's seams the state material; returns the height of the
## model's top above the site (0 with no model).
func _dress_breaker() -> float:
	var breaker := get_node_or_null(BREAKER_NODE) as Node3D
	if breaker == null:
		return 0.0
	var top: float = 0.0
	var to_site: Transform3D = global_transform.affine_inverse()
	for node: Node in breaker.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source: Material = mesh_instance.mesh.surface_get_material(i)
			if source != null and StringName(source.resource_name) == SEAM_MATERIAL:
				mesh_instance.set_surface_override_material(i, _material)
		var box: AABB = to_site * mesh_instance.global_transform * mesh_instance.get_aabb()
		top = maxf(top, box.end.y)
	return top
