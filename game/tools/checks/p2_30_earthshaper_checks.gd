extends SceneTree
## P2-30 (the Earthshaper on the shared loop: Collapse, its break) checks, run
## headless against the Braize slice at a fixed 60 fps. Prints PASS/FAIL per
## check and exits with the number of failures. Meta state goes to
## user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_30_earthshaper_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)
## Enemies that live through a Collapse, so their Health shows the hit.
const TOUGH := 100.0

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var spawner: SpawnDirector
var ground: StationGround
var structures: Structures
var cycle: Cycle
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(&"earthshaper")
	cycle = Cycle.director()
	_check_data()
	print("")
	await _check_kit()
	await _check_not_ready()
	await _check_all_fall()
	await _check_damage()
	await _check_crowd()
	await _check_breaks()
	await _check_ground()
	await _check_spared()
	await _check_overcharge()
	await _check_look()
	print("")
	print("MANUAL  The fall and the dust ring reading as an instant break, and a crowded tower's wider burst, need a rendered recording.")
	print("")
	meta.wipe()
	paused = false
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


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _fresh(at: Vector3 = OPEN) -> void:
	paused = false
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	swarm = station.get_node("SwarmServer")
	spawner = station.get_node("SpawnDirector")
	ground = station.get_node("StationGround")
	structures = station.get_node("Structures")
	(station.get_node("Awareness") as Awareness).enabled = false
	spawner.paused = true
	await ground.ground_changed
	_place(at)
	taln.investiture.add(500.0, &"debug")
	# Blade-eligible Surges skip Toa'uma, so no Overcharge roll muddies the numbers.
	taln.loadout.honorblade_held = true
	# Breaking Stroke would strike the test crowds on its own; only Collapse should.
	taln.loadout.get_behavior(&"breaking_stroke").set_physics_process(false)
	await _ticks(3)


func _place(at: Vector3) -> void:
	taln.global_position = Vector3(at.x, ground.get_surface_height_at(at.x, at.z), at.z)
	taln.velocity = Vector3.ZERO


func _collapse() -> Collapse:
	return taln.loadout.get_behavior(&"collapse") as Collapse


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, ground.get_surface_height_at(at.x, at.z), at.z)


## A harmless tower at at (it strikes nothing, so only Collapse hurts the swarm).
func _tower(at: Vector3) -> SentinelTower:
	var tower := SentinelTower.new()
	tower.max_hp = 100000.0
	tower.lifetime_left = 600.0
	tower.body_radius = 0.8
	tower.pull_radius = 0.0
	return structures.add(tower, _on_ground(at), 0) as SentinelTower


func _wall(at: Vector3, yaw: float = 0.0) -> StoneWall:
	var wall := StoneWall.new()
	wall.size = Vector3(7.0, 2.5, 1.0)
	wall.yaw = yaw
	wall.lifetime_left = 600.0
	return structures.add(wall, _on_ground(at), 0) as StoneWall


## Walkers at points, held in place; hp_mult TOUGH keeps them alive through a hit.
func _walkers(points: Array[Vector3], hp_mult: float) -> Array[int]:
	var ash: SwarmType = load(ASH_WALKER)
	var slots: Array[int] = []
	for p: Vector3 in points:
		slots.append(swarm.spawn(ash, _on_ground(p), hp_mult, 1.0))
	return slots


func _root_all() -> void:
	swarm.apply_root_in_cone(taln.global_position, Vector3.FORWARD, 360.0, 200.0, 60.0)


