class_name WellHeart
extends Structure
## The Well's heart on the lane map (P2-33): what the waves walk to. A lure
## with Health; the lane map closes the cycle when the swarm breaks it. Each
## enemy that reaches it hits it once and is spent. It never times out.

## Something reached it and took this much.
signal hit(amount: float)

const KIND := &"well_heart"
const PALETTE: Palette = preload("res://data/art/palette.tres")
## The stand-in's height, in body radii.
const HEIGHT := 1.6
## The swarm pushes what touches the heart back out to its edge; spent
## enemies are taken from this far past it.
const SPENT_MARGIN := 0.02

## What one hit of each enemy type does, by type id.
var hit_of: Dictionary[StringName, float] = {}

var _owed: float = 0.0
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
## gone (not a kill: no mote). One that comes in on the same tick is spent
## with the others before its own hit is counted, so the hit is owed.
func take_damage(amount: float) -> void:
	if swarm:
		_owed = 0.0
		swarm.enemy_died.connect(_on_spent)
		swarm.kill_in_radius(global_position, body_radius + SPENT_MARGIN, INF)
		swarm.enemy_died.disconnect(_on_spent)
	var taken: float = maxf(amount, _owed)
	super.take_damage(taken)
	_show_health()
	if taken > 0.0:
		hit.emit(taken)


func _on_spent(type_id: StringName, _at: Vector3, _rewarded: bool) -> void:
	_owed += hit_of.get(type_id, 0.0)


## The Well's glow dims to the ground's colour as its Health goes.
func _show_health() -> void:
	var share: float = clampf(hp / max_hp, 0.0, 1.0) if max_hp > 0.0 else 1.0
	_material.albedo_color = PALETTE.color(&"ground_mid").lerp(PALETTE.color(&"well_glow"), share)
