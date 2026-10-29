class_name Pitfall
extends SurgeBehavior
## Pitfall, a Doomhunter Surge (Stoneward, Cohesion; P2-19 placeholder): the
## ground gives way around the locked (or nearest) commander within range,
## rooting everything within radius for the duration (Overcharge lengthens
## it), the commander included. With no commander in range it opens distance
## meters along the aim.
##
## level_params keys: range (m), distance (m), radius (m), duration (s).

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
	var rooted: int = swarm.apply_root_in_cone(at, Vector3.FORWARD, 360.0, p.radius, p.duration * magnitude)
	_flash.show_at(at, p.radius)
	return rooted
