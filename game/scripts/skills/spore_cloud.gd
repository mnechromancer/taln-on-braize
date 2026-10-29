class_name SporeCloud
extends SurgeBehavior
## Spore Cloud, a Plaguebringer Surge (Ashynite; P2-19 placeholder): a
## cloud distance meters along the aim (at the cursor, if there is one) that
## infects everything within radius every tick seconds for the duration, so
## what walks in later catches it too. Overcharge widens it.
##
## level_params keys: distance (m), radius (m), duration (s), tick (s).

signal infected(count: int)

@export var flash_color: Color = Color("#7FE3D6")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

## Each standing cloud: [center, radius, seconds left, seconds to its next tick].
var clouds: Array[Array] = []

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func _physics_process(delta: float) -> void:
	super(delta)
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null or clouds.is_empty():
		return
	var p: Dictionary = params()
	var count: int = 0
	for cloud: Array in clouds:
		cloud[2] -= delta
		cloud[3] -= delta
		if cloud[3] <= 0.0:
			cloud[3] += p.tick
			count += swarm.infect_in_radius(cloud[0], cloud[1])
			_flash.show_at(cloud[0], cloud[1])
	clouds.assign(clouds.filter(func(c: Array) -> bool: return c[2] > 0.0))
	if count > 0:
		infected.emit(count)


func _aim_range() -> float:
	var p: Dictionary = params()
	return p.distance + p.radius


func _fire(origin: Vector3, direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	var p: Dictionary = params()
	var at: Vector3 = placement_point(origin, direction, p.distance)
	clouds.append([at, p.radius * magnitude, p.duration, 0.0])
	return 0
