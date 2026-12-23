extends SceneTree
## Automated checks for P2-36 (spec v1.45, a test, off by default): once its
## outposts have fallen the lane's breaker gets up and walks for the Well.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_36_checks.gd
## Exit code is the number of failed checks.

const MAP := "res://scenes/lane_map.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
## Out of every strike and out of the lane.
const AWAY := Vector3(40.0, 4.0, 0.0)

var failures: int = 0
var map: LaneMap
var lane: Region
var taln: Taln
var swarm: SwarmServer
var tuning: LaneTuning
var meta: MetaState


func _initialize() -> void:
	meta = Meta.state()
	meta.redirect("user://checks_meta.json")
	meta.wipe()
	Telemetry.recorder().enabled = false
	_run.call_deferred()


func _run() -> void:
	print("")
	await _check_off()
	await _check_rises()
	await _check_landings()
	await _check_builders()
	await _check_wall()
	await _check_waves()
	await _check_fall()
	await _check_well()
	print("")
	print("MANUAL  The breaker's look: the rise, the tripod's walk, its weight; whether it is fun to stop.")
	print("")
	if is_instance_valid(map):
		map.queue_free()
	meta.wipe()
	paused = false
	Engine.time_scale = 1.0
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


# --- helpers ---------------------------------------------------------------

func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(seconds: float) -> void:
	await _ticks(roundi(seconds * 60.0))


## A fresh lane map with the walk on or off, Taln out of the way, no wave due
## and no constructs sent.
func _fresh(on: bool) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	meta.set_aspect(&"meteor")
	map = (load(MAP) as PackedScene).instantiate()
	map.allies_on = false
	tuning = map.lane_tuning
	tuning.risen_on = on
	root.add_child(map)
	lane = map.regions[0]
	taln = map.get_node("Taln")
	swarm = map.get_node("SwarmServer")
	await (map.get_node("StationGround") as StationGround).ground_changed
	map.wave_left = 100000.0
	_put(AWAY)
	await _ticks(3)


func _put(at: Vector3) -> void:
	taln.global_position = at
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()


func _fell_outposts() -> void:
	for outpost: LaneOutpost in map.outposts[lane]:
		outpost._wear(outpost.hp)


## On its feet and walking.
func _up() -> RisenBreaker:
	await _fresh(true)
	_fell_outposts()
	await _seconds(tuning.risen_rise_seconds + 0.1)
	return map.risen(lane)


func _spot(kind: SetupSpot.Kind) -> SetupSpot:
	var best: SetupSpot = null
	for spot in map.spots:
		if spot.kind == kind and (best == null or spot.global_position.z < best.global_position.z):
			best = spot
	return best


## Puts the breaker's middle at (x, z).
func _stand_it(x: float, z: float) -> void:
	lane.site.global_position = Vector3(x, 0.0, z)
	lane.site.reset_physics_interpolation()


func _site() -> Vector3:
	return lane.site.global_position


func _hold() -> float:
	return map.hold_left[lane]


# --- checks ----------------------------------------------------------------

func _check_off() -> void:
	_check("It is off as shipped", not (load("res://data/tuning/lane_tuning.tres") as LaneTuning).risen_on, "risen_on")
	await _fresh(false)
	var home: Vector3 = _site()
	_fell_outposts()
	_put(home)
	await _seconds(5.0)
	_check("Off, the breaker stays where it is and is worn by standing in its ring",
			map.risen(lane) == null and not lane.site.has_node(^"Risen") and _site().is_equal_approx(home)
			and _hold() < tuning.breaker_hold_seconds - 4.0, "hold %.1f" % _hold())


