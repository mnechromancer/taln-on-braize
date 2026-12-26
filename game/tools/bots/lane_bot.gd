class_name LaneBot
extends MeteorBot
## Plays Meteor on the lane map (P2-33): a plain policy, to see whether a run
## can be held at all, not to tune by. While any walker is within defend_lead
## of the Well it walks at the one nearest the Well and Heaves onto packs on
## the way (MeteorBot); otherwise it follows the constructs to the outpost in
## front and Heaves onto it while it is open, and once none stands holds the
## breaker's site. With builds it first raises the setups of those kinds, the
## ones the next wave calls for before the others, and mends them, whenever
## no walker is within build_lead of the Well. With rush it goes straight to
## the breaker and stays there. It walks around the high ground through the
## court, never over it. With far_from it also throws himself across the lane,
## holding Heave until the shot reaches: onto a setup spot, onto a crowd on its
## way to the Well, or onto an open outpost.

## What it takes a walker's pace to be when it leads one with a far throw (m/s).
## How many a falling star has to be worth, and the seconds it takes to land.
const STAR_CROWD := 14
const STAR_FLIGHT := 2.2
const WALK_SPEED := 3.8

## Walkers nearer the Well than this are answered before any breaker.
@export var defend_lead: float = 55.0
## The same once no outpost stands: the breaker is worth leaving the lane for.
@export var siege_lead: float = 25.0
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

## The kinds of setup it raises (SetupSpot.Kind), and to which level.
@export var builds: Array[int] = []
@export var build_level: int = 3
@export var build_lead: float = 35.0
## Only spots this far from the Well, nearest and farthest: what a choice of spot is worth.
@export var build_zone: Vector2 = Vector2(0.0, 1000.0)

## What is at least this far off gets a charged Heave (0: never), and how big a
## crowd has to be for one, unless it is within far_near of the Well.
@export var far_from: float = 0.0
@export var far_pack: int = 6
@export var far_near: float = 30.0
## It lets go after this long, reached or not.
@export var far_hold_max: float = 6.0

## Where the charge it is holding should land, and for how long it has held.
var _far_at := Vector3.INF
var _far_held: float = 0.0
var _star_aim: bool = false
var far_throws: int = 0
var stars: int = 0

## The outpost or setup spot it is in the air toward: it steers for that until it lands.
var _shot_at := Vector3.INF

var heaves: int = 0
var lanes: LaneMap


func _ready() -> void:
	super._ready()
	lanes = slice as LaneMap
	taln.landed.connect(func(_speed: float, _at: Vector3) -> void: _shot_at = Vector3.INF)
	# Lane walkers go for the Well, not for him: nothing to kite or flee.
	threat_radius = 0.0
	# A tapped Heave has no Strain of its own, but some bargains put it on every
	# cast, and nothing takes it off in a run: with the slice's budget he
	# stopped throwing for good at 9 (spec v1.30).
	strain_budget = INF


## Heave at where the pack will be when he lands: walkers keep walking.
func _act_kit(nearest: Vector3, nearest_dist: float, delta: float) -> void:
	if _throw_far(delta):
		return
	if _land_on_spot() or _land_on_outpost() or _land_on_breaker():
		return
	if taln.airborne or nearest == Vector3.INF or nearest_dist > heave_trigger + lead_distance:
		return
	var heave: SurgeBehavior = taln.loadout.get_surge_behavior(heave_binding)
	if heave == null or not heave.is_ready():
		return
	# A few near the Well are worth a landing too: a brute comes alone.
	var pressed: bool = _flat(nearest - lanes.well_position).length() <= defend_lead
	if swarm.query_count_in_radius(nearest, 4.0) < (1 if pressed else min_pack):
		return
	var to_well: Vector3 = lanes.well_position - nearest
	to_well.y = 0.0
	var aim: Vector3 = nearest + to_well.normalized() * lead_distance
	_face(aim)
	camera_rig.set_cursor_world(aim)
	if _cast(heave_binding):
		heaves += 1


## The setup spot to land on next; null while the Well is pressed or none needs it.
func _spot() -> SetupSpot:
	if builds.is_empty() or lanes == null:
		return null
	var threat: Vector3 = swarm.find_nearest(lanes.well_position, build_lead)
	if threat != Vector3.INF:
		return null
	# An open outpost comes before everything but what the next wave calls for.
	var post: LaneOutpost = _front()
	if post == null:
		return null  # Nothing left to do but hold the breaker.
	var busy: bool = post.open
	var best: SetupSpot = null
	var best_score: float = INF
	for spot in lanes.spots:
		if not (spot.kind in builds) or spot.rest_left > 1.0 \
				or (spot.level >= build_level and spot.health_share() > 0.5):
			continue
		var out: float = _flat(spot.global_position - lanes.well_position).length()
		if out < build_zone.x or out > build_zone.y:
			continue
		if busy and (spot.level > 0 or not spot.wanted):
			continue
		# From the Well outward: a setup past the front stands alone.
		var score: float = out + spot.level * 30.0 \
				- (15.0 if spot.wanted and spot.level == 0 else 0.0)
		if score < best_score:
			best_score = score
			best = spot
	return best


func _land_on_spot() -> bool:
	var spot: SetupSpot = _spot()
	if spot == null or taln.airborne or spot.rest_left > 0.0:
		return false
	return _throw_at(spot.global_position)


func _front() -> LaneOutpost:
	return lanes.front_outpost(lanes.current) if lanes and lanes.current and not rush else null


