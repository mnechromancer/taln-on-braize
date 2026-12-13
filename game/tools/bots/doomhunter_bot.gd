class_name DoomhunterBot
extends SliceBot
## Plays the Doomhunter on the slice (P2-20): locks the nearest commander in
## reach (the lock_target action), closes to a share of Lunge's hunt range
## while locked (P2-25: not into the faster escort, and not at all under
## retreat_health), and Lunges (Surge 1) once it's within the hunt; later Surges (Scatter, Pitfall) go at
## the lock too. Shade (stealth on) never Draws while seen; Bastion kites
## tighter.

@export var stealth: bool = false
## Close on the locked commander to this share of Lunge's hunt range (P2-25).
@export_range(0.1, 1.0, 0.05) var stand_off: float = 0.6
## Seconds between lock presses, so one press lands before the next.
@export var lock_wait: float = 0.5

var locks: int = 0
var _lock_left: float = 0.0


func _ready() -> void:
	super._ready()
	if not stealth:
		kite_radius = 8.0


func _act_kit(_nearest: Vector3, _nearest_dist: float, delta: float) -> void:
	_lock_left -= delta
	if not camera_rig.is_locked():
		var commander: Vector3 = slice.nearest_commander()
		var reach: float = camera_rig.profile.lock_range * camera_rig.lock_range_mult if camera_rig.profile else 0.0
		if _lock_left <= 0.0 and commander != Vector3.INF and _flat(commander - taln.global_position).length() < reach:
			_tap(&"lock_target")
			_lock_left = lock_wait
			locks += 1
		return
	var lunge: Lunge = taln.loadout.get_behavior(&"lunge") as Lunge
	# Lunge binds to the Move button on the shared loop (spec v1.14 #6).
	var lunge_at: int = taln.loadout.surge_bindings.find(lunge.skill) if lunge else -1
	if lunge and lunge.hunted() != null and _cast(lunge_at):
		return
	for index in Loadout.SURGE_ACTIONS.size():
		if index != lunge_at and _cast(index):
			return


## Commanders are its prey while Health holds; hurt, it steers clear like the rest.
func _commander_weight() -> float:
	return 0.0 if taln.health.current >= taln.health.tuning.max_health * retreat_health else commander_weight


func _objective() -> Vector3:
	var lunge: Lunge = taln.loadout.get_behavior(&"lunge") as Lunge
	if camera_rig.is_locked() and lunge and taln.health.current >= taln.health.tuning.max_health * retreat_health:
		var lock: Vector3 = camera_rig.lock_position()
		if _flat(lock - taln.global_position).length() > lunge.params().hunt_range * stand_off:
			return lock
	return super._objective()


func _wants_draw() -> bool:
	if stealth and awareness and awareness.state == Awareness.State.SEEN:
		return false
	return super._wants_draw()
