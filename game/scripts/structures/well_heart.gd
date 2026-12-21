class_name WellHeart
extends Structure
## The Well's heart on the lane map (P2-33): what the waves walk to. A lure
## with Health; the lane map closes the cycle when the swarm breaks it. Each
## enemy that reaches it hits it once and is spent. It never times out.

const KIND := &"well_heart"
const PALETTE: Palette = preload("res://data/art/palette.tres")
## The stand-in's height, in body radii.
const HEIGHT := 1.6
## The swarm pushes what touches the heart back out to its edge; spent
## enemies are taken from this far past it.
const SPENT_MARGIN := 0.02

var _material := StandardMaterial3D.new()


func _init() -> void:
	kind = KIND
	counted = false
	lifetime_left = INF


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var column := CylinderMesh.new()
	column.top_radius = body_radius * 0.6
	column.bottom_radius = body_radius
	column.height = body_radius * HEIGHT
	column.radial_segments = 9
	mesh.mesh = column
	mesh.position.y = column.height * 0.5
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = _material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_show_health()


## Whatever reaches the heart spends itself on it: one hit each, and it is
## gone (not a kill: no mote).
func take_damage(amount: float) -> void:
	if swarm:
		swarm.kill_in_radius(global_position, body_radius + SPENT_MARGIN, INF)
	super.take_damage(amount)
	_show_health()


## The Well's glow dims to the ground's colour as its Health goes.
func _show_health() -> void:
	var share: float = clampf(hp / max_hp, 0.0, 1.0) if max_hp > 0.0 else 1.0
	_material.albedo_color = PALETTE.color(&"ground_mid").lerp(PALETTE.color(&"well_glow"), share)