func _check_rises() -> void:
	await _fresh(true)
	var home: Vector3 = _site()
	var it: RisenBreaker = lane.site.get_node(^"Risen")
	var rose: Array[RisenBreaker] = []
	map.breaker_rose.connect(func(risen: RisenBreaker) -> void: rose.append(risen))
	await _seconds(1.0)
	_check("On, it waits squatting at the lane's end while an outpost stands", map.risen(lane) == null and rose.is_empty()
			and _site().is_equal_approx(home) and it._body.position.y < -1.0, "body at %.1f m" % it._body.position.y)
	_fell_outposts()
	await _ticks(3)
	await process_frame
	var hud: Hud = map.get_node("Hud")
	_check("With the last outpost down it gets up, and the HUD says so", rose.size() == 1 and it.state == RisenBreaker.State.RISING
			and map.state == BraizeSlice.State.SIEGE and hud._notice.text == UiText.NOTICE_RISEN,
			"notice '%s'" % hud._notice.text)
	await _seconds(tuning.risen_rise_seconds * 0.5)
	var rising: bool = _site().is_equal_approx(home) and it.state == RisenBreaker.State.RISING
	await _seconds(tuning.risen_rise_seconds * 0.5 + 0.1)
	var from: float = _site().z
	await _seconds(4.0)
	var went: float = absf(_site().z - from)
	_check("It takes %.0f s to rise, then walks to the Well at %.1f m/s" % [tuning.risen_rise_seconds, tuning.risen_speed],
			rising and it.is_walking() and absf(went - 4.0 * tuning.risen_speed) < 0.1 and _site().z > home.z
			and it._body.position.y > -0.1, "%.2f m in 4 s" % went)
	_check("Its ring and its guard go with it", lane.site.is_inside(it.global_position)
			and map._site_guards[lane].global_position.is_equal_approx(_site()), "guard at %v" % map._site_guards[lane].global_position)
	var strip: LaneStrip = hud._strip
	_check("On the strip the lane keeps its length and the breaker comes down it", is_equal_approx(strip.share_of(home), 1.0)
			and strip.share_of(_site()) < 0.95, "at %.2f of the way" % strip.share_of(_site()))
	await process_frame
	_check("Under the strip: what is left of it, that it walks, how far and which way",
			hud._lane_task.text.begins_with(UiText.STRIP_RISEN.get_slice("%", 0) + "100%"), "'%s'" % hud._lane_task.text)
	taln.health.set_invulnerable(&"check", true)
	_put(_site())
	var before: float = _hold()
	await _seconds(2.0)
	_check("Standing in its ring wears nothing now", is_equal_approx(_hold(), before) and map.state == BraizeSlice.State.SIEGE,
			"hold %.1f" % _hold())
	# Down the lane from its end, where the camera stops short of him.
	_stand_it(0.0, -20.0)
	_put(Vector3(0.0, 0.0, -17.0))
	root.size = Vector2i(1280, 720)  # Headless opens a window 64 px high.
	await _seconds(1.0)
	await process_frame
	var label: Label = (map.get_node("SetupLabels") as SetupLabels)._breaker_labels[lane]
	_check("Its name stands over it with what is left", label.visible and label.text == UiText.RISEN_NAME % 100,
			"'%s' at %s in %s" % [label.text, label.position, label.get_viewport_rect().size])