## Heave onto the open outpost in front, from within a plain Heave.
func _land_on_outpost() -> bool:
	var post: LaneOutpost = _front()
	if post == null or not post.open or post.rest_left > 0.0 or taln.airborne:
		return false
	return _throw_at(post.global_position)


## Heave onto a breaker that walks (spec v1.45), where it will be. With the
## swarm on him he answers that first, unless it is near the Well.
func _land_on_breaker() -> bool:
	var risen: RisenBreaker = lanes.risen(lanes.current) if lanes and lanes.current else null
	if risen == null or taln.airborne:
		return false
	var ahead: Vector3 = lanes.well_position - risen.global_position
	ahead.y = 0.0
	return _throw_at(risen.global_position + ahead.normalized() * risen.pace)


## A plain Heave onto at, when it is in reach.
func _throw_at(at: Vector3) -> bool:
	if _flat(at - taln.global_position).length() > heave_trigger:
		return false
	_face(at)
	camera_rig.set_cursor_world(at)
	if not _cast(heave_binding):
		return false
	_shot_at = at
	heaves += 1
	return true


## Holds a charge at _far_at until the shot reaches it, then lets go. True
## while it holds one.
func _throw_far(delta: float) -> bool:
	var heave := taln.loadout.get_behavior(&"heave") as Heave
	if heave == null or (far_from <= 0.0 and not heave.star_ready and _far_at == Vector3.INF):
		return false
	if _far_at == Vector3.INF:
		if not heave.is_ready():
			return false
		_star_aim = heave.star_ready
		var at: Vector3 = _star_target() if _star_aim else _far_target(heave)
		if at == Vector3.INF or (not _star_aim and _flat(at - taln.global_position).length() < far_from):
			return false
		_far_at = at
		_far_held = 0.0
		_hold(true)
	_far_held += delta
	camera_rig.set_cursor_world(_far_at)
	var reached: bool = heave.is_aiming() \
			and heave.aim_reach >= _flat(_far_at - taln.global_position).length() - 0.5
	if reached or taln.airborne or taln.frozen or _far_held > far_hold_max:
		_hold(false)
		if reached:
			_shot_at = _far_at
			far_throws += 0 if _star_aim else 1
			stars += 1 if _star_aim else 0
			heaves += 1
		_far_at = Vector3.INF
		return reached
	return true


## Where a falling star (spec v1.42) is worth throwing: an open outpost, or
## the thickest of the swarm on the lane, where it will have walked to.
func _star_target() -> Vector3:
	var post: LaneOutpost = _front()
	if post and post.open:
		return post.global_position
	var best := Vector3.INF
	var most: int = STAR_CROWD - 1
	var from: Vector3 = lanes.well_position
	var to: Vector3 = lanes.current.site.global_position
	for i in 13:
		var at: Vector3 = from.lerp(to, i / 12.0)
		var here: int = swarm.query_count_in_radius(at, lanes.lane_tuning.star_radius)
		if here > most:
			most = here
			best = at
	if best == Vector3.INF:
		return best
	var home: Vector3 = from - best
	home.y = 0.0
	return best + home.limit_length(WALK_SPEED * STAR_FLIGHT)


func _far_target(heave: Heave) -> Vector3:
	var spot: SetupSpot = _spot()
	if spot and spot.rest_left <= 0.0:
		return spot.global_position
	var well: Vector3 = lanes.well_position
	var threat: Vector3 = swarm.find_nearest(well, defend_lead)
	if threat != Vector3.INF and (_flat(threat - well).length() <= far_near
			or swarm.query_count_in_radius(threat, 5.0) >= far_pack):
		# Where they will be once the shot has charged and flown.
		var reach: float = _flat(threat - taln.global_position).length()
		var wait: float = (sqrt(heave.charge_rate ** 2 + 2.0 * heave.charge_accel * reach) - heave.charge_rate) \
				/ heave.charge_accel + 2.0 * sqrt(2.0 * heave.apex_for(reach) / taln.tuning.gravity)
		var home: Vector3 = well - threat
		home.y = 0.0
		return threat + home.limit_length(WALK_SPEED * wait)
	var post: LaneOutpost = _front()
	if post and post.open and post.rest_left <= 0.0:
		return post.global_position
	return Vector3.INF


func _hold(down: bool) -> void:
	var event := InputEventAction.new()
	event.action = Loadout.SURGE_ACTIONS[heave_binding]
	event.pressed = down
	Input.parse_input_event(event)


func _objective() -> Vector3:
	if lanes == null:
		return Vector3.INF
	if _far_at != Vector3.INF:
		return taln.global_position
	if _shot_at != Vector3.INF and taln.airborne:
		return _shot_at
	if rush:
		return lanes.current.site.global_position if lanes.current else Vector3.INF
	var spot: SetupSpot = _spot()
	if spot:
		return _route(spot.global_position)
	var well: Vector3 = lanes.well_position
	var post: LaneOutpost = _front()
	var threat: Vector3 = swarm.find_nearest(well, 1000.0)
	if threat != Vector3.INF and _flat(threat - well).length() <= (defend_lead if post else siege_lead):
		return _route(threat)
	if post:
		var back: Vector3 = well - post.global_position
		back.y = 0.0
		return post.global_position + back.normalized() * (heave_trigger * 0.8 if post.open else wait_distance)
	var risen: RisenBreaker = lanes.risen(lanes.current)
	if risen:
		# On the Well's side of it, a throw away.
		var home: Vector3 = well - risen.global_position
		home.y = 0.0
		return _route(risen.global_position + home.normalized() * heave_trigger * 0.8)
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
