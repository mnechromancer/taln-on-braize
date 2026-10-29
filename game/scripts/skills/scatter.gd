class_name Scatter
extends SurgeBehavior
## Scatter, a Doomhunter Surge (Stoneward, Tension; P2-19 placeholder): the
## ground bursts under the locked (or nearest) commander within range,
## striking everything within radius for Kinetic damage and throwing it
## outward: it strips the escort off the head. With no commander in range
## it bursts distance meters along the aim. Overcharge scales the damage and
## the throw.
##
## level_params keys: range (m), distance (m), radius (m), damage, knockback (force).

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func _aim_range() -> float:
	return params().distance


func _fire(origin: Vector3, direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null:
		return 0
	var p: Dictionary = params()
	var at: Vector3 = hunt_target(p.range)
	if at == Vector3.INF:
		at = origin + direction * p.distance
	var hits: int = swarm.apply_damage_in_radius(at, p.radius, p.damage * magnitude, Damage.Type.KINETIC)
	swarm.apply_impulse_in_radius(at, p.radius, p.knockback * magnitude)
	_flash.show_at(at, p.radius)
	return hits