func _check_landings() -> void:
	var it: RisenBreaker = await _up()
	var impact := taln.loadout.get_behavior(&"impact") as Impact
	var speed: float = 16.0
	var blow: Vector2 = impact.strike_for(speed)
	var per: float = tuning.breaker_hold_seconds / tuning.risen_hp
	var hits: Array[float] = []
	map.breaker_struck.connect(func(_risen: RisenBreaker, amount: float, by: StringName) -> void:
		if by == RisenBreaker.BY_TALN:
			hits.append(amount))
	taln.landed.emit(speed, _site())
	_check("A landing on its middle strikes it as hard as Impact strikes a walker", hits.size() == 1
			and absf(hits[0] - blow.x) < 0.01 and absf(tuning.breaker_hold_seconds - _hold() - blow.x * per) < 0.01, "%.1f of %.1f" % [hits[0], blow.x])
	await _ticks(2)
	await process_frame
	var label: Label = (map.get_node("SetupLabels") as SetupLabels)._breaker_labels[lane]
	_check("For a moment its name says how much", label.text == UiText.RISEN_HIT % [ceili(it.health_share() * 100.0), roundi(blow.x)], "'%s'" % label.text)
	hits.clear()
	taln.landed.emit(speed, _site() + Vector3(blow.y + tuning.risen_radius - 0.01, 0.0, 0.0))
	var edge: float = hits[0] if hits.size() == 1 else 0.0
	taln.landed.emit(speed, _site() + Vector3(blow.y + tuning.risen_radius + 0.1, 0.0, 0.0))
	_check("At the edge of Impact's reach it does %.0f%% of that, past it nothing" % (tuning.risen_edge_share * 100.0),
			hits.size() == 1 and absf(edge - blow.x * tuning.risen_edge_share) < 0.5, "%.1f" % edge)
	hits.clear()
	taln.landed.emit(1.0, _site())
	_check("A step off a stone does nothing", hits.is_empty(), "%d hits" % hits.size())
	var before: float = _hold()
	taln.loadout.breaks.open(_site(), 4.0)
	swarm.spawn(load(ASH_WALKER), _site() + Vector3(1.0, 0.0, 0.0), 1.0, 1.0)
	swarm.apply_damage_in_radius(_site(), 4.0, 1000.0, Damage.Type.KINETIC)
	await _seconds(2.0)
	_check("A kit break's kills at its feet don't wear it on top", is_equal_approx(_hold(), before), "hold %.1f" % _hold())


func _check_builders() -> void:
	var it: RisenBreaker = await _up()
	var tower_spot: SetupSpot = _spot(SetupSpot.Kind.TOWER)
	tower_spot._raise(1)
	var tower := tower_spot.standing as SentinelTower
	var by_tower: Array[float] = []
	var by_construct: Array[float] = []
	map.breaker_struck.connect(func(_risen: RisenBreaker, amount: float, by: StringName) -> void:
		(by_tower if by == RisenBreaker.BY_TOWER else by_construct).append(amount))
	_stand_it(0.0, tower.global_position.z - tower.range - tuning.risen_radius - 3.0)
	await _ticks(2)
	var far: int = by_tower.size()
	_stand_it(0.0, tower.global_position.z - 9.0)
	swarm.spawn(load(ASH_WALKER), tower.global_position + Vector3(0.0, 0.0, 5.0), 0.0001, 1.0)
	await _seconds(tower.interval * 2.0 + 0.1)
	_check("A tower in reach of it strikes it, before the swarm nearer by", far == 0 and by_tower.size() >= 2
			and is_equal_approx(by_tower[0], tower.damage), "%d shots of %.0f" % [by_tower.size(), tower.damage])
	it = await _up()
	map.breaker_struck.connect(func(_risen: RisenBreaker, amount: float, by: StringName) -> void:
		(by_tower if by == RisenBreaker.BY_TOWER else by_construct).append(amount))
	map._site_guards[lane].tuning = _harmless()
	map._send_allies(lane)
	var line: Array[AllyConstruct] = map.allies(lane)
	for ally in line:
		ally.global_position = Vector3(ally.across, 0.0, _site().z + 9.0)
	await _seconds(6.0)
	var near: int = line.filter(func(a: AllyConstruct) -> bool: return it.is_reached(a.global_position, a.strike_radius)).size()
	_check("Constructs with no swarm near go for it and strike it", near == line.size() and not by_construct.is_empty()
			and is_equal_approx(by_construct[0], tuning.ally_damage * tuning.risen_ally_share), "%d of %d at its feet, %d blows" % [near, line.size(), by_construct.size()])
	_check("Each at its feet slows it", is_equal_approx(it.pace, tuning.risen_speed / (1.0 + tuning.risen_ally_slow * near)),
			"%.2f m/s with %d" % [it.pace, near])


func _harmless() -> LaneTuning:
	var out: LaneTuning = tuning.duplicate()
	out.guard_damage_ally = 0.0
	out.guard_damage_taln = 0.0
	return out


