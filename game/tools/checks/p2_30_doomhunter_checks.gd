extends SceneTree
## P2-30 (the Doomhunter's break on the shared loop: a commander's kill
## collapses the crowd its aura held, opens a break and pays by crowd)
## checks, run headless against the Braize slice at a fixed 60 fps. Prints
## PASS/FAIL per check and exits with the number of failures. Meta state
## goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_30_doomhunter_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const COMMANDER := "res://data/swarm/ash_commander.tres"
const COLLAPSE_TUNING := "res://data/tuning/collapse_tuning.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)
## Where the commander stands from Taln: beyond Rend's reach (5 m elite,
## 3 + 1 m otherwise) with its crowd, so only the checks' own hits land.
const AWAY := Vector3(0.0, 0.0, 14.0)

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var motes: MoteServer
var spawner: SpawnDirector
var ground: StationGround
var breaks: BreakPayout
var meta: Meta
var tuning: CollapseTuning
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(&"doomhunter_shade")
	tuning = load(COLLAPSE_TUNING)
	_check_data()
	print("")
	await _check_collapse()
	await _check_rend_kill()
	await _check_crowd_scaling()
	await _check_outside_aura()
	await _check_unrewarded()
	await _check_bastion()
	await _check_without_passive()
	await _check_off_loop()
	print("")
	print("MANUAL  The collapse's burst reading at the aura's edge, and a held crowd falling with its head, need a rendered recording.")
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
	motes = station.get_node("MoteServer")
	spawner = station.get_node("SpawnDirector")
	ground = station.get_node("StationGround")
	# Commander kills offer bargains (P2-16), which would pause these checks: keep the offer menu shut.
	(station.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	spawner.paused = true
	await ground.ground_changed
	breaks = taln.loadout.breaks
	_place(at)
	await _ticks(3)


func _place(at: Vector3) -> void:
	taln.global_position = Vector3(at.x, ground.get_surface_height_at(at.x, at.z), at.z)
	taln.velocity = Vector3.ZERO


func _ground(at: Vector3) -> Vector3:
	return Vector3(at.x, ground.get_surface_height_at(at.x, at.z), at.z)


func _rooted(type: SwarmType, at: Vector3, hp_mult: float = 1.0) -> int:
	var slot: int = swarm.spawn(type, _ground(at), hp_mult, 1.0)
	swarm.apply_root_in_cone(_ground(at), Vector3.FORWARD, 360.0, 1.0, 60.0)
	return slot


## count walkers on a ring at ring metres around center.
func _crowd(center: Vector3, count: int, ring: float, hp_mult: float = 1.0) -> Array[int]:
	var slots: Array[int] = []
	for k in count:
		var a: float = TAU * k / count
		slots.append(_rooted(load(ASH_WALKER), center + Vector3(sin(a), 0.0, cos(a)) * ring, hp_mult))
	return slots


func _alive(slots: Array[int]) -> int:
	return slots.filter(func(s: int) -> bool: return swarm.is_enemy_alive(s) and swarm.get_enemy_hp(s) > 0.0).size()


func _collapse_node() -> CommanderCollapse:
	return taln.loadout.get_behavior(&"rend").get_node("Collapse")


## Spawns a commander AWAY from Taln with count walkers at ring metres
## around it, kills the commander (kill picks how), waits out the break and
## returns what happened: collapses, breaks closed, walkers left, motes.
func _scenario(count: int, ring: float, hp_mult: float = 1.0, kill: Callable = Callable()) -> Dictionary:
	var c_at: Vector3 = taln.global_position + AWAY
	var commander: int = _rooted(load(COMMANDER), c_at)
	var crowd: Array[int] = _crowd(c_at, count, ring, hp_mult)
	await _ticks(2)
	var collapses: Array = []
	var closed: Array = []
	var collapse: CommanderCollapse = _collapse_node()
	var on_collapse := func(at: Vector3, radius: float, held: int, hits: int) -> void:
		collapses.append({"at": at, "radius": radius, "held": held, "hits": hits})
	var on_closed := func(at: Vector3, kills: int, bonus: float) -> void:
		closed.append({"at": at, "kills": kills, "bonus": bonus})
	collapse.collapsed.connect(on_collapse)
	breaks.closed.connect(on_closed)
	var motes_before: int = motes.get_count()
	if kill.is_valid():
		kill.call(commander)
	else:
		swarm.apply_damage_in_radius(swarm.get_enemy_position(commander), 0.1, 100000.0, Damage.Type.KINETIC)
	await _ticks(40)
	collapse.collapsed.disconnect(on_collapse)
	breaks.closed.disconnect(on_closed)
	return {"collapses": collapses, "closed": closed, "left": _alive(crowd), "commander_dead": not swarm.is_enemy_alive(commander)
			or swarm.get_enemy_hp(commander) <= 0.0, "motes": motes.get_count() - motes_before, "at": c_at, "crowd": crowd}


# --- data --------------------------------------------------------------------

func _check_data() -> void:
	var shade: AspectDef = load("res://data/aspects/doomhunter_shade.tres")
	var bastion: AspectDef = load("res://data/aspects/doomhunter_bastion.tres")
	var commander: SwarmType = load(COMMANDER)
	_check("Both Doomhunter Aspects are on the shared loop and carry the collapse; no other Aspect does",
			shade.shared_loop and bastion.shared_loop and tuning.aspects == [&"doomhunter_shade", &"doomhunter_bastion"],
			"shared_loop %s/%s, %s" % [shade.shared_loop, bastion.shared_loop, tuning.aspects])
	_check("The collapse reaches the ash commander's whole 9 m aura, 40 damage + 4 per enemy held, at most 160",
			tuning.commanders == [commander] and tuning.radius_mult == 1.0 and tuning.damage_base == 40.0
			and tuning.damage_per_held == 4.0 and tuning.damage_max == 160.0,
			"%s, ×%.2f, %.0f + %.1f/held ≤ %.0f" % [tuning.commanders.map(func(t: SwarmType) -> StringName: return t.id),
			tuning.radius_mult, tuning.damage_base, tuning.damage_per_held, tuning.damage_max])
	var rend: PackedScene = (load("res://data/skills/rend.tres") as SkillDef).behavior
	var node: Node = rend.instantiate()
	_check("The collapse rides on Rend (both Doomhunters' Weapon) and takes no slot", node.get_node_or_null("Collapse") is CommanderCollapse,
			"%s" % [node.get_children().map(func(c: Node) -> String: return c.name)])
	node.free()


# --- the collapse ------------------------------------------------------------

func _check_collapse() -> void:
	await _fresh()
	var r: Dictionary = await _scenario(8, 5.0)
	var c: Array = r.collapses
	var b: Array = r.closed
	_check("A commander's kill with 8 walkers in its aura collapses them: one collapse at its spot over 9 m, 8 held, all 8 hit and dead",
			r.commander_dead and c.size() == 1 and c[0].held == 8 and c[0].hits == 8 and is_equal_approx(c[0].radius, 9.0)
			and Vector2(c[0].at.x - r.at.x, c[0].at.z - r.at.z).length() < 0.5 and r.left == 0,
			"collapses %s, walkers left %d" % [c, r.left])
	_check("…and opens a break there that counts the 8 kills and drops a bonus mote, beside the walkers' own motes",
			b.size() == 1 and b[0].kills == 8 and is_equal_approx(b[0].bonus, BreakPayout.bonus_for(8)) and b[0].bonus > 0.0
			and r.motes >= 8 + 1 + 1, "closed %s, motes +%d (commander, walkers, bonus)" % [b, r.motes])


func _check_rend_kill() -> void:
	await _fresh()
	var rend: Rend = taln.loadout.get_behavior(&"rend")
	rend.cooldown_left = 99.0
	# A weakened commander in Rend's elite reach, its crowd on the far side.
	var c_at: Vector3 = taln.global_position + Vector3(0.0, 0.0, 4.0)
	var commander: int = _rooted(load(COMMANDER), c_at, 0.1)
	var crowd: Array[int] = _crowd(c_at + Vector3(0.0, 0.0, 4.0), 6, 1.5)
	await _ticks(2)
	var collapses: Array = []
	_collapse_node().collapsed.connect(func(_at: Vector3, _r: float, held: int, hits: int) -> void: collapses.append([held, hits]))
	rend.cooldown_left = 0.0
	await _ticks(40)
	_check("Rend's kill of a commander collapses its crowd too", not swarm.is_enemy_alive(commander) and collapses.size() == 1
			and collapses[0][0] == 6 and _alive(crowd) == 0, "collapses %s, walkers left %d" % [collapses, _alive(crowd)])


func _check_crowd_scaling() -> void:
	# Tough walkers (60 Health): a small crowd's collapse (40 + 4×4 = 56)
	# leaves them standing; a big one's (40 + 4×12 = 88) brings them down.
	await _fresh()
	var small: Dictionary = await _scenario(4, 5.0, 5.0)
	await _fresh()
	var big: Dictionary = await _scenario(12, 5.0, 5.0)
	var collapse: CommanderCollapse = _collapse_node()
	var dealt: Array[float] = [collapse.damage_for(4), collapse.damage_for(12), collapse.damage_for(1000)]
	_check("A bigger held crowd collapses harder: 4 held deal 56 and all stand, 12 held deal 88 and all fall",
			is_equal_approx(dealt[0], 56.0) and is_equal_approx(dealt[1], 88.0)
			and small.collapses.size() == 1 and small.left == 4 and big.collapses.size() == 1 and big.left == 0,
			"%d/4 left, %d/12 left" % [small.left, big.left])
	await _fresh()
	var few: Dictionary = await _scenario(4, 5.0)
	await _fresh()
	var many: Dictionary = await _scenario(16, 5.0)
	var few_bonus: float = few.closed[0].bonus if few.closed.size() == 1 else 0.0
	var many_bonus: float = many.closed[0].bonus if many.closed.size() == 1 else 0.0
	_check("A bigger held crowd pays more, more than linearly: 16 caught pay over 4× what 4 caught do",
			few_bonus > 0.0 and many_bonus > 4.0 * few_bonus, "4 → %.1f, 16 → %.1f" % [few_bonus, many_bonus])
	_check("The damage is capped at 160", is_equal_approx(dealt[2], 160.0), "%.0f" % dealt[2])


func _check_outside_aura() -> void:
	await _fresh()
	var far: Array[int] = _crowd(taln.global_position + AWAY + Vector3(14.0, 0.0, 0.0), 3, 1.0)
	var r: Dictionary = await _scenario(5, 5.0)
	_check("Enemies beyond the aura are untouched", r.left == 0 and _alive(far) == 3 and r.collapses.size() == 1
			and r.collapses[0].held == 5, "near left %d, far %d/3" % [r.left, _alive(far)])


func _check_unrewarded() -> void:
	await _fresh()
	var r: Dictionary = await _scenario(6, 5.0, 1.0, func(commander: int) -> void:
		swarm.kill_in_radius(swarm.get_enemy_position(commander), 0.1, 100.0))
	_check("A commander death that isn't a kill (kill_in_radius) collapses nothing", r.collapses.is_empty() and r.closed.is_empty()
			and r.left == 6, "collapses %s, walkers left %d" % [r.collapses, r.left])


func _check_bastion() -> void:
	meta.set_aspect(&"doomhunter_bastion")
	await _fresh()
	var r: Dictionary = await _scenario(6, 5.0)
	_check("Doomhunter (Bastion) collapses the same way", r.collapses.size() == 1 and r.left == 0 and r.closed.size() == 1
			and r.closed[0].bonus > 0.0, "collapses %s, closed %s" % [r.collapses, r.closed])
	meta.set_aspect(&"doomhunter_shade")


func _check_without_passive() -> void:
	# An Aspect on the shared loop without the passive, even holding Rend.
	var meteor: AspectDef = load("res://data/aspects/meteor.tres")
	var was: bool = meteor.shared_loop
	meteor.shared_loop = true
	meta.set_aspect(&"meteor")
	await _fresh()
	taln.loadout.add_skill(load("res://data/skills/rend.tres"))
	await _ticks(2)
	var r: Dictionary = await _scenario(6, 5.0)
	_check("An Aspect without the passive gets nothing from a commander's kill, Rend or not: no collapse, no break",
			r.commander_dead and r.collapses.is_empty() and r.closed.is_empty() and r.left == 6,
			"collapses %s, closed %s, walkers left %d" % [r.collapses, r.closed, r.left])
	meteor.shared_loop = was
	meta.set_aspect(&"doomhunter_shade")


func _check_off_loop() -> void:
	var shade: AspectDef = load("res://data/aspects/doomhunter_shade.tres")
	shade.shared_loop = false
	await _fresh()
	var r: Dictionary = await _scenario(6, 5.0)
	_check("A Doomhunter off the shared loop plays as before: no collapse", r.collapses.is_empty() and r.left == 6,
			"collapses %s, walkers left %d" % [r.collapses, r.left])
	shade.shared_loop = true
