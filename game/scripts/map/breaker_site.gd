class_name BreakerSite
extends Node3D
## Where a region's breaker waits (spec v1.4 #4). Until real breakers exist a
## siege stands in (P2-10). A tall beacon, unfogged so it reads from across
## the region, and a ring on the ground at the trigger radius: the 2D layer's
## siege_ring sheet as a ground decal, one frame per state (P3-04). Emissive
## only: no light (spec §12). The station drives its state.

enum State { WAITING, SIEGE, FALLEN }

const WAITING_COLOR := Color("6b3fa0")
const SIEGE_COLOR := Color("e0581f")
const FALLEN_COLOR := Color("2a2825")
const BEACON_RADIUS := 0.35
const RENDER: RenderTuning = preload("res://data/tuning/render_tuning.tres")

@export var tuning: RegionTuning

var state: State = State.WAITING

var _material := StandardMaterial3D.new()
var _ring: Decal


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.disable_fog = true
	var beacon := MeshInstance3D.new()
	var column := CylinderMesh.new()
	column.top_radius = BEACON_RADIUS
	column.bottom_radius = BEACON_RADIUS
	column.height = tuning.beacon_height
	beacon.mesh = column
	beacon.position.y = tuning.beacon_height * 0.5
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
			_material.albedo_color = WAITING_COLOR
		State.SIEGE:
			_material.albedo_color = SIEGE_COLOR
		State.FALLEN:
			_material.albedo_color = FALLEN_COLOR


## True if at is within the trigger radius on XZ.
func is_inside(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() <= tuning.site_radius
