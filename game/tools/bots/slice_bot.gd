class_name SliceBot
extends KiteBot
## A scripted player for the Braize slice (P2-20), one Aspect per run. On top
## of KiteBot's habits (Returns, Welcome/Bank, investing, kiting, Draws):
## - answers the breaker drop and the bargain offer by taking the first;
## - heads for the current region's breaker site while exploring, kites
##   through the siege, then walks through the opened seal to the
##   next region (waypoints per tier, the open west way at Tier II);
## - kites when something is close, leaning toward the objective;
## - calls _act_kit() each tick for its Aspect's Surges (subclasses);
##   Unaspected keeps KiteBot's Settle habit.
## Bot habits are exports, not tuning. Add it as a child of the slice.

## Waypoints out of each tier's region once its breaker falls, in order (the
## Tier I passage at x 0; the Tier II west passage at x −108).
const EXIT_WAYPOINTS := {
	1: [Vector3(0.0, 0.0, 50.0), Vector3(0.0, 0.0, 34.0)],
	2: [Vector3(-108.0, 0.0, -34.0), Vector3(-108.0, 0.0, -52.0)],
}

@export var slice: BraizeSlice
@export var kit_menu: KitOfferMenu
@export var boon_menu: BoonOfferMenu
@export var awareness: Awareness

## Something within this distance means kite instead of walking the route.
@export var threat_radius: float = 7.0
## How hard the objective pulls while kiting.
@export var objective_gain: float = 0.6
## A waypoint counts as reached within this distance.
@export var waypoint_reach: float = 3.0

## What the bot did, for the report.
var kit_takes: int = 0
var boon_takes: int = 0
var kit_casts: int = 0
var _waypoint: int = 0
var _exit_tier: int = 0


func _physics_process(delta: float) -> void:
	if (catalysis and catalysis.is_open()) or (sequence and sequence.active):
		return
	_release_taps()
	if menu.is_open or (kit_menu and kit_menu.is_open) or (boon_menu and boon_menu.is_open):
		_tap(&"pick_1")
		return
	if get_tree().paused:
		return
	if taln.leveling.can_invest():
		_tap(&"invest")
		invests += 1
		_steer(Vector3.ZERO)
		return
	var nearest: Vector3 = swarm.find_nearest(taln.global_position, 1000.0)
	var nearest_dist: float = _flat(nearest - taln.global_position).length() if nearest != Vector3.INF else INF
	_act_kit(nearest, nearest_dist, delta)
	if _wants_draw():
		_tap(&"draw")
		draws += 1
	var objective: Vector3 = _objective()
	var to_goal: Vector3 = Vector3.ZERO
	if objective != Vector3.INF:
		to_goal = Vector3(objective.x - taln.global_position.x, 0.0, objective.z - taln.global_position.z)
	if nearest_dist < threat_radius:
		var dir: Vector3 = _kite_direction()
		if not to_goal.is_zero_approx():
			dir = (dir + to_goal.normalized() * objective_gain).normalized()
		_steer(_avoid(dir))
	elif not to_goal.is_zero_approx():
		_steer(_avoid(to_goal.normalized()))
	else:
		_steer(_avoid(_kite_direction()))


func _ready() -> void:
	super._ready()
	if kit_menu:
		kit_menu.closed.connect(func(_s: SkillDef) -> void: kit_takes += 1)
	if boon_menu:
		boon_menu.closed.connect(func(_b: BoonDef) -> void: boon_takes += 1)


## Override: the Aspect's Surges. The default keeps KiteBot's Settle habit
## when Settle is on the first binding.
func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	var first: SkillDef = taln.loadout.get_bound_surge(0)
	if first and first.id == &"settle":
		_try_settle(nearest, nearest_dist)


## Override: whether to Draw this tick. Default: off cooldown, Strain under the limit.
func _wants_draw() -> bool:
	return taln.toauma.draw_cooldown_left <= 0.0 and taln.toauma.strain < draw_strain_limit


## Where to walk: the site while exploring; nowhere in particular during
## the siege (it counts down wherever Taln is, so the bot just kites); the
## next waypoint out once the breaker has fallen.
func _objective() -> Vector3:
	if slice == null or slice.current == null:
		return Vector3.INF
	match slice.state:
		BraizeSlice.State.SIEGE:
			return Vector3.INF
		BraizeSlice.State.FALLEN:
			var tier: int = slice.current.tier
			if tier != _exit_tier:
				_exit_tier = tier
				_waypoint = 0
			var route: Array = EXIT_WAYPOINTS.get(tier, [])
			while _waypoint < route.size() and _flat((route[_waypoint] as Vector3) - taln.global_position).length() < waypoint_reach:
				_waypoint += 1
			return route[_waypoint] if _waypoint < route.size() else Vector3.INF
	return slice.current.site.global_position


## Turns the camera so its forward (and Surges' camera-forward aim) points at point.
func _face(point: Vector3) -> void:
	var to: Vector3 = point - taln.global_position
	if Vector2(to.x, to.z).length() > 0.01:
		camera_rig.rotation.y = atan2(-to.x, -to.z)


## Taps the Surge on binding index if it's bound and ready. Returns whether it tapped.
func _cast(index: int) -> bool:
	var surge: SurgeBehavior = taln.loadout.get_surge_behavior(index)
	if surge == null or not surge.is_ready():
		return false
	_tap(Loadout.SURGE_ACTIONS[index])
	kit_casts += 1
	return true
