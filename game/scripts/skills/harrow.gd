class_name Harrow
extends SkillBehavior
## Harrow, a Doomhunter Weapon (Stoneward; P2-19 placeholder): ranged
## strikes that hunt. When ready it strikes the camera's locked commander if
## it's within range (for lock_mult the damage), else the nearest elite
## within range, else the nearest enemy within range, for Kinetic damage in
## strike_radius, then waits the interval.
##
## level_params keys: damage, interval (s), range (m), strike_radius (m), lock_mult.

signal struck(at: Vector3, hits: int, locked: bool)

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var swarm: SwarmServer = taln.loadout.swarm
	if cooldown_left > 0.0 or swarm == null:
		return
	var p: Dictionary = params()
	var origin: Vector3 = taln.global_position
	var damage: float = p.damage
	var locked: bool = false
	var target: Vector3 = Vector3.INF
	var rig: CameraRig = taln.loadout.camera_rig
	if rig and rig.is_locked():
		var lock: Vector3 = rig.lock_position()
		if Vector2(lock.x - origin.x, lock.z - origin.z).length() <= p.range:
			target = lock
			damage *= p.lock_mult
			locked = true
	if target == Vector3.INF:
		target = swarm.find_nearest_of_tier(origin, p.range, SwarmType.TIER_ELITE)
	if target == Vector3.INF:
		target = swarm.find_nearest(origin, p.range)
	if target == Vector3.INF:
		return
	var hits: int = swarm.apply_damage_in_radius(target, p.strike_radius, damage, Damage.Type.KINETIC)
	cooldown_left = p.interval
	_flash.show_at(target, p.strike_radius)
	struck.emit(target, hits, locked)
