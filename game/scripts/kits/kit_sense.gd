class_name KitSense
extends RefCounted
## What the kits he has put away know of him (P2-50, spec v1.65): the strip he
## aims along, where his camera stands, which way he walks and where he will
## come down. They ask before they do anything, so that nothing they do is in
## his way, and to see who matters most.

var tuning: KitAutoTuning = preload("res://data/tuning/kits/kit_auto_tuning.tres")

var _run: KitRun
var _landing: Dictionary = {}
var _landing_tick: int = -1
var _since_aimed: float = INF


func _init(of: KitRun) -> void:
	_run = of


## A kit that shoots is in his hand.
func shoots() -> bool:
	return _run.hand == _run.plague() or _run.hand == _run.summon()


## He is shooting now, or looks down the sight.
func aims() -> bool:
	return shoots() and (_run.plague().sighted or _run.hands.held(Kit.LEFT))


## He has shot or looked down the sight just now: whoever is in front of him is his.
func is_shooting() -> bool:
	return shoots() and _since_aimed < tuning.aim_seconds


## Every physics frame.
func step(delta: float) -> void:
	_since_aimed = 0.0 if aims() else _since_aimed + delta


## How far ahead of him, and how far to his right.
func ahead_and_aside(at: Vector3) -> Vector2:
	var look: Vector3 = KitTaln.way(_run.camera().yaw)
	var to: Vector3 = at - _run.taln().global_position
	return Vector2(to.x * look.x + to.z * look.z, to.z * look.x - to.x * look.z)


## The place that is this far ahead of him and to his right.
func spot(ahead: float, aside: float) -> Vector3:
	var look: Vector3 = KitTaln.way(_run.camera().yaw)
	var at: Vector3 = _run.taln().global_position + look * ahead + Vector3(-look.z, 0.0, look.x) * aside
	return _run.within_map(Vector3(at.x, 0.0, at.z), 0.8)


func lane_half_at(ahead: float) -> float:
	return tuning.lane_half + maxf(0.0, ahead) * tuning.lane_spread


## In the strip he aims along. Only from behind his shoulder: the map from
## above has none.
func in_lane(at: Vector3, wide: float = 1.0) -> bool:
	if _run.camera().view != KitCamera.View.BEHIND:
		return false
	var where: Vector2 = ahead_and_aside(at)
	return where.x > 0.0 and where.x < tuning.lane_far and absf(where.y) < lane_half_at(where.x) * wide


## A wall here would stand before his eyes: where the camera is, or close in front of him.
func in_view(at: Vector3) -> bool:
	if _run.camera().view != KitCamera.View.BEHIND or not _run.taln().in_reach():
		return false
	var where: Vector2 = ahead_and_aside(at)
	if where.x <= 0.0:
		return where.x > -tuning.camera_back and absf(where.y) < tuning.camera_half
	return where.x < (tuning.clear_shooting if shoots() else tuning.clear_else) and absf(where.y) < lane_half_at(where.x)


func is_behind(at: Vector3) -> bool:
	var where: Vector2 = ahead_and_aside(at)
	var off: float = where.length()
	return off < tuning.back_range and where.x < off * 0.25


## He is walking there, and it is no farther than this.
func in_path(at: Vector3, within: float) -> bool:
	var wish: Vector3 = _run.taln().wish
	var way := Vector2(wish.x, wish.z)
	if way.length() < 0.3:
		return false
	var me: Vector3 = _run.taln().global_position
	var to := Vector2(at.x - me.x, at.z - me.z)
	return to.length() < within and to.dot(way.normalized()) > to.length() * 0.75


## Where his throw comes down, {at, radius}, or nothing if he isn't throwing himself.
func landing() -> Dictionary:
	var tick: int = Engine.get_physics_frames()
	if tick == _landing_tick:
		return _landing
	_landing_tick = tick
	_landing = {}
	var meteor: MeteorKit = _run.meteor()
	if meteor.aiming or meteor.caught or (meteor.thrown and _run.taln().state == KitTaln.State.AIR):
		var way: Dictionary = meteor.foreseen()
		if not way.is_empty():
			_landing = {"at": way.to, "radius": meteor.radius_at(way.speed)}
	return _landing


func he_lands_on(at: Vector3, more: float) -> bool:
	var there: Dictionary = landing()
	return not there.is_empty() and Vector2(at.x - there.at.x, at.z - there.at.z).length() < there.radius + more


## How much it matters that this one is struck now.
func worth(slot: int) -> float:
	var type: SwarmType = _run.swarm().get_enemy_type(slot)
	if type == null:
		return 0.0
	var at: Vector3 = _run.swarm().get_enemy_position(slot)
	var sum: float = 1.0 + tuning.worth_near_well * clampf(1.0 - at.distance_to(_run.well_at()) / maxf(tuning.well_range, 0.01), 0.0, 1.0)
	if is_behind(at):
		sum += tuning.worth_behind
	if at.distance_to(_run.taln().global_position) < tuning.close:
		sum += tuning.worth_close
	if type.throw_range > 0.0:
		sum += tuning.worth_thrower
	if type.mass > _run.tuning.big_mass:
		sum += tuning.worth_big
	if is_shooting() and in_lane(at):
		sum -= tuning.less_aimed_at
	return sum


## Nothing of stone between two places.
func is_clear(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, PlagueKit.SOLID)
	query.exclude = [_run.taln().get_rid()]
	return _run.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## The crowd in reach of him that matters most, {at, worth, slot}, or nothing.
## but_not: a place it leaves alone, (at) -> bool. counts: who counts, (slot) -> bool.
func best_crowd(from: float, to: float, radius: float, least: int, but_not: Callable, counts: Callable = Callable()) -> Dictionary:
	var swarm: SwarmServer = _run.swarm()
	var me: Vector3 = _run.taln().global_position
	var slots: PackedInt32Array = swarm.indices_in_radius(me, to)
	var best := {}
	var most: float = tuning.least_worth
	var worths: Dictionary[int, float] = {}
	# Every one of them needn't be asked: a crowd has many who would answer.
	for k in range(0, slots.size(), maxi(1, slots.size() / 24)):
		var at: Vector3 = swarm.get_enemy_position(slots[k])
		if me.distance_to(at) < from or but_not.call(at):
			continue
		var sum: float = 0.0
		var count: int = 0
		for slot: int in swarm.indices_in_radius(at, radius):
			if counts.is_valid() and not counts.call(slot):
				continue
			if not worths.has(slot):
				worths[slot] = maxf(0.0, worth(slot))
			sum += worths[slot]
			count += 1
		if count >= least and sum > most:
			most = sum
			best = {"at": at, "worth": sum, "slot": slots[k]}
	return best
