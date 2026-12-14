extends SceneTree
## P2-19 (kit content: a Weapon and two Surges per Aspect in the breaker
## pool, three bargains each; affinity tags; offers weighted toward the
## Aspect with an off-Aspect bargain in every offer) checks, run headless
## against the Braize slice at a fixed 60 fps. Prints PASS/FAIL per check and
## exits with the number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_19_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const COMMANDER := "res://data/swarm/ash_commander.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)
const KIT := {
	&"earthshaper": [&"rampart_pulse", &"palisade", &"mend_stone", &"warden", &"sentinel"],
	&"meteor": [&"aftershock", &"skyfall", &"spring_stone"],
	&"doomhunter_shade": [&"harrow", &"scatter", &"pitfall"],
	&"plaguebringer": [&"miasma", &"carrion_call", &"spore_cloud"],
}

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var spawner: SpawnDirector
var ground: StationGround
var structures: Structures
var boons: Boons
var rig: CameraRig
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_data()
	print("")
	await _check_kit_weighting()
	await _check_kit_uniform()
	await _check_boon_weighting()
	print("")
	await _check_rampart_pulse()
	await _check_palisade()
	await _check_mend_stone()
	await _check_aftershock()
	await _check_skyfall()
	await _check_spring_stone()
	await _check_harrow()
	await _check_scatter()
	await _check_pitfall()
	await _check_miasma()
	await _check_carrion_call()
	await _check_spore_cloud()
	print("")
	await _check_structure_boons()
	await _check_meteor_boons()
	await _check_hunt_and_draw_boons()
	print("")
	print("MANUAL  Each new skill's look and feel, and whether the leaning offers read as each kit's, need a rendered recording and your playtest.")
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


