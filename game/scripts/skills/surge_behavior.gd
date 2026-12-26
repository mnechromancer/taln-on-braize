class_name SurgeBehavior
extends SkillBehavior
## Base for Surge behaviors (spec §2.5, §5, §7.3). Loadout calls try_cast()
## when the Surge's binding is pressed. A cast needs the cooldown finished and
## the Investiture cost affordable; it spends the cost, routes through Toa'uma
## (unless the Blade carries it), aims, and hands off to _fire(). Aim is the
## same for every input: camera-forward flattened onto the ground, then
## soft-locked toward the densest cluster in range.
##
## Through Toa'uma the cast adds Strain and may roll a side effect. The Surge
## applies its own: Overcharge (magnitude × overcharge_mult), Misfire (aim
## turned at random) and Echo (fires again echo_delay later, re-aimed, at
## magnitude 1, with no cost, Strain or roll).
##
## The shared loop (Design Doc §12, spec v1.12 #2, #4), for an Aspect with
## shared_loop: a Surge costs its cooldown only. A plain cast skips the gem
## (no Strain, no roll, no noise); an overcharged one (the binding held,
## Loadout) goes through Toa'uma at overcharge_mult, adding LoopTuning's
## Strain and rolling a side effect.

signal cast(direction: Vector3, hits: int, through_toa_uma: bool, effect: Toauma.Effect)
signal echoed(direction: Vector3, hits: int)

## Seconds until a pending Echo fires; 0 means none is pending.
var echo_left: float = 0.0
var _echo_through_toa_uma: bool = true


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	if echo_left > 0.0:
		echo_left -= delta
		if echo_left <= 0.0:
			echo_left = 0.0
			var direction: Vector3 = aim_direction()
			echoed.emit(direction, _fire(taln.global_position, direction, _echo_through_toa_uma, 1.0))


## Off cooldown and affordable (the shared loop: off cooldown).
func is_ready() -> bool:
	return cooldown_left <= 0.0 and (shared_loop() or taln.investiture.can_afford(skill.investiture_cost))


## The shared loop's hold, for a Surge that aims while held (Heave, spec
## v1.13 #12): at the overcharge threshold the Loadout calls begin_aim()
## instead of casting overcharged, and release_aim() when the binding is let
## go; the Surge decides there whether the cast is overcharged.
func holds_to_aim() -> bool:
	return false


func begin_aim() -> void:
	pass


func release_aim() -> void:
	pass


func is_aiming() -> bool:
	return false


## Closes the aim without casting.
func cancel_aim() -> void:
	pass


## The cycle's Aspect plays the shared loop (Design Doc §12).
func shared_loop() -> bool:
	return Cycle.director().aspect().shared_loop


## What a cast costs in Investiture: nothing on the shared loop.
func cost() -> float:
	return 0.0 if shared_loop() else skill.investiture_cost


## Toa'uma unless the skill is Blade-eligible and the Honorblade is held (spec §5.1).
func routes_through_toa_uma() -> bool:
	return not (skill.routing == SkillDef.Routing.BLADE_ELIGIBLE and taln.loadout.honorblade_held)


