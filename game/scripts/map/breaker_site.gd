class_name BreakerSite
extends Node3D
## Where a region's breaker waits (spec v1.4 #4). Until real breakers fight, a
## siege stands in (P2-10). A tall beacon, unfogged so it reads from across the
## region, and a ring on the ground at the trigger radius: the 2D layer's
## siege_ring sheet as a ground decal, one frame per state (P3-04). Emissive
## only: no light (spec §12). The station drives its state.
##
## P3-03: a breaker model may stand here as a child named Breaker. Its
## Breaker_Seam surfaces take the site's state colour with the beacon, which
## then starts at the model's top, a distant marker above it rather than a
## column through it (spec v1.11).

enum State { WAITING, SIEGE, FALLEN }

## A breaker is the enemy's: waiting and under siege it glows threat (the
## enemy's hue; the ring's shape tells the two apart), and once fallen its seams
## and beacon go to ash (spec v1.11).
const WAITING_ROLE := &"threat"
const SIEGE_ROLE := &"threat"
const FALLEN_ROLE := &"ground_base"
const BEACON_RADIUS := 0.35
const RENDER: RenderTuning = preload("res://data/tuning/render_tuning.tres")
## The breaker model's child and the material name its seams carry.
const BREAKER_NODE := ^"Breaker"
const SEAM_MATERIAL := &"Breaker_Seam"

@export var tuning: RegionTuning

var state: State = State.WAITING

var _material := StandardMaterial3D.new()
var _ring: Decal
var _beacon: MeshInstance3D


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.disable_fog = true
	var base_y: float = _dress_breaker()
	var beacon := MeshInstance3D.new()
	_beacon = beacon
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
	_ring = PixelSheet.named(&"siege_ring").ground_decal(State.WAITING, tuning.site_radius, RENDER.decal_depth,
			RENDER.site_ring_glow)
	_ring.name = "Ring"
	add_child(_ring)
	set_state(State.WAITING)


func set_state(value: State) -> void:
	state = value
	if _ring:
		var sheet: PixelSheet = PixelSheet.named(&"siege_ring")
		_ring.texture_albedo = sheet.frame_texture(state)
		_ring.texture_emission = sheet.frame_texture(state)
	match state:
		State.WAITING:
			_material.albedo_color = RENDER.palette.color(WAITING_ROLE)
		State.SIEGE:
			_material.albedo_color = RENDER.palette.color(SIEGE_ROLE)
		State.FALLEN:
			_material.albedo_color = RENDER.palette.color(FALLEN_ROLE)


func show_beacon(shown: bool) -> void:
	_beacon.visible = shown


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