func _fresh(aspect: StringName, at: Vector3 = OPEN) -> void:
	paused = false
	meta.set_aspect(aspect)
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
	boons = station.get_node("Boons")
	rig = station.get_node("CameraRig")
	(station.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(station.get_node("Awareness") as Awareness).enabled = false
	spawner.paused = true
	await ground.ground_changed
	_place(at)
	taln.investiture.add(2000.0, &"debug")
	# Blade-eligible Surges skip Toa'uma, so no Overcharge roll muddies the numbers.
	taln.loadout.honorblade_held = true
	# Plaguebringer's Culture infects on its own; these checks want each skill alone.
	var culture: SkillBehavior = taln.loadout.get_behavior(&"culture")
	if culture:
		culture.set_physics_process(false)
	rig.rotation.y = 0.0
	await _ticks(3)


func _place(at: Vector3) -> void:
	taln.global_position = Vector3(at.x, ground.get_surface_height_at(at.x, at.z), at.z)
	taln.velocity = Vector3.ZERO


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_ground(offset: Vector3, from: Vector3 = Vector3.INF) -> Vector3:
	var base: Vector3 = taln.global_position if from == Vector3.INF else from
	var p: Vector3 = base + offset
	p.y = ground.get_surface_height_at(p.x, p.z)
	return p


func _rooted(type_path: String, at: Vector3, hp_mult: float = 100.0) -> int:
	var slot: int = swarm.spawn(load(type_path), at, hp_mult, 1.0)
	swarm.apply_root_in_cone(at, Vector3.FORWARD, 360.0, 0.3, 60.0)
	return slot


func _skill(id: StringName) -> SkillDef:
	return load("res://data/skills/%s.tres" % id)


## Adds a pool skill and returns its behavior.
func _take(id: StringName) -> SkillBehavior:
	taln.loadout.add_skill(_skill(id))
	return taln.loadout.get_behavior(id)


func _boon(id: StringName) -> BoonDef:
	return load("res://data/boons/%s.tres" % id)


## Ticks until Taln lands (or max_ticks pass). Returns [landed, fall speed, where, peak height].
func _fly(max_ticks: int = 400) -> Array:
	var result: Array = [false, 0.0, Vector3.ZERO, taln.global_position.y]
	var on_landed := func(speed: float, at: Vector3) -> void:
		if not result[0]:
			result[0] = true
			result[1] = speed
			result[2] = at
	taln.landed.connect(on_landed)
	var start_y: float = taln.global_position.y
	for i in max_ticks:
		await physics_frame
		result[3] = maxf(result[3], taln.global_position.y)
		if result[0]:
			break
	taln.landed.disconnect(on_landed)
	result[3] -= start_y
	return result


# --- data --------------------------------------------------------------------

func _check_data() -> void:
	var rt: RegionTuning = load("res://data/tuning/region_tuning.tres")
	var pool: Array[SkillDef] = rt.breaker_offer_pool
	var defined: bool = pool.all(func(s: SkillDef) -> bool: return s.level_params.size() == 9 and s.behavior != null)
	var shape: Dictionary = {}
	var ok: bool = pool.size() == 20 and defined
	for aspect_id: StringName in KIT:
		var aspect: AspectDef = load("res://data/aspects/%s.tres" % aspect_id)
		var on: Array[SkillDef] = pool.filter(func(s: SkillDef) -> bool: return Affinity.has_affinity(aspect, s.tags))
		var ids: Array = on.map(func(s: SkillDef) -> StringName: return s.id)
		var weapons: int = on.filter(func(s: SkillDef) -> bool: return s.kind == SkillDef.Kind.WEAPON).size()
		var surges: int = on.filter(func(s: SkillDef) -> bool: return s.kind == SkillDef.Kind.SURGE).size()
		shape[aspect_id] = ids
		# P2-30: Warden left Earthshaper's kit for the pool, a third Surge on its side.
		var want_surges: int = KIT[aspect_id].size() - 1
		ok = ok and weapons == 1 and surges == want_surges and ids.size() == KIT[aspect_id].size()
		for id: StringName in KIT[aspect_id]:
			ok = ok and ids.has(id)
	var settle: SkillDef = _skill(&"settle")
	var neutral: bool = KIT.keys().all(func(a: StringName) -> bool:
		return not Affinity.has_affinity(load("res://data/aspects/%s.tres" % a), settle.tags))
	_check("20 pool skills, each defined to level 9; each Aspect's affinity matches exactly one Weapon and two Surges, its own (Earthshaper four, with Warden and Sentinel); Settle leans to none",
			ok and neutral, "%d skills; %s; Settle neutral %s" % [pool.size(), shape, neutral])
	var bt: BoonTuning = load("res://data/tuning/boon_tuning.tres")
	var banes: bool = bt.pool.all(func(b: BoonDef) -> bool:
		return (b.source == BoonDef.Source.CULTURE) == (not b.bane.is_empty() and not b.bane_line.is_empty()))
	var per: Dictionary = {}
	for aspect_id: StringName in KIT:
		var aspect: AspectDef = load("res://data/aspects/%s.tres" % aspect_id)
		per[aspect_id] = bt.pool.slice(8).filter(func(b: BoonDef) -> bool: return Affinity.has_affinity(aspect, b.tags)).size()
	_check("20 bargains (three new ones per Aspect), every culture bargain with a bane; offers weight 3:1 with one off-Aspect bargain guaranteed; kits weight 3:1",
			bt.pool.size() == 20 and banes and per.values().all(func(n: int) -> bool: return n == 3)
			and bt.boon_affinity_weight == 3.0 and bt.off_aspect_min == 1 and rt.kit_affinity_weight == 3.0
			and rt.kit_other_weight == 1.0, "%d bargains, new per Aspect %s" % [bt.pool.size(), per])
	var es: AspectDef = load("res://data/aspects/earthshaper.tres")
	var me: AspectDef = load("res://data/aspects/meteor.tres")
	var un: AspectDef = load("res://data/aspects/unaspected.tres")
	_check("Affinity tags: Earthshaper gains structure, Meteor launch; Unaspected has none", es.tags.has(&"structure")
			and me.tags.has(&"launch") and un.tags.is_empty(), "%s / %s / %s" % [es.tags, me.tags, un.tags])


# --- weighted offers -----------------------------------------------------------

func _check_kit_weighting() -> void:
	await _fresh(&"earthshaper")
	var own: int = 0
	var total: int = 0
	for s in 400:
		station.kit_rng.seed = s + 1
		for skill: SkillDef in station.draw_offer():
			total += 1
			if Affinity.has_affinity(taln.aspect, skill.tags):
				own += 1
	var share: float = float(own) / maxf(total, 1)
	station.kit_rng.seed = 77
	var a: Array[SkillDef] = station.draw_offer()
	station.kit_rng.seed = 77
	var b: Array[SkillDef] = station.draw_offer()
	_check("As Earthshaper, 400 seeded drops show its own skills about half the time (5 of 20 at weight 3; uniform would be 1 in 4); the same seed gives the same drop",
			share >= 0.42 and share <= 0.58 and a == b and a.size() == 3, "share %.3f of %d" % [share, total])
	taln.loadout.add_skill(_skill(&"rampart_pulse"))
	var offered: bool = false
	for s in 200:
		station.kit_rng.seed = s + 1
		if station.draw_offer().any(func(sk: SkillDef) -> bool: return sk.id == &"rampart_pulse"):
			offered = true
	_check("An owned skill is never offered", not offered, "offered %s" % offered)


func _check_kit_uniform() -> void:
	await _fresh(&"unaspected")
	var counts: Dictionary = {}
	var total: int = 0
	for s in 600:
		station.kit_rng.seed = s + 1
		for skill: SkillDef in station.draw_offer():
			counts[skill.id] = counts.get(skill.id, 0) + 1
			total += 1
	var shares: Array = counts.values().map(func(n: int) -> float: return float(n) / 600.0)
	var lo: float = shares.min()
	var hi: float = shares.max()
	# 19 unowned (Settle is Unaspected's): each about 3 / 19 = 0.158.
	_check("Unaspected has no affinity: every unowned pool skill turns up about equally often",
			counts.size() == 19 and lo > 0.11 and hi < 0.25, "%d skills, shares %.3f–%.3f" % [counts.size(), lo, hi])


func _check_boon_weighting() -> void:
	await _fresh(&"meteor")
	var aspect: AspectDef = taln.aspect
	var own: int = 0
	var total: int = 0
	var all_off: bool = true
	var rows: Dictionary = {}
	for s in 200:
		boons.rng.seed = s + 1
		var offer: Array[BoonDef] = boons.draw_offer()
		var offs: Array[int] = []
		for i in offer.size():
			total += 1
			if Affinity.has_affinity(aspect, offer[i].tags):
				own += 1
			else:
				offs.append(i)
		all_off = all_off and offer.size() == 3 and not offs.is_empty()
		if offs.size() == 1:
			rows[offs[0]] = true
	var share: float = float(own) / maxf(total, 1)
	var uniform: float = 5.0 / 20.0
	_check("As Meteor, every one of 200 offers carries at least one off-Aspect bargain; its own show more than uniform (5 of 20); the off-Aspect one lands on varying rows",
			all_off and share > uniform + 0.03 and rows.size() >= 2, "share %.3f (uniform %.2f), rows %s" % [share, uniform, rows.keys()])
	for b: BoonDef in boons.tuning.pool:
		if not Affinity.has_affinity(aspect, b.tags):
			boons.take(b)
	boons.rng.seed = 5
	var last: Array[BoonDef] = boons.draw_offer()
	_check("With every off-Aspect bargain held, offers fill from its own", last.size() == 3
			and last.all(func(b: BoonDef) -> bool: return Affinity.has_affinity(aspect, b.tags)),
			"%s" % [last.map(func(b: BoonDef) -> StringName: return b.id)])


# --- the kits' skills ---------------------------------------------------------

func _check_rampart_pulse() -> void:
	await _fresh(&"earthshaper")
	var bulwark: Bulwark = taln.loadout.get_behavior(&"bulwark")
	bulwark.try_cast()
	await _ticks(2)
	var wall: Structure = structures.standing()[0] if not structures.standing().is_empty() else null
	# Behind the wall, out of Breaking Stroke's reach.
	var slot: int = _rooted(ASH_WALKER, _on_ground(Vector3(1.0, 0.0, -1.5), wall.global_position)) if wall else -1
	var pulse: RampartPulse = _take(&"rampart_pulse")
	var pulses: Array = []
	pulse.pulsed.connect(func(n: int, hits: int) -> void: pulses.append([n, hits]))
	var hp: float = swarm.get_enemy_hp(slot) if slot >= 0 else 0.0
	await _ticks(3)
	_check("Rampart Pulse: each standing structure strikes around itself (a walker by the wall takes 18)",
			not pulses.is_empty() and pulses[0][1] >= 1 and is_equal_approx(hp - swarm.get_enemy_hp(slot), 18.0),
			"pulses %s, took %.0f" % [pulses, hp - swarm.get_enemy_hp(slot) if slot >= 0 else 0.0])


func _check_palisade() -> void:
	await _fresh(&"earthshaper")
	var palisade: Palisade = _take(&"palisade")
	var cast: bool = palisade.try_cast()
	await _ticks(2)
	var walls: Array[Structure] = structures.of_kind(Palisade.KIND)
	var reach: Array = walls.map(func(w: Structure) -> float: return snappedf(_flat(w.global_position, taln.global_position), 0.01))
	var bulwarks: int = structures.count(&"wall")
	_check("Palisade raises three short walls on an arc 5 m out, apart from Bulwark's walls",
			cast and walls.size() == 3 and reach.all(func(d: float) -> bool: return absf(d - 5.0) < 0.05) and bulwarks == 0,
			"cast %s, %d walls at %s" % [cast, walls.size(), reach])


func _check_mend_stone() -> void:
	await _fresh(&"earthshaper")
	var mend: MendStone = _take(&"mend_stone")
	var refused: bool = not mend.try_cast()
	taln.loadout.add_skill(_skill(&"sentinel"))
	var sentinel: Sentinel = taln.loadout.get_behavior(&"sentinel")
	sentinel.try_cast()
	await _ticks(2)
	var tower: Structure = structures.of_kind(&"tower")[0] if structures.count(&"tower") > 0 else null
	if tower == null:
		_check("Mend Stone heals and extends standing structures", false, "no tower raised")
		return
	tower.hp = tower.max_hp - 60.0
	var life: float = tower.lifetime_left
	var cast: bool = mend.try_cast()
	_check("Mend Stone is refused with nothing standing; with a tower up it restores 40 Health and adds 4 s",
			refused and cast and is_equal_approx(tower.hp, tower.max_hp - 20.0) and absf(tower.lifetime_left - life - 4.0) < 0.05,
			"refused %s, Health %.0f / %.0f, +%.2f s" % [refused, tower.hp, tower.max_hp, tower.lifetime_left - life])


func _check_aftershock() -> void:
	await _fresh(&"meteor")
	var shock: Aftershock = _take(&"aftershock")
	var near: int = _rooted(ASH_WALKER, _on_ground(Vector3(2.0, 0.0, 0.0)))
	var shook: Array = []
	shock.shook.connect(func(_at: Vector3, hits: int) -> void: shook.append(hits))
	taln.launch(Vector3(0.0, 12.0, 0.0))
	var flight: Array = await _fly()
	await _ticks(1)
	_check("Aftershock: a landing at 6+ m/s roots and strikes what's within 3 m", flight[0] and flight[1] >= 6.0
			and shook.size() == 1 and shook[0] >= 1 and swarm.get_enemy_root_time(near) > 0.5,
			"fall %.1f m/s, shook %s, root %.2f s" % [flight[1], shook, swarm.get_enemy_root_time(near)])


func _check_skyfall() -> void:
	await _fresh(&"meteor")
	var sky: Skyfall = _take(&"skyfall")
	taln.loadout.bind_surge(2, _skill(&"skyfall"))
	var cast: bool = sky.try_cast()
	var flight: Array = await _fly()
	_check("Skyfall throws Taln about 6 m straight up; he comes down at 15+ m/s", cast and flight[0]
			and absf(flight[3] - 6.0) < 0.5 and flight[1] >= 15.0, "peak %.2f m, fall %.1f m/s" % [flight[3], flight[1]])


func _check_spring_stone() -> void:
	await _fresh(&"meteor")
	var spring: SpringStone = _take(&"spring_stone")
	var pads: Array = []
	spring.raised.connect(func(pad: TempLaunchPad) -> void: pads.append(pad))
	var cast: bool = spring.try_cast()
	await _ticks(2)
	var pad: TempLaunchPad = pads[0] if not pads.is_empty() else null
	var out: float = _flat(pad.global_position, taln.global_position) if pad else -1.0
	var threw: Array[int] = [0]
	if pad:
		pad.pad.threw.connect(func(_v: Vector3) -> void: threw[0] += 1)
		spring.cooldown_left = 99.0
		_place(pad.global_position)
	await _ticks(3)
	_check("Spring Stone raises a pad 3 m along the aim that throws Taln when he steps on it", cast and pad != null
			and absf(out - 3.0) < 0.05 and threw[0] == 1 and taln.launched, "pad %.2f m out, threw %d, launched %s"
			% [out, threw[0], taln.launched])


func _check_harrow() -> void:
	await _fresh(&"doomhunter_shade")
	(taln.loadout.get_behavior(&"rend") as SkillBehavior).cooldown_left = 999.0
	var harrow: Harrow = _take(&"harrow")
	harrow.cooldown_left = 99.0
	_rooted(ASH_WALKER, _on_ground(Vector3(4.0, 0.0, 0.0)))
	var c_at: Vector3 = _on_ground(Vector3(0.0, 0.0, 8.0))
	var commander: int = _rooted(COMMANDER, c_at, 10.0)
	await _ticks(1)
	var struck: Array = []
	harrow.struck.connect(func(at: Vector3, _h: int, locked: bool) -> void: struck.append([at, locked]))
	var hp0: float = swarm.get_enemy_hp(commander)
	harrow.cooldown_left = 0.0
	await _ticks(2)
	var first: float = hp0 - swarm.get_enemy_hp(commander)
	rig.toggle_lock()
	var hp1: float = swarm.get_enemy_hp(commander)
	harrow.cooldown_left = 0.0
	await _ticks(2)
	var locked: float = hp1 - swarm.get_enemy_hp(commander)
	_check("Harrow strikes the elite 8 m off over a walker at 4 m (22), and the locked commander for ×1.5 (33)",
			struck.size() == 2 and _flat(struck[0][0], c_at) < 0.5 and is_equal_approx(first, 22.0)
			and struck[1][1] and is_equal_approx(locked, 33.0), "%.0f then %.0f locked; %s" % [first, locked, struck])


func _check_scatter() -> void:
	await _fresh(&"doomhunter_shade")
	var scatter: Scatter = _take(&"scatter")
	var c_at: Vector3 = _on_ground(Vector3(0.0, 0.0, 10.0))
	swarm.spawn(load(COMMANDER), c_at, 10.0, 1.0)
	var escort: Array[int] = []
	for k in 4:
		escort.append(swarm.spawn(load(ASH_WALKER), c_at + Vector3(1.5, 0.0, 0.0).rotated(Vector3.UP, k * PI / 2.0), 100.0, 1.0))
	await _ticks(1)
	var hits: int = scatter._fire(taln.global_position, Vector3.FORWARD, false, 1.0)
	await _ticks(20)
	var spread: float = 0.0
	for slot in escort:
		spread += _flat(swarm.get_enemy_position(slot), c_at) / escort.size()
	_check("Scatter bursts under the commander in range, striking it and its escort and throwing the escort off it",
			hits >= 5 and spread > 2.5, "hits %d, escort now %.1f m out on average" % [hits, spread])


func _check_pitfall() -> void:
	await _fresh(&"doomhunter_shade")
	var pit: Pitfall = _take(&"pitfall")
	var c_at: Vector3 = _on_ground(Vector3(-9.0, 0.0, 0.0))
	var commander: int = swarm.spawn(load(COMMANDER), c_at, 10.0, 1.0)
	await _ticks(1)
	var rooted: int = pit._fire(taln.global_position, Vector3.FORWARD, false, 1.0)
	await _ticks(1)
	_check("Pitfall opens under the commander in range, off the aim, and roots it for 2 s", rooted >= 1
			and swarm.get_enemy_root_time(commander) > 1.5, "rooted %d, root %.2f s" % [rooted, swarm.get_enemy_root_time(commander)])


func _check_miasma() -> void:
	await _fresh(&"plaguebringer")
	var miasma: Miasma = _take(&"miasma")
	var near: int = _rooted(ASH_WALKER, _on_ground(Vector3(2.0, 0.0, 0.0)))
	var far: int = _rooted(ASH_WALKER, _on_ground(Vector3(8.0, 0.0, 0.0)))
	await _ticks(60)
	var early: bool = not swarm.is_enemy_infected(near)
	await _ticks(45)
	_check("Miasma infects what stays within 3.5 m of Taln for 1.5 s, and nothing farther", early
			and swarm.is_enemy_infected(near) and not swarm.is_enemy_infected(far), "at 1 s %s, at 1.75 s %s; far %s"
			% [not early, swarm.is_enemy_infected(near), swarm.is_enemy_infected(far)])


func _check_carrion_call() -> void:
	await _fresh(&"plaguebringer")
	var call: CarrionCall = _take(&"carrion_call")
	var stones: Array = []
	call.called.connect(func(s: LureStone) -> void: stones.append(s))
	var cast: bool = call._fire(taln.global_position, Vector3.FORWARD, true, 1.0) == 0
	await _ticks(2)
	var stone: LureStone = stones[0] if not stones.is_empty() else null
	if stone == null:
		_check("Carrion Call raises a lure", false, "none")
		return
	var walkers: Array[int] = []
	for k in 6:
		var at: Vector3 = stone.global_position + Vector3(0.0, 0.0, -4.0).rotated(Vector3.UP, (k - 2.5) * 0.3)
		walkers.append(swarm.spawn(load(ASH_WALKER), _on_ground(Vector3.ZERO, at), 100.0, 1.0))
	await _ticks(120)
	var clumped: int = 0
	var on_taln: int = 0
	for slot in walkers:
		var at: Vector3 = swarm.get_enemy_position(slot)
		if _flat(at, stone.global_position) < 2.5:
			clumped += 1
		if _flat(at, taln.global_position) < 1.5:
			on_taln += 1
	_check("Carrion Call: a lure stone 6 m out pulls the walkers near it onto itself within 2 s, away from Taln",
			cast and absf(_flat(stone.global_position, taln.global_position) - 6.0) < 0.05 and clumped >= 4 and on_taln == 0
			and stone.max_hp == 0.0, "clumped %d of 6, on Taln %d" % [clumped, on_taln])


func _check_spore_cloud() -> void:
	await _fresh(&"plaguebringer")
	var cloud: SporeCloud = _take(&"spore_cloud")
	cloud._fire(taln.global_position, Vector3.FORWARD, true, 1.0)
	await _ticks(60)
	var center: Vector3 = cloud.clouds[0][0] if not cloud.clouds.is_empty() else Vector3.INF
	var late: int = _rooted(ASH_WALKER, _on_ground(Vector3.ZERO, center)) if center != Vector3.INF else -1
	await _ticks(40)
	var caught: bool = late >= 0 and swarm.is_enemy_infected(late)
	await _ticks(240)
	_check("Spore Cloud keeps infecting for its 4 s: a walker that arrives a second late catches it; then the cloud is gone",
			caught and cloud.clouds.is_empty() and absf(_flat(center, taln.global_position) - 6.0) < 0.05,
			"caught %s, clouds left %d" % [caught, cloud.clouds.size()])


# --- the new bargains' hooks --------------------------------------------------

func _check_structure_boons() -> void:
	await _fresh(&"earthshaper")
	boons.take(_boon(&"deep_foundations"))
	boons.take(_boon(&"standing_stone"))
	taln.loadout.add_skill(_skill(&"sentinel"))
	var sentinel: Sentinel = taln.loadout.get_behavior(&"sentinel")
	var towers: Array = []
	sentinel.raised.connect(func(t: SentinelTower) -> void: towers.append(t))
	sentinel.try_cast()
	await _ticks(1)
	var tower: SentinelTower = towers[0] if not towers.is_empty() else null
	var p: Dictionary = sentinel.params()
	var ok: bool = tower != null and absf(tower.lifetime_left - p.duration * 1.5) < 0.1 and is_equal_approx(tower.max_hp, p.hp * 1.5)
	var detail: String = "life %.1f s (base %.0f), Health %.0f (base %.0f)" % [tower.lifetime_left if tower else 0.0, p.duration,
			tower.max_hp if tower else 0.0, p.hp]
	station.reset_for_cycle()
	await _ticks(1)
	_check("Deep Foundations stretches structures' lifetime ×1.5 and Standing Stone their Health ×1.5; a new cycle clears both",
			ok and structures.lifetime_mult == 1.0 and structures.hp_mult == 1.0, detail)


func _check_meteor_boons() -> void:
	await _fresh(&"meteor")
	var heave: Heave = taln.loadout.get_behavior(&"heave")
	var mass0: float = taln.mass
	var v0: Vector3 = heave.launch_velocity(Vector3.FORWARD, 1.0)
	boons.take(_boon(&"long_arc"))
	var v1: Vector3 = heave.launch_velocity(Vector3.FORWARD, 1.0)
	boons.take(_boon(&"heavier_still"))
	var mass1: float = taln.mass
	_check("Long Arc throws Heave ×1.25 as far; Heavier Still adds 0.3 mass on top of Impact's",
			absf(Vector2(v1.x, v1.z).length() / Vector2(v0.x, v0.z).length() - 1.25) < 0.01 and is_equal_approx(mass1, mass0 + 0.3),
			"flat %.2f → %.2f m/s, mass %.2f → %.2f" % [Vector2(v0.x, v0.z).length(), Vector2(v1.x, v1.z).length(), mass0, mass1])
	boons.take(_boon(&"rooted_landing"))
	var banned: float = taln.loadout.launch_mult
	var near: int = swarm.spawn(load(ASH_WALKER), _on_ground(Vector3(2.0, 0.0, 0.0)), 100.0, 1.0)
	var was: float = swarm.get_enemy_root_time(near)
	taln.launch(Vector3(0.0, 12.0, 0.0))
	await _fly()
	await _ticks(1)
	var root: float = swarm.get_enemy_root_time(near)
	station.reset_for_cycle()
	await _ticks(1)
	_check("Rooted Landing roots within 3 m on a hard landing, its bane trims launches ×0.9 (×1.125 with Long Arc); a new cycle takes the mass and launch back off",
			was == 0.0 and root > 1.0 and is_equal_approx(banned, 1.125) and is_equal_approx(taln.mass, mass0)
			and taln.loadout.launch_mult == 1.0,
			"root %.2f s, launch ×%.3f with the bane, mass %.2f, launch ×%.2f" % [root, banned, taln.mass, taln.loadout.launch_mult])


func _check_hunt_and_draw_boons() -> void:
	await _fresh(&"doomhunter_shade")
	_rooted(COMMANDER, _on_ground(Vector3(0.0, 0.0, 40.0)), 10.0)
	await _ticks(1)
	var before: bool = rig.toggle_lock()
	boons.take(_boon(&"cold_trail"))
	var after: bool = rig.toggle_lock()
	station.reset_for_cycle()
	await _ticks(1)
	_check("Cold Trail reaches a lock 40 m out (30 m ×1.5); a new cycle takes it back to 30 m", not before and after
			and rig.lock_range_mult == 1.0, "before %s, after %s, mult %.1f" % [before, after, rig.lock_range_mult])
	# Spore Charge (P2-31: Spore Draw moved onto the overcharge, the Draw being cut).
	await _fresh(&"plaguebringer")
	var near: int = _rooted(ASH_WALKER, _on_ground(Vector3(3.0, 0.0, 0.0)))
	var far: int = _rooted(ASH_WALKER, _on_ground(Vector3(6.0, 0.0, 0.0)))
	boons.take(_boon(&"spore_charge"))
	taln.toauma.overcharge(true)
	await _ticks(1)
	_check("Spore Charge: an overcharge infects within 4 m, not beyond", swarm.is_enemy_infected(near)
			and not swarm.is_enemy_infected(far), "near %s, far %s" % [swarm.is_enemy_infected(near), swarm.is_enemy_infected(far)])