func _check_wall() -> void:
	var it: RisenBreaker = await _up()
	var spot: SetupSpot = _spot(SetupSpot.Kind.WALL)
	spot._raise(1)
	var wall := spot.standing as SetupWall
	var whole: float = wall.hp
	_stand_it(0.0, wall.global_position.z - wall.post_pull + 1.0)
	await _seconds(3.0)
	_check("A wall before it draws it aside", _site().x * signf(wall.global_position.x) > 1.0, "x %.1f, the wall's %.1f" % [_site().x, wall.global_position.x])
	_stand_it(wall.global_position.x, wall.global_position.z - tuning.risen_radius - tuning.risen_reach - 0.2)
	await _seconds(0.5)
	var at: float = _site().z
	await _seconds(3.0)
	_check("At the wall it stops and breaks it, %.0f a blow" % tuning.risen_blow, is_equal_approx(_site().z, at) and it.pace == 0.0
			and wall.hp < whole - tuning.risen_blow * 2.0, "wall %.0f of %.0f" % [wall.hp, whole])
	wall.hp = 1.0
	await _seconds(tuning.risen_blow_interval + 1.0)
	_check("With the wall gone it walks on, back toward the lane's middle", spot.level == 0 and _site().z > at + 0.5
			and absf(_site().x) < absf(wall_x(spot)), "z %.1f from %.1f" % [_site().z, at])


func wall_x(spot: SetupSpot) -> float:
	return spot.global_position.x + spot.stands_at.x


func _check_waves() -> void:
	await _up()
	_stand_it(0.0, 0.0)
	map.wave_left = 0.0
	await _seconds(1.0)
	var here: int = swarm.query_count_in_radius(_site(), 16.0)
	_check("The waves come out where it is", here > 0 and here == swarm.get_alive_count(), "%d of %d within 16 m of it" % [here, swarm.get_alive_count()])


func _check_fall() -> void:
	var it: RisenBreaker = await _up()
	await _seconds(2.0)
	var fallen: Array[Region] = []
	map.breaker_fell.connect(func(region: Region) -> void: fallen.append(region))
	it.strike(tuning.risen_hp - 1.0, RisenBreaker.BY_TALN)
	var standing: bool = fallen.is_empty() and it.is_up()
	it.strike(2.0, RisenBreaker.BY_CONSTRUCT)
	it.strike(50.0, RisenBreaker.BY_CONSTRUCT)
	_check("At %.0f it falls, once, and the lane is Held" % tuning.risen_hp, standing and fallen == [lane] and map.risen(lane) == null
			and map.is_fallen(lane) and Cycle.director().outcome == Cycle.Outcome.HELD, "outcome %s" % Cycle.Outcome.keys()[Cycle.director().outcome])
	paused = false
	Cycle.director().outcome = Cycle.Outcome.NONE
	map.reset_for_cycle()
	await _ticks(3)
	_check("A new cycle has it back at the lane's end, whole", _site().is_equal_approx(map.site_home(lane))
			and it.state == RisenBreaker.State.WAITING and is_equal_approx(it.health_share(), 1.0), "z %.1f" % _site().z)


func _check_well() -> void:
	var it: RisenBreaker = await _up()
	_stand_it(0.0, map.well_position.z - tuning.well_body_radius - tuning.risen_radius - 0.5)
	await _seconds(1.0)
	var at: float = _site().z
	var before: float = map.heart.hp
	await _seconds(tuning.risen_blow_interval * 3.0)
	_check("At the Well it stops and strikes it, %.0f a blow" % tuning.risen_blow, is_equal_approx(_site().z, at)
			and absf(before - map.heart.hp - tuning.risen_blow * 3.0) <= tuning.risen_blow, "Well %.0f from %.0f" % [map.heart.hp, before])
	map.heart.hp = 1.0
	await _seconds(tuning.risen_blow_interval + 0.2)
	_check("The Well's fall closes the lane", Cycle.director().outcome == Cycle.Outcome.CLOSED and it.health_share() > 0.0,
			"outcome %s" % Cycle.Outcome.keys()[Cycle.director().outcome])
	paused = false
