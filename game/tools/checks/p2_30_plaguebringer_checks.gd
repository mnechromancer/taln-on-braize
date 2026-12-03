extends SceneTree
## P2-30 (the Plaguebringer on the shared loop: the Bloom, its break) checks,
## run headless against the Braize slice at a fixed 60 fps. Prints PASS/FAIL
## per check and exits with the number of failures. Meta state goes to
## user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_30_plaguebringer_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const ASH_COMMANDER := "res://data/swarm/ash_commander.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)
## Damage readings allow a few ticks of infection age either way.
const AGE_SLACK := 0.1

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var ground: StationGround
var bloom: Bloom
var meta: Meta
var failures: int = 0
var p: Dictionary


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(&"plaguebringer")
	_check_data()
	print("")
	await _check_kit()
	await _check_reach()
	await _check_age()
	await _check_density()
	await _check_break()
	await _check_patches()
	await _check_drain()
	await _check_commander()
	await _check_overcharge()
	print("")
	print("MANUAL  The bloom reading at once on a sick crowd (a disc on every burst, the reach ring) needs a rendered recording.")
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


func _fresh() -> void:
	paused = false
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	swarm = station.get_node("SwarmServer")
	ground = station.get_node("StationGround")
	(station.get_node("SpawnDirector") as SpawnDirector).paused = true
	(station.get_node("KitOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(station.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await ground.ground_changed
	taln.global_position = Vector3(OPEN.x, ground.get_surface_height_at(OPEN.x, OPEN.z), OPEN.z)
	taln.velocity = Vector3.ZERO
	# Culture seeds on its own; these checks seed by hand.
	taln.loadout.get_behavior(&"culture").process_mode = Node.PROCESS_MODE_DISABLED
	# No side-effect rolls, so a cast is the same every time.
	var toauma: ToaumaTuning = taln.toauma.tuning.duplicate()
	toauma.p_base = 0.0
	toauma.p_per_strain = 0.0
	taln.toauma.tuning = toauma
	await _ticks(3)
	bloom = taln.loadout.get_behavior(&"bloom")
	p = bloom.params()


func _at(offset: Vector3) -> Vector3:
	return taln.global_position + offset


## One rooted walker (or type) at at; infected if sick.
func _one(at: Vector3, sick: bool, hp_mult: float = 100.0, type_path: String = ASH_WALKER) -> int:
	var slot: int = swarm.spawn(load(type_path), at, hp_mult, 1.0)
	swarm.apply_root_in_cone(at, Vector3.FORWARD, 360.0, 0.5, 120.0)
	if sick:
		swarm.infect_in_radius(at, 0.05)
	return slot


## A rooted crowd on a grid, spacing apart, every one infected; returns the slots.
func _crowd(center: Vector3, side: int, spacing: float, hp_mult: float) -> Array[int]:
	var ash: SwarmType = load(ASH_WALKER)
	var slots: Array[int] = []
	for z in side:
		for x in side:
			var at: Vector3 = center + Vector3((x - (side - 1) / 2.0) * spacing, 0.0, (z - (side - 1) / 2.0) * spacing)
			slots.append(swarm.spawn(ash, at, hp_mult, 1.0))
	swarm.apply_root_in_cone(center, Vector3.FORWARD, 360.0, side * spacing, 120.0)
	swarm.infect_in_radius(center, side * spacing)
	return slots


func _hp(slots: Array) -> Array[float]:
	var out: Array[float] = []
	for s: int in slots:
		out.append(swarm.get_enemy_hp(s))
	return out


## What a burst deals at age seconds infected (magnitude 1).
func _burst(age: float) -> float:
	return p.base + p.per_second * minf(age, p.age_cap)


func _cast() -> int:
	bloom.cooldown_left = 0.0
	var hits: Array[int] = []
	var on_cast := func(_d: Vector3, h: int, _t: bool, _e: Toauma.Effect) -> void: hits.append(h)
	bloom.cast.connect(on_cast)
	var ok: bool = bloom.try_cast()
	bloom.cast.disconnect(on_cast)
	return hits[0] if ok else -1


# --- data --------------------------------------------------------------------

func _check_data() -> void:
	var b: SkillDef = load("res://data/skills/bloom.tres")
	var b1: Dictionary = b.params_for(1)
	_check("Bloom: an Ashynite Surge, no Investiture, 14 s, through Toa'uma; at level 1 reach 16 m, 6 + 1.5 per second infected (to 8 s), half of it splashed within 1.5 m, patches linked within 3 m, the drain held to a quarter",
			b.kind == SkillDef.Kind.SURGE and b.tree == SkillDef.SkillTree.ASHYNITE and b.investiture_cost == 0.0
			and b.cooldown == 14.0 and b.routing == SkillDef.Routing.TOA_UMA and b.level_params.size() == 9
			and b1.reach == 16.0 and b1.base == 6.0 and b1.per_second == 1.5 and b1.age_cap == 8.0
			and b1.splash_radius == 1.5 and b1.splash_mult == 0.5 and b1.link == 3.0 and b1.drain_floor == 0.25,
			"%s" % [b1])
	var a: AspectDef = load("res://data/aspects/plaguebringer.tres")
	var ids: Array = a.starting_skills.map(func(s: SkillDef) -> StringName: return s.id)
	_check("The Plaguebringer is on the shared loop and starts with Culture, Spore Burst, Fade and Bloom",
			a.shared_loop and ids == [&"culture", &"spore_burst", &"fade", &"bloom"], "shared_loop %s, %s" % [a.shared_loop, ids])


# --- the Bloom -----------------------------------------------------------------

func _check_kit() -> void:
	await _fresh()
	var bound: SkillDef = taln.loadout.get_bound_surge(2)
	_check("Bloom takes Surge 3 and holds the disease's drain to a quarter while it's held",
			bound != null and bound.id == &"bloom" and is_equal_approx(swarm.get_blight_floor(), 0.25),
			"surge 3 %s, floor %.2f" % [bound.id if bound else &"none", swarm.get_blight_floor()])
	# Pressed through its binding: no cost, the cooldown, and the bursts on screen.
	_one(_at(Vector3(8.0, 0.0, 0.0)), true)
	_one(_at(Vector3(-8.0, 0.0, 0.0)), true)
	await _ticks(2)
	var before: float = taln.investiture.current
	var hits: int = _cast()
	var again: bool = bloom.try_cast()
	var cooldown: float = bloom.cooldown_left
	var mm: MultiMesh = (bloom.get_node("Bursts") as MultiMeshInstance3D).multimesh
	var shown: bool = mm.instance_count == 2 and (bloom.get_node("Bursts") as Node3D).visible \
			and (bloom.get_node("Flash") as Node3D).visible
	await _frames(30)
	var gone: bool = not (bloom.get_node("Bursts") as Node3D).visible
	_check("A press costs no Investiture, starts the 14 s cooldown, and shows a disc on each burst that fades within 0.35 s",
			hits == 2 and not again and is_equal_approx(cooldown, 14.0) and taln.investiture.current == before
			and shown and gone, "hits %d, again %s, cooldown %.2f, spent %.1f, shown %s, gone %s"
			% [hits, again, cooldown, before - taln.investiture.current, shown, gone])


func _check_reach() -> void:
	await _fresh()
	var inside: Array = [_one(_at(Vector3(8.0, 0.0, 0.0)), true), _one(_at(Vector3(-8.0, 0.0, 0.0)), true),
			_one(_at(Vector3(0.0, 0.0, 8.0)), true), _one(_at(Vector3(0.0, 0.0, -12.0)), true)]
	var well: Array = [_one(_at(Vector3(8.0, 0.0, 5.0)), false), _one(_at(Vector3(-8.0, 0.0, -5.0)), false)]
	var beyond: int = _one(_at(Vector3(20.0, 0.0, 0.0)), true)
	await _ticks(60)
	var hp_in: Array[float] = _hp(inside)
	var hp_well: Array[float] = _hp(well)
	var hp_beyond: float = swarm.get_enemy_hp(beyond)
	var hits: int = _cast()
	var lost_ok: bool = true
	var lost: Array[float] = []
	for k in inside.size():
		var l: float = hp_in[k] - swarm.get_enemy_hp(inside[k])
		lost.append(l)
		lost_ok = lost_ok and absf(l - _burst(1.0)) <= p.per_second * AGE_SLACK and not swarm.is_enemy_infected(inside[k])
	var well_ok: bool = _hp(well) == hp_well and not swarm.is_enemy_infected(well[0]) and not swarm.is_enemy_infected(well[1])
	var beyond_ok: bool = swarm.is_enemy_infected(beyond) and swarm.get_enemy_hp(beyond) == hp_beyond
	_check("Bloom bursts every infected enemy within 16 m (6 + 1.5 × 1 s each, infection spent), none healthy, nothing sick beyond",
			hits == 4 and lost_ok and well_ok and beyond_ok and swarm.get_infected_count() == 1,
			"hits %d, lost %s (want %.2f), healthy untouched %s, beyond still sick %s" % [hits, lost, _burst(1.0), well_ok, beyond_ok])


func _check_age() -> void:
	await _fresh()
	var old: int = _one(_at(Vector3(8.0, 0.0, 0.0)), true)
	await _ticks(60 * 11)
	var young: int = _one(_at(Vector3(-8.0, 0.0, 0.0)), true)
	await _ticks(60)
	var before: Array[float] = _hp([old, young])
	_cast()
	var lost_old: float = before[0] - swarm.get_enemy_hp(old)
	var lost_young: float = before[1] - swarm.get_enemy_hp(young)
	_check("The longer it's been sick, the harder it bursts: 12 s infected caps at 8 s (18), 1 s gives 7.5",
			is_equal_approx(lost_old, _burst(p.age_cap)) and absf(lost_young - _burst(1.0)) <= p.per_second * AGE_SLACK,
			"old %.2f, young %.2f" % [lost_old, lost_young])


func _check_density() -> void:
	await _fresh()
	var lone: int = _one(_at(Vector3(-10.0, 0.0, 0.0)), true)
	var crowd: Array[int] = _crowd(_at(Vector3(9.0, 0.0, 0.0)), 3, 1.0, 100.0)
	var center: int = crowd[4]
	await _ticks(60)
	var before: Array[float] = _hp([lone, center])
	_cast()
	var lost_lone: float = before[0] - swarm.get_enemy_hp(lone)
	var lost_center: float = before[1] - swarm.get_enemy_hp(center)
	# Its own burst plus half of each of its eight neighbors'.
	var want: float = 1.0 + 8.0 * p.splash_mult
	_check("A dense sick crowd dies harder: the middle of a packed 3×3 takes its burst plus half of each neighbor's (×%.0f a lone one's)" % want,
			absf(lost_center / maxf(lost_lone, 0.01) - want) < 0.05, "lone %.2f, middle %.2f (×%.2f)" % [lost_lone, lost_center,
			lost_center / maxf(lost_lone, 0.01)])


## Blooms one sick crowd of side × side (1 m apart, plain walkers sick 4.5 s);
## returns [kills, bonus, break centre's distance from the crowd's, breaks
## opened, blight kills].
func _bloom_crowd(side: int) -> Array:
	await _fresh()
	var center: Vector3 = _at(Vector3(9.0, 0.0, 0.0))
	_crowd(center, side, 1.0, 1.0)
	await _ticks(270)
	var closed: Array = []
	taln.loadout.breaks.closed.connect(func(at: Vector3, kills: int, bonus: float) -> void: closed.append([at, kills, bonus]))
	var opened: Array[int] = []
	bloom.bloomed.connect(func(_at: PackedVector3Array, breaks: int) -> void: opened.append(breaks))
	var blighted: Array[int] = [0]
	swarm.enemy_blighted.connect(func(_id: StringName, _p: Vector3) -> void: blighted[0] += 1)
	_cast()
	await _ticks(30)
	if closed.size() != 1:
		return [-1, 0.0, INF, opened, blighted[0]]
	return [closed[0][1], closed[0][2], Vector2(closed[0][0].x - center.x, closed[0][0].z - center.z).length(), opened,
			blighted[0]]


func _check_break() -> void:
	var small: Array = await _bloom_crowd(3)
	var big: Array = await _bloom_crowd(6)
	_check("A bloom on one sick crowd opens one break at its centre; its kills are blight kills (the passive pays them)",
			small[0] == 9 and small[2] < 0.1 and small[3] == [1] and small[4] == 9 and big[0] == 36 and big[4] == 36,
			"3×3: kills %d, off centre %.2f m, breaks %s, blighted %d; 6×6: kills %d, blighted %d"
			% [small[0], small[2], small[3], small[4], big[0], big[4]])
	_check("A bigger infected crowd pays more, and more per kill (36 sick against 9)",
			big[1] > small[1] and small[1] > 0.0 and big[1] / 36.0 > small[1] / 9.0
			and is_equal_approx(big[1], BreakPayout.bonus_for(36)) and is_equal_approx(small[1], BreakPayout.bonus_for(9)),
			"9: %.1f (%.2f each), 36: %.1f (%.2f each)" % [small[1], small[1] / 9.0, big[1], big[1] / 36.0])


func _check_patches() -> void:
	await _fresh()
	var a: Vector3 = _at(Vector3(9.0, 0.0, 0.0))
	var b: Vector3 = _at(Vector3(-9.0, 0.0, 0.0))
	_crowd(a, 2, 1.0, 100.0)
	_crowd(b, 2, 1.0, 100.0)
	await _ticks(2)
	var at: Array = []
	bloom.bloomed.connect(func(_p: PackedVector3Array, n: int) -> void: at.append(n))
	_cast()
	# The breaks the payout is now counting.
	var opened: Array = taln.loadout.breaks._open.map(func(b: Dictionary) -> Vector3: return b.at)
	var near_a: bool = opened.any(func(c: Vector3) -> bool: return Vector2(c.x - a.x, c.z - a.z).length() < 0.1)
	var near_b: bool = opened.any(func(c: Vector3) -> bool: return Vector2(c.x - b.x, c.z - b.z).length() < 0.1)
	_check("Two sick patches 18 m apart open two breaks, one at each patch's centre",
			at == [2] and opened.size() == 2 and near_a and near_b, "breaks %s, centres %s" % [at, opened])


func _check_drain() -> void:
	await _fresh()
	var sick: int = _one(_at(Vector3(8.0, 0.0, 0.0)), true, 1.0)
	var blighted: Array[int] = [0]
	swarm.enemy_blighted.connect(func(_id: StringName, _p: Vector3) -> void: blighted[0] += 1)
	await _ticks(60 * 12)
	var held: bool = swarm.is_enemy_alive(sick) and is_equal_approx(swarm.get_enemy_hp(sick), 3.0) \
			and swarm.is_enemy_infected(sick) and blighted[0] == 0
	var hp_held: float = swarm.get_enemy_hp(sick)
	_check("With Bloom held the disease wears a walker down to a quarter of its Health (3) and no further: it waits for the bloom",
			held, "alive %s, Health %.2f, blight kills %d" % [swarm.is_enemy_alive(sick), hp_held, blighted[0]])
	# Without the Bloom the disease kills on its own again (the core as any other carrier has it).
	taln.loadout.bind_surge(2, null)
	bloom.queue_free()
	await _ticks(2)
	var floor_after: float = swarm.get_blight_floor()
	await _ticks(90)
	_check("Without Bloom the drain is lethal again: the same walker dies of it",
			floor_after == 0.0 and not swarm.is_enemy_alive(sick) and blighted[0] == 1,
			"floor %.2f, alive %s, blight kills %d" % [floor_after, swarm.is_enemy_alive(sick), blighted[0]])


func _check_commander() -> void:
	await _fresh()
	var commander: int = _one(_at(Vector3(8.0, 0.0, 0.0)), true, 1.0, ASH_COMMANDER)
	await _ticks(60)
	var before: float = swarm.get_enemy_hp(commander)
	var hits: int = _cast()
	await _ticks(2)
	_check("A commander outlives its burst and comes out clean: the bloom spends the infection",
			hits == 1 and swarm.is_enemy_alive(commander) and swarm.get_enemy_hp(commander) < before
			and not swarm.is_enemy_infected(commander) and swarm.get_infected_count() == 0,
			"alive %s, Health %.1f → %.1f, infected %s" % [swarm.is_enemy_alive(commander), before,
			swarm.get_enemy_hp(commander), swarm.is_enemy_infected(commander)])


func _check_overcharge() -> void:
	await _fresh()
	var sick: int = _one(_at(Vector3(8.0, 0.0, 0.0)), true)
	# 2.5 m off: past the plain splash (1.5 m), inside a doubled one (3 m).
	var by: int = _one(_at(Vector3(8.0, 0.0, 2.5)), false)
	await _ticks(60)
	var before: Array[float] = _hp([sick, by])
	var hits: int = bloom._fire(taln.global_position, Vector3.FORWARD, true, 2.0)
	var lost: float = before[0] - swarm.get_enemy_hp(sick)
	var splashed: float = before[1] - swarm.get_enemy_hp(by)
	_check("Overcharged (×2), a burst hits twice as hard and splashes twice as far",
			hits == 1 and absf(lost - 2.0 * _burst(1.0)) <= 2.0 * p.per_second * AGE_SLACK
			and is_equal_approx(splashed, lost * p.splash_mult), "lost %.2f (want %.2f), splashed 2.5 m off %.2f"
			% [lost, 2.0 * _burst(1.0), splashed])
