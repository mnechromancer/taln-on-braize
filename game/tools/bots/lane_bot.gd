class_name LaneBot
extends MeteorBot
## Plays Meteor on the lane map (P2-33): a plain policy, to see whether a run
## can be held at all, not to tune by. While any walker is within defend_lead
## of the Well it walks at the one nearest the Well and Heaves onto packs on
## the way (MeteorBot); otherwise it follows the constructs to the outpost in
## front and Heaves onto it while it is open, and once none stands holds the
## breaker's site. With rush it goes straight to the breaker and stays there. It walks around the high ground through
## the court, never over it.

## Walkers nearer the Well than this are answered before any breaker.
@export var defend_lead: float = 55.0
## Where the lanes open into the court (z), and how far past it to turn.
@export var court_z: float = 16.0
@export var court_margin: float = 6.0
## How far off a lane's line (x) still counts as on it.
@export var lane_slack: float = 9.0

## How far ahead of a pack, toward the Well, a Heave is aimed, and Heave's binding.
@export var lead_distance: float = 4.5
@export var heave_binding: int = 1

## Straight to the breaker, whatever stands before it.
@export var rush: bool = false
## How far from an outpost it waits for the constructs, out of its strikes.
@export var wait_distance: float = 14.0

## The outpost it is in the air toward: it steers for that until it lands.
var _shot_at := Vector3.INF

var heaves: int = 0
var lanes: LaneMap


func _ready() -> void:
	super._ready()
	lanes = slice as LaneMap
	taln.landed.connect(func(_speed: float, _at: Vector3) -> void: _shot_at = Vector3.INF)
	# Lane walkers go for the Well, not for him: nothing to kite or flee.
	threat_radius = 0.0


## Heave at where the pack will be when he lands: walkers keep walking.
func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	if _land_on_outpost():
		return
	if taln.airborne or nearest == Vector3.INF or nearest_dist > heave_trigger + lead_distance:
		return
	var heave: SurgeBehavior = taln.loadout.get_surge_behavior(heave_binding)
	if heave == null or not heave.is_ready() or swarm.query_count_in_radius(nearest, 4.0) < min_pack:
		return
	var to_well: Vector3 = lanes.well_position - nearest
	to_well.y = 0.0
	var aim: Vector3 = nearest + to_well.normalized() * lead_distance
	_face(aim)
	camera_rig.set_cursor_world(aim)
	if _cast(heave_binding):
		heaves += 1


func _front() -> LaneOutpost:
	return lanes.front_outpost(lanes.current) if lanes and lanes.current and not rush else null


## Heave onto the open outpost in front, from within a plain Heave.
func _land_on_outpost() -> bool:
	var post: LaneOutpost = _front()
	if post == null or not post.open or post.rest_left > 0.0 or taln.airborne \
			or _flat(post.global_position - taln.global_position).length() > heave_trigger:
		return false
	_face(post.global_position)
	camera_rig.set_cursor_world(post.global_position)
	if not _cast(heave_binding):
		return false
	_shot_at = post.global_position
	heaves += 1
	return true


func _objective() -> Vector3:
	if lanes == null:
		return Vector3.INF
	if _shot_at != Vector3.INF and taln.airborne:
		return _shot_at
	if rush:
		return lanes.current.site.global_position if lanes.current else Vector3.INF
	var well: Vector3 = lanes.well_position
	var threat: Vector3 = swarm.find_nearest(well, 1000.0)
	if threat != Vector3.INF and _flat(threat - well).length() <= defend_lead:
		return _route(threat)
	var post: LaneOutpost = _front()
	if post:
		var back: Vector3 = well - post.global_position
		back.y = 0.0
		return post.global_position + back.normalized() * (heave_trigger * 0.8 if post.open else wait_distance)
	var best: Region = null
	for lane in lanes.standing_lanes():
		if best == null or lanes.hold_left[lane] < lanes.hold_left[best]:
			best = lane
	return _route(best.site.global_position) if best else Vector3.INF


## The next point on the way to target: straight there on the same lane or
## across the court, otherwise down to the court and along it first.
func _route(target: Vector3) -> Vector3:
	var at: Vector3 = taln.global_position
	var turn_z: float = court_z + court_margin
	if absf(at.x - target.x) <= lane_slack or (at.z >= court_z and target.z >= court_z):
		return target
	if at.z < turn_z - 1.0:
		# Still on a lane: south to the court, along the lane's own line.
		return Vector3(_lane_x(at.x), 0.0, turn_z)
	return Vector3(target.x, 0.0, turn_z)


func _lane_x(x: float) -> float:
	var best: float = x
	var best_d: float = INF
	for lane in lanes.regions:
		var d: float = absf(lane.site.global_position.x - x)
		if d < best_d:
			best_d = d
			best = lane.site.global_position.x
	return best
