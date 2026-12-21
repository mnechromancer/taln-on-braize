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
## Survival (P2-25), so its cycles measure pace rather than how fast a
## careless bot dies:
## - when something is within threat_radius it picks the emptiest open way
##   among escape_samples headings (crowd ahead counted, closed ground
##   skipped, and a heading into a commander's aura weighed by
##   commander_weight: its crowd outruns Taln), leaning toward the
##   objective only while Health holds above retreat_health;
## - Shoulders out when a crowd is on top of it;
## - keeps Strain under strain_budget with its Surges (the last Notice pack
##   stays until killed) and Draws only when the Draw won't cross the next
##   Notice.
## Collecting (P2-32): a player walks through what a break dropped, so the
## bot does too. Every collect_every seconds it finds the nearest mote
## waiting on the ground within collect_radius that the swarm isn't standing
## on (collect_crowd within collect_clear_radius); while there is one and Health
## holds above retreat_health, that mote replaces the objective (pulling by
## collect_gain while kiting). Off by default (run_bot's --collect): in the
## first sweeps it died more and earned little more, so the pace numbers
## still come from the bot that picks up only what lies on its way.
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
@export var motes: MoteServer
## Collecting (P2-32).
@export var collects: bool = false
@export var collect_radius: float = 10.0
@export var collect_gain: float = 1.0
## A mote with more than collect_crowd enemies within collect_clear_radius is left for later.
@export var collect_clear_radius: float = 3.0
@export var collect_crowd: int = 2
@export var collect_every: float = 0.25

## Something within this distance means kite instead of walking the route.
@export var threat_radius: float = 7.0
## How hard the objective pulls while kiting.
@export var objective_gain: float = 0.6
## A waypoint counts as reached within this distance.
@export var waypoint_reach: float = 3.0
## Survival (P2-25).
@export var escape_samples: int = 12
## Crowd counted this far ahead of each heading, within escape_radius of it.
@export var escape_look: float = 5.0
@export var escape_radius: float = 4.0
## Below this share of Health the objective stops pulling while threatened.
@export_range(0.0, 1.0, 0.05) var retreat_health: float = 0.4
## Shoulder out when at least shoulder_crowd enemies are within shoulder_trigger.
@export var shoulder_trigger: float = 2.5
@export var shoulder_crowd: int = 3
## Surges never take Strain to this (the 9 Notice pack stays until killed).
@export var strain_budget: float = 9.0
## A heading whose point ahead is within commander_avoid of a commander
## counts this many enemies more (0: commanders are the bot's prey).
@export var commander_weight: float = 12.0
@export var commander_avoid: float = 12.0

## What the bot did, for the report.
var kit_takes: int = 0
var boon_takes: int = 0
var kit_casts: int = 0
var shoulders: int = 0
var _waypoint: int = 0
var _exit_tier: int = 0
var _mote_at: Vector3 = Vector3.INF
var _mote_left: float = 0.0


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
	var health: float = taln.health.current / taln.health.tuning.max_health
	var mote: Vector3 = _mote_target(delta) if health >= retreat_health else Vector3.INF
	if mote != Vector3.INF:
		to_goal = Vector3(mote.x - taln.global_position.x, 0.0, mote.z - taln.global_position.z)
	if nearest_dist < threat_radius:
		var gain: float = collect_gain if mote != Vector3.INF else objective_gain
		var pull: float = gain * health if health >= retreat_health else 0.0
		var dir: Vector3 = _escape_direction(to_goal, pull)
		_steer(dir)
		if nearest_dist < shoulder_trigger and taln.shoulder.is_ready() 				and swarm.query_count_in_radius(taln.global_position, shoulder_trigger) >= shoulder_crowd:
			_tap(&"shoulder")
			shoulders += 1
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
	var toauma: Toauma = taln.toauma
	if first and first.id == &"settle" 			and toauma.strain + toauma.tuning.surge_strain_per_25 * first.investiture_cost / 25.0 < strain_budget:
		_try_settle(nearest, nearest_dist)


## Override: whether to Draw this tick. Default: off cooldown, Strain under
## the limit, and the Draw's Strain doesn't reach the next Notice.
func _wants_draw() -> bool:
	var toauma: Toauma = taln.toauma
	return toauma.draw_cooldown_left <= 0.0 and toauma.strain < draw_strain_limit 			and toauma.strain + toauma.tuning.draw_strain < _next_notice()


## Override: how hard commanders' auras push the escape away.
func _commander_weight() -> float:
	return commander_weight


## The next Notice threshold above the current Strain (INF past the last).
func _next_notice() -> float:
	for threshold: float in taln.toauma.tuning.notice_thresholds:
		if threshold > taln.toauma.strain:
			return threshold
	return INF


## The emptiest open heading out of here: fewest enemies around the point
## escape_look ahead (and twice the weight close by), closed ground ruled
## out, ties broken toward to_goal by pull.
func _escape_direction(to_goal: Vector3, pull: float) -> Vector3:
	var p: Vector3 = taln.global_position
	var goal: Vector3 = to_goal.normalized() if not to_goal.is_zero_approx() else Vector3.ZERO
	var best: Vector3 = Vector3.ZERO
	var best_score: float = INF
	var commander: Vector3 = slice.nearest_commander() if slice and _commander_weight() > 0.0 else Vector3.INF
	for k in escape_samples:
		var dir: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * k / escape_samples)
		var near: Vector3 = p + dir * lookahead
		var ahead: Vector3 = p + dir * escape_look
		if ground.is_blocked_at(near.x, near.z) or ground.is_blocked_at(ahead.x, ahead.z):
			continue
		var score: float = swarm.query_count_in_radius(ahead, escape_radius) 				+ 2.0 * swarm.query_count_in_radius(p + dir * 2.0, 2.0) - pull * dir.dot(goal)
		if commander != Vector3.INF and _flat(commander - ahead).length() < commander_avoid:
			score += _commander_weight()
		if score < best_score:
			best_score = score
			best = dir
	return best if not best.is_zero_approx() else _avoid(_kite_direction())


## The nearest mote waiting on the ground within collect_radius, looked up
## every collect_every seconds; Vector3.INF when there is none (or the bot
## doesn't collect).
func _mote_target(delta: float) -> Vector3:
	if not collects or motes == null:
		return Vector3.INF
	_mote_left -= delta
	if _mote_left > 0.0:
		return _mote_at
	_mote_left = collect_every
	_mote_at = Vector3.INF
	if motes.get_count() == 0:
		return _mote_at
	var p: Vector3 = taln.global_position
	var best: float = collect_radius
	for i in motes.capacity:
		if not motes.is_mote_alive(i) or motes.is_mote_flying(i):
			continue
		var at: Vector3 = motes.get_mote_position(i)
		var d: float = Vector2(at.x - p.x, at.z - p.z).length()
		if d < best and not ground.is_blocked_at(at.x, at.z) \
				and swarm.query_count_in_radius(at, collect_clear_radius) <= collect_crowd:
			best = d
			_mote_at = at
	return _mote_at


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


## Taps the Surge on binding index if it's bound and ready and its Strain
## stays under strain_budget. Returns whether it tapped.
func _cast(index: int) -> bool:
	var surge: SurgeBehavior = taln.loadout.get_surge_behavior(index)
	if surge == null or not surge.is_ready():
		return false
	var toauma: Toauma = taln.toauma
	if toauma.strain + toauma.tuning.surge_strain_per_25 * surge.skill.investiture_cost / 25.0 >= strain_budget:
		return false
	_tap(Loadout.SURGE_ACTIONS[index])
	kit_casts += 1
	return true
