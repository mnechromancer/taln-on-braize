class_name LaneOutpost
extends Node3D
## One of Braize's outposts on a lane (P2-33, spec v1.25): the breaker behind
## it can't be worn while it stands. It is shut until one of the Well's
## constructs stands in its ring; open, each construct there wears it and
## Taln wears it by landing in the ring, more the nearer the middle and the
## harder the fall. What is worn stays worn. Its LaneGuard strikes whoever
## comes near. The lane map ticks it, hands it landings and resets it.
## Graybox: a tapered pillar in the enemy's colour, ash once fallen.

signal fell(outpost: LaneOutpost)
## A landing wore it by amount.
signal worked(outpost: LaneOutpost, amount: float)

const PALETTE: Palette = preload("res://data/art/palette.tres")
const HEIGHT := 5.0
const FALLEN_HEIGHT := 0.6
const FOOT_RADIUS := 1.2
const TOP_RADIUS := 0.5
const RING_INNER := 0.93
const RING_LIFT := 0.05
const TINT_SHUT := &"ground_mid"
## Open, and a landing wears it now: gold, as a setup spot the next wave calls for.
const TINT_OPEN := &"stoneward_light"
## Open, but it rests from the last landing.
const TINT_HELD := &"honor"
const TINT_STANDING := &"threat"
const TINT_FALLEN := &"ground_base"

@export var tuning: LaneTuning

var hp: float = 0.0
var open: bool = false
## It strikes Taln, for want of constructs near (what the names on screen say).
var on_taln: bool = false
## Seconds before a landing wears it again.
var rest_left: float = 0.0
var guard: LaneGuard

var _pillar: MeshInstance3D
var _pillar_material: StandardMaterial3D = SetupSpot.bright(TINT_STANDING)
var _ring_material: StandardMaterial3D = SetupSpot.bright(TINT_SHUT)


func _ready() -> void:
	guard = LaneGuard.new()
	guard.name = "Guard"
	guard.tuning = tuning
	guard.muzzle = HEIGHT
	add_child(guard)
	_pillar = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = TOP_RADIUS
	mesh.bottom_radius = FOOT_RADIUS
	mesh.height = 1.0
	_pillar.mesh = mesh
	_pillar.material_override = _pillar_material
	_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pillar)
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := MeshInstance3D.new()
	ring.mesh = SkillBehavior.build_ring_mesh(RING_INNER, 1.0, 48)
	ring.material_override = _ring_material
	ring.scale = Vector3(tuning.outpost_radius, 1.0, tuning.outpost_radius)
	ring.position.y = RING_LIFT
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	reset()


## A new cycle: whole and shut.
func reset() -> void:
	hp = tuning.outpost_hp
	open = false
	on_taln = false
	rest_left = 0.0
	guard.rest()
	_tint()


func is_standing() -> bool:
	return hp > 0.0


func health_share() -> float:
	return clampf(hp / tuning.outpost_hp, 0.0, 1.0)


func is_inside(at: Vector3) -> bool:
	return Vector2(at.x - global_position.x, at.z - global_position.z).length() <= tuning.outpost_radius


## delta seconds pass. in_front: every outpost before it has fallen, so it
## can be worn; one further back only strikes.
func tick(delta: float, allies: Array[AllyConstruct], taln: Taln, in_front: bool) -> void:
	if not is_standing():
		return
	rest_left = maxf(rest_left - delta, 0.0)
	var here: int = 0
	if in_front:
		for ally in allies:
			here += 1 if is_inside(ally.global_position) else 0
	open = here > 0
	on_taln = guard.threatens(allies, taln)
	guard.tick(delta, allies, taln)
	_wear(here * tuning.outpost_ally_wear * delta)
	_tint()


## A landing at at, falling at fall_speed. Returns what it wore.
## A falling star's counts for worth landings, and the rest between two
## doesn't stop it (spec v1.42).
func land(at: Vector3, fall_speed: float, worth: float = 1.0) -> float:
	if not is_standing() or not open or (rest_left > 0.0 and worth <= 1.0) or not is_inside(at) \
			or fall_speed < tuning.outpost_land_min_speed:
		return 0.0
	var off: float = Vector2(at.x - global_position.x, at.z - global_position.z).length() / tuning.outpost_radius
	var amount: float = minf(tuning.outpost_land_wear * worth * lerpf(1.0, tuning.outpost_land_edge_share, off) \
			* clampf(fall_speed / tuning.outpost_land_full_speed, 0.0, 1.0), hp)
	rest_left = tuning.outpost_land_rest
	worked.emit(self, amount)
	_wear(amount)
	return amount


func _wear(amount: float) -> void:
	if amount <= 0.0 or not is_standing():
		return
	hp = maxf(hp - amount, 0.0)
	if not is_standing():
		open = false
		on_taln = false
		guard.rest()
		_tint()
		fell.emit(self)


func _tint() -> void:
	var up: bool = is_standing()
	_pillar_material.albedo_color = PALETTE.color(TINT_STANDING if up else TINT_FALLEN)
	var ring: StringName = TINT_SHUT if up else TINT_FALLEN
	if open:
		ring = TINT_HELD if rest_left > 0.0 else TINT_OPEN
	_ring_material.albedo_color = PALETTE.color(ring)
	var height: float = lerpf(HEIGHT * 0.4, HEIGHT, health_share()) if up else FALLEN_HEIGHT
	_pillar.scale.y = height
	_pillar.position.y = height * 0.5