## Casts if ready. Returns false, spending nothing, otherwise. overcharged
## only counts on the shared loop (a held binding).
func try_cast(overcharged: bool = false) -> bool:
	if not is_ready() or (cost() > 0.0 and not taln.investiture.spend(cost())):
		return false
	cooldown_left = skill.cooldown
	var through_toa_uma: bool = routes_through_toa_uma()
	var effect: Toauma.Effect = Toauma.Effect.NONE
	if shared_loop():
		through_toa_uma = overcharged
		if overcharged:
			effect = taln.toauma.overcharge(not routes_through_toa_uma())
	elif through_toa_uma:
		effect = taln.toauma.use_for_surge(skill.investiture_cost)
	var direction: Vector3 = aim_direction()
	if effect == Toauma.Effect.MISFIRE:
		direction = taln.toauma.misfire(direction)
	var overcharging: bool = effect == Toauma.Effect.OVERCHARGE or (shared_loop() and overcharged)
	var magnitude: float = taln.toauma.tuning.overcharge_mult * taln.loadout.overcharge_magnitude_mult \
			if overcharging else 1.0
	# A bargain's push on every Surge (P2-16), and the Strain it asks for.
	magnitude *= taln.loadout.surge_magnitude_mult
	if taln.loadout.surge_strain_add > 0.0:
		taln.toauma.add_strain(taln.loadout.surge_strain_add)
	var hits: int = _fire(taln.global_position, direction, through_toa_uma, magnitude)
	if effect == Toauma.Effect.ECHO:
		echo_left = taln.toauma.tuning.echo_delay
		_echo_through_toa_uma = through_toa_uma
	cast.emit(direction, hits, through_toa_uma, effect)
	return true


## At the camera's lock, else at its free cursor (P2-17); otherwise
## camera-forward on the ground plane, soft-locked toward the densest cluster
## within _aim_range() (spec §7.3).
func aim_direction() -> Vector3:
	var rig: CameraRig = taln.loadout.camera_rig
	if rig:
		var at: Vector3 = rig.lock_position()
		if at == Vector3.INF and rig.cursor_point() != null:
			at = rig.cursor_point()
		if at != Vector3.INF:
			var flat := Vector3(at.x - taln.global_position.x, 0.0, at.z - taln.global_position.z)
			if flat.length() > 0.05:
				return flat.normalized()
	var forward: Vector3 = -taln.global_basis.z
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera:
		var look: Vector3 = -camera.global_basis.z
		forward = Basis(Vector3.UP, atan2(-look.x, -look.z)) * Vector3.FORWARD
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null:
		return forward
	var t: LoadoutTuning = taln.loadout.tuning
	return swarm.find_densest_direction(taln.global_position, forward, t.surge_soft_lock_half_angle_deg,
			_aim_range(), t.surge_soft_lock_sectors)


## Where a placed thing goes: at the free cursor, pulled in to distance from
## origin if it's farther; otherwise distance along direction. On the ground.
func placement_point(origin: Vector3, direction: Vector3, distance: float) -> Vector3:
	var at: Vector3 = origin + direction * distance
	var rig: CameraRig = taln.loadout.camera_rig
	if rig and rig.cursor_point() != null:
		var cursor: Vector3 = rig.cursor_point()
		var flat := Vector3(cursor.x - origin.x, 0.0, cursor.z - origin.z).limit_length(distance)
		at = origin + flat
	var structures: Structures = taln.loadout.structures
	if structures and structures.ground:
		at.y = structures.ground.get_surface_height_at(at.x, at.z)
	return at


## What a hunting Surge strikes (P2-19): the camera's locked commander if
## it's within reach, else the nearest commander within reach, else
## Vector3.INF.
func hunt_target(reach: float) -> Vector3:
	var origin: Vector3 = taln.global_position
	var rig: CameraRig = taln.loadout.camera_rig
	if rig and rig.is_locked():
		var lock: Vector3 = rig.lock_position()
		if Vector2(lock.x - origin.x, lock.z - origin.z).length() <= reach:
			return lock
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null:
		return Vector3.INF
	var best: Vector3 = Vector3.INF
	var best_dist: float = reach
	for slot: int in swarm.get_commander_slots():
		var at: Vector3 = swarm.get_enemy_position(slot)
		var d: float = Vector2(at.x - origin.x, at.z - origin.z).length()
		if d <= best_dist:
			best = at
			best_dist = d
	return best


## Override: how far the soft-lock looks for a cluster.
func _aim_range() -> float:
	return 0.0


## Override: the Surge's effect at this magnitude (1 normally, more when
## Overcharged). Returns how many enemies it hit.
func _fire(_origin: Vector3, _direction: Vector3, _through_toa_uma: bool, _magnitude: float) -> int:
	return 0