## n points in a ring of radius r around center.
func _ring(center: Vector3, r: float, n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in n:
		var a: float = TAU * k / n
		out.append(center + Vector3(cos(a), 0.0, sin(a)) * r)
	return out


# --- data --------------------------------------------------------------------

func _check_data() -> void:
	var earth: AspectDef = load("res://data/aspects/earthshaper.tres")
	var ids: Array = earth.starting_skills.map(func(s: SkillDef) -> StringName: return s.id)
	var pool: Array = (load("res://data/tuning/region_tuning.tres") as RegionTuning).breaker_offer_pool.map(
			func(s: SkillDef) -> StringName: return s.id)
	_check("Earthshaper is on the shared loop: Breaking Stroke, Bulwark, Spring Stone and Collapse; Sentinel and Warden moved to the breaker pool",
			ids == [&"breaking_stroke", &"bulwark", &"spring_stone", &"collapse"] and earth.shared_loop and pool.has(&"warden") and pool.has(&"sentinel")
			and not pool.has(&"collapse"), "%s, shared loop %s; pool %s" % [ids, earth.shared_loop, pool])
	var c: SkillDef = load("res://data/skills/collapse.tres")
	var c1: Dictionary = c.params_for(1)
	_check("Collapse: a Surge, no Investiture, 8 s; 60 damage, 1.5 m past the stone + 0.15 m per enemy (4 m at most), crowd counted 2.5 m out; levels 1–9",
			c.kind == SkillDef.Kind.SURGE and c.investiture_cost == 0.0 and c.cooldown == 8.0 and c1.damage == 60.0
			and c1.radius == 1.5 and c1.growth == 0.15 and c1.max_growth == 4.0 and c1.crowd_margin == 2.5
			and c.level_params.size() == 9 and c.tags.has(&"structure"), "%s" % [c1])


# --- Collapse ----------------------------------------------------------------

func _check_kit() -> void:
	await _fresh()
	var bound: Array = []
	for i in 3:
		var surge: SkillDef = taln.loadout.get_bound_surge(i)
		bound.append(surge.id if surge else &"")
	var pays: bool = taln.loadout.breaks != null and taln.loadout.breaks.pays
	_check("The kit binds Bulwark, Spring Stone and Collapse to Surges 1–3 (Set, Move, Break), and the slice's breaks pay out",
			bound == [&"bulwark", &"spring_stone", &"collapse"] and _collapse() != null and pays, "bound %s, pays %s" % [bound, pays])


func _check_not_ready() -> void:
	await _fresh()
	var collapse: Collapse = _collapse()
	var ready_bare: bool = collapse.is_ready()
	var cast: bool = collapse.try_cast()
	var cooldown: float = collapse.cooldown_left
	_tower(taln.global_position + Vector3(6.0, 0.0, 0.0))
	await _ticks(1)
	_check("With nothing standing Collapse isn't ready and a press spends nothing; one structure makes it ready",
			not ready_bare and not cast and cooldown == 0.0 and collapse.is_ready(),
			"ready bare %s, cast %s, cooldown %.1f, ready with a tower %s" % [ready_bare, cast, cooldown, collapse.is_ready()])


func _check_all_fall() -> void:
	await _fresh()
	taln.loadout.add_skill(load("res://data/skills/warden.tres"))
	(taln.loadout.get_behavior(&"bulwark") as SurgeBehavior).try_cast()
	_place(taln.global_position + Vector3(0.0, 0.0, -10.0))
	await _ticks(1)
	taln.loadout.add_skill(load("res://data/skills/sentinel.tres"))
	(taln.loadout.get_behavior(&"sentinel") as SurgeBehavior).try_cast()
	(taln.loadout.get_behavior(&"warden") as SurgeBehavior).try_cast()
	await _ticks(2)
	var kinds: Array = structures.standing().map(func(s: Structure) -> StringName: return s.kind)
	var fell: Array = []
	var collapse: Collapse = _collapse()
	collapse.fell.connect(func(s: Structure, _c: int, _r: float, _h: int) -> void: fell.append(s.kind))
	var cast: bool = collapse.try_cast()
	await _ticks(2)
	_check("One press brings down every structure standing (a wall, a tower and the Warden), and none is left",
			cast and kinds.size() == 3 and fell.size() == 3 and structures.standing().is_empty()
			and collapse.cooldown_left > 0.0, "standing %s, fell %s, left %d" % [kinds, fell, structures.standing().size()])


func _check_damage() -> void:
	await _fresh()
	var origin: Vector3 = taln.global_position
	var tower_at: Vector3 = origin + Vector3(8.0, 0.0, 0.0)
	var wall_at: Vector3 = origin + Vector3(-8.0, 0.0, 0.0)
	_tower(tower_at)
	_wall(wall_at)  # Runs along X, 7 m long.
	await _ticks(2)
	var near_tower: Array[int] = _walkers([tower_at + Vector3(0.0, 0.0, 2.0)], TOUGH)
	var near_wall: Array[int] = _walkers([wall_at + Vector3(3.0, 0.0, 2.0)], TOUGH)
	var far: Array[int] = _walkers([origin + Vector3(0.0, 0.0, 14.0)], TOUGH)
	_root_all()
	await _ticks(1)
	var full: float = swarm.get_enemy_hp(far[0])
	var hits: int = _collapse()._fire(origin, Vector3.FORWARD, false, 1.0)
	var tower_hp: float = swarm.get_enemy_hp(near_tower[0])
	var wall_hp: float = swarm.get_enemy_hp(near_wall[0])
	var far_hp: float = swarm.get_enemy_hp(far[0])
	_check("Each falling structure strikes the enemies around it for 60 (beside a tower, along a wall's length); one far from both is untouched",
			hits == 2 and is_equal_approx(full - tower_hp, 60.0) and is_equal_approx(full - wall_hp, 60.0) and far_hp == full,
			"hits %d, Health %.0f: tower side %.0f, wall side %.0f, far %.0f" % [hits, full, tower_hp, wall_hp, far_hp])


func _check_crowd() -> void:
	await _fresh()
	var origin: Vector3 = taln.global_position
	var crowded_at: Vector3 = origin + Vector3(12.0, 0.0, 0.0)
	var lonely_at: Vector3 = origin + Vector3(-12.0, 0.0, 0.0)
	_tower(crowded_at)
	_tower(lonely_at)
	await _ticks(2)
	var crowd: Array[Vector3] = _ring(crowded_at, 1.6, 10)
	crowd.append_array(_ring(crowded_at, 2.6, 10))
	_walkers(crowd, 1.0)
	_walkers([lonely_at + Vector3(1.6, 0.0, 0.0)], 1.0)
	# One tough probe 4 m out from each: outside both crowds, inside only the wider burst.
	var probe_crowded: int = _walkers([crowded_at + Vector3(0.0, 0.0, 4.0)], TOUGH)[0]
	var probe_lonely: int = _walkers([lonely_at + Vector3(0.0, 0.0, 4.0)], TOUGH)[0]
	_root_all()
	await _ticks(1)
	var full: float = swarm.get_enemy_hp(probe_lonely)
	var seen: Dictionary = {}
	var collapse: Collapse = _collapse()
	collapse.fell.connect(func(s: Structure, crowd: int, radius: float, hits: int) -> void:
		seen[_flat(s.global_position, crowded_at) < 1.0] = [crowd, radius, hits])
	collapse._fire(origin, Vector3.FORWARD, false, 1.0)
	var c: Array = seen.get(true, [0, 0.0, 0])
	var l: Array = seen.get(false, [0, 0.0, 0])
	var expect_c: float = 0.8 + 1.5 + minf(0.15 * c[0], 4.0)
	var expect_l: float = 0.8 + 1.5 + 0.15 * l[0]
	var hit_crowded: bool = swarm.get_enemy_hp(probe_crowded) < full
	var hit_lonely: bool = swarm.get_enemy_hp(probe_lonely) < full
	_check("A crowded tower comes down wider: 20 on it reach %.1f m, 1 on the lonely one %.1f m (stone + 1.5 m + 0.15 m each); a probe 4 m out is hit only by the crowded one" % [expect_c, expect_l],
			c[0] == 20 and l[0] == 1 and is_equal_approx(c[1], expect_c) and is_equal_approx(l[1], expect_l)
			and c[2] > l[2] and hit_crowded and not hit_lonely,
			"crowded %s, lonely %s, probe hit %s / %s" % [c, l, hit_crowded, hit_lonely])
	# The growth is capped: 60 on one tower add 4 m, not 9.
	var tower: SentinelTower = SentinelTower.new()
	tower.body_radius = 0.8
	var capped: float = collapse.burst_radius(tower, 60)
	tower.free()
	_check("The crowd's growth stops at 4 m", is_equal_approx(capped, 0.8 + 1.5 + 4.0), "%.2f m" % capped)


func _check_breaks() -> void:
	await _fresh()
	var origin: Vector3 = taln.global_position
	var a: Vector3 = origin + Vector3(10.0, 0.0, 0.0)
	var b: Vector3 = origin + Vector3(-10.0, 0.0, 0.0)
	_tower(a)
	_tower(b)
	await _ticks(2)
	_walkers(_ring(a, 1.8, 12), 1.0)
	_walkers(_ring(b, 1.8, 3), 1.0)
	_root_all()
	await _ticks(1)
	var closed: Array = []
	taln.loadout.breaks.closed.connect(func(at: Vector3, kills: int, bonus: float) -> void: closed.append([at, kills, bonus]))
	_collapse().try_cast()
	await _ticks(40)
	closed.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
	var at_a: bool = closed.size() == 2 and _flat(closed[0][0], a) < 0.1 and _flat(closed[1][0], b) < 0.1
	var kills_ok: bool = closed.size() == 2 and closed[0][1] == 12 and closed[1][1] == 3
	var bonus_ok: bool = closed.size() == 2 and is_equal_approx(closed[0][2], BreakPayout.bonus_for(12)) \
			and is_equal_approx(closed[1][2], BreakPayout.bonus_for(3)) and closed[0][2] > closed[1][2]
	_check("Each structure that falls opens its own break at the stone: 12 kills and 3 kills, each paid its crowd's bonus",
			at_a and kills_ok and bonus_ok, "%s" % [closed])


func _check_ground() -> void:
	await _fresh()
	var center: Vector3 = taln.global_position + Vector3(0.0, 0.0, 8.0)
	_wall(center)  # Runs along X, across the line from behind it to Taln.
	await _ticks(4)
	var blocked: bool = ground.is_blocked_at(center.x, center.z)
	_collapse().try_cast()
	await _ticks(6)
	var open_after: bool = not ground.is_blocked_at(center.x, center.z)
	var line: bool = swarm.has_line_of_sight(center + Vector3(0.0, 0.0, 3.0), taln.global_position)
	_check("A collapsed wall's ground is rebuilt: its cells open again and the line through it clears",
			blocked and open_after and line and structures.count(&"wall") == 0,
			"blocked before %s, open after %s, line %s" % [blocked, open_after, line])


func _check_spared() -> void:
	await _fresh()
	taln.loadout.add_skill(load("res://data/skills/spring_stone.tres"))
	(taln.loadout.get_behavior(&"spring_stone") as SurgeBehavior).try_cast()
	await _ticks(2)
	var pad_only_ready: bool = _collapse().is_ready()
	_tower(taln.global_position + Vector3(-8.0, 0.0, 0.0))
	await _ticks(1)
	_collapse().try_cast()
	await _ticks(2)
	_check("A Spring Stone pad isn't stone to bring down: alone it doesn't ready Collapse, and it stands through one",
			not pad_only_ready and structures.count(&"spring_stone") == 1 and structures.count(&"tower") == 0,
			"ready on a pad %s, pads %d, towers %d" % [pad_only_ready, structures.count(&"spring_stone"), structures.count(&"tower")])


func _check_overcharge() -> void:
	await _fresh()
	var origin: Vector3 = taln.global_position
	var at: Vector3 = origin + Vector3(8.0, 0.0, 0.0)
	_tower(at)
	await _ticks(2)
	var probe: int = _walkers([at + Vector3(0.0, 0.0, 2.0)], TOUGH)[0]
	_root_all()
	await _ticks(1)
	var full: float = swarm.get_enemy_hp(probe)
	var radii: Array = []
	_collapse().fell.connect(func(_s: Structure, _c: int, r: float, _h: int) -> void: radii.append(r))
	_collapse()._fire(origin, Vector3.FORWARD, true, 1.5)
	var dealt: float = full - swarm.get_enemy_hp(probe)
	_check("Overcharged (×1.5) Collapse hits harder and reaches farther", is_equal_approx(dealt, 90.0)
			and radii.size() == 1 and is_equal_approx(radii[0], (0.8 + 1.5 + 0.15) * 1.5), "dealt %.0f, radius %s" % [dealt, radii])


func _check_look() -> void:
	await _fresh()
	var collapse: Collapse = _collapse()
	var wall: StoneWall = _wall(taln.global_position + Vector3(0.0, 0.0, 8.0))
	await _ticks(2)
	collapse.try_cast()
	await _frames(1)
	var falls: Array = collapse.get_children().filter(func(n: Node) -> bool: return n is CollapseFall)
	var fall: CollapseFall = falls[0] if not falls.is_empty() else null
	var shown: bool = fall != null and fall.visible
	var wall_gone: bool = not is_instance_valid(wall)
	var stone: int = fall.find_children("*", "MeshInstance3D", true, false).size() if fall else 0
	var in_wall_group: bool = fall != null and fall.find_children("*", "MeshInstance3D", true, false).any(
			func(m: Node) -> bool: return m.is_in_group(StationGround.WALL_BLOCK_GROUP))
	await _frames(2)
	await _ticks(4)
	var still_open: bool = not ground.is_blocked_at(taln.global_position.x, taln.global_position.z + 8.0)
	var wait: float = maxf(collapse.fall_time, collapse.flash_time) + 0.2
	await create_timer(wait).timeout
	var gone: bool = collapse.get_children().filter(func(n: Node) -> bool: return n is CollapseFall).is_empty()
	_check("The fall shows at once (a copy of the stone sinking, a dust ring and the burst's ring), blocks nothing, and clears itself",
			wall_gone and shown and stone >= 3 and not in_wall_group and still_open and gone,
			"wall gone %s, fall shown %s, meshes %d, in wall group %s, open %s, fall cleared %s" % [wall_gone, shown, stone,
			in_wall_group, still_open, gone])
