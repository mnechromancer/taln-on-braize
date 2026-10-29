class_name RampartPulse
extends SkillBehavior
## Rampart Pulse, an Earthshaper Weapon (Stoneward; P2-19 placeholder):
## every interval, each standing structure strikes everything within radius
## of itself for Kinetic damage. Nothing standing, nothing struck: the kit's
## damage lives in its stone.
##
## level_params keys: damage, interval (s), radius (m).

signal pulsed(structures: int, hits: int)

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var swarm: SwarmServer = taln.loadout.swarm
	var structures: Structures = taln.loadout.structures
	if cooldown_left > 0.0 or swarm == null or structures == null:
		return
	var standing: Array[Structure] = structures.standing()
	if standing.is_empty():
		return
	var p: Dictionary = params()
	var hits: int = 0
	for structure: Structure in standing:
		hits += swarm.apply_damage_in_radius(structure.global_position, p.radius, p.damage, Damage.Type.KINETIC)
	_flash.show_at(standing[-1].global_position, p.radius)
	cooldown_left = p.interval
	pulsed.emit(standing.size(), hits)
