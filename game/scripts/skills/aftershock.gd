class_name Aftershock
extends SkillBehavior
## Aftershock, a Meteor Weapon (Stoneward; P2-19 placeholder): every landing
## at min_speed or faster roots everything within radius for duration and
## strikes it for Kinetic damage. It fires on landings, not on a timer.
##
## level_params keys: min_speed (m/s), radius (m), duration (s), damage.

signal shook(at: Vector3, hits: int)

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time
	taln.landed.connect(_on_landed)


func _on_landed(fall_speed: float, at: Vector3) -> void:
	var swarm: SwarmServer = taln.loadout.swarm
	var p: Dictionary = params()
	if swarm == null or fall_speed < p.min_speed:
		return
	swarm.apply_root_in_cone(at, Vector3.FORWARD, 360.0, p.radius, p.duration)
	var hits: int = swarm.apply_damage_in_radius(at, p.radius, p.damage, Damage.Type.KINETIC)
	_flash.show_at(at, p.radius)
	shook.emit(at, hits)
