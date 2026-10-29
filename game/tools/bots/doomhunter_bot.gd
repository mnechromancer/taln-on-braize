class_name DoomhunterBot
extends SliceBot
## Plays the Doomhunter on the slice (P2-20): locks the nearest commander in
## reach (the lock_target action), walks at it while locked, and Lunges
## (Surge 1) once it's within the hunt; later Surges (Scatter, Pitfall) go at
## the lock too. Shade (stealth on) never Draws while seen; Bastion kites
## tighter.

@export var stealth: bool = false
## Walk at the locked commander until this close.
@export var close_to: float = 5.0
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
	if lunge and lunge.hunted() != null and _cast(0):
		return
	for index in range(1, Loadout.SURGE_ACTIONS.size()):
		if _cast(index):
			return


func _objective() -> Vector3:
	if camera_rig.is_locked():
		var lock: Vector3 = camera_rig.lock_position()
		if _flat(lock - taln.global_position).length() > close_to:
			return lock
	return super._objective()


func _wants_draw() -> bool:
	if stealth and awareness and awareness.state == Awareness.State.SEEN:
		return false
	return super._wants_draw()
