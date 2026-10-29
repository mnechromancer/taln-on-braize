class_name Miasma
extends SkillBehavior
## Miasma, a Plaguebringer Weapon (Ashynite; P2-19 placeholder): a slow
## haze around Taln. Anything that stays within radius of him for dwell
## seconds is infected. It samples the swarm every tick seconds; leaving the
## haze resets an enemy's time in it.
##
## level_params keys: radius (m), dwell (s), tick (s).

signal infected(count: int)

## Seconds each swarm slot has spent in the haze, by slot.
var _dwell: Dictionary[int, float] = {}


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	var swarm: SwarmServer = taln.loadout.swarm
	if cooldown_left > 0.0 or swarm == null:
		return
	var p: Dictionary = params()
	cooldown_left = p.tick
	var origin: Vector3 = taln.global_position
	var inside: Dictionary[int, float] = {}
	var count: int = 0
	for slot in swarm.get_capacity():
		if not swarm.is_enemy_alive(slot) or swarm.is_enemy_infected(slot):
			continue
		var at: Vector3 = swarm.get_enemy_position(slot)
		if Vector2(at.x - origin.x, at.z - origin.z).length() > p.radius:
			continue
		var time: float = _dwell.get(slot, 0.0) + p.tick
		if time >= p.dwell - 0.0001:
			count += swarm.infect_in_radius(at, 0.05)
		else:
			inside[slot] = time
	_dwell = inside
	if count > 0:
		infected.emit(count)


## Time a slot has spent in the haze (checks).
func dwell_of(slot: int) -> float:
	return _dwell.get(slot, 0.0)
