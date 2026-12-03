extends SceneTree
## P2-29 (the shared loop's core, Design Doc §12, spec v1.12: Surges on
## cooldown only, overcharge on hold through Toa'uma, the Draw cut, the break
## payout, Toa'uma's announcements, the look toggle) checks, run headless
## against the Braize slice at a fixed 60 fps. The kits' own breaks have their
## own suites (p2_30_*). Prints PASS/FAIL per check and exits with the number
## of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_29_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)
## The Aspect the core is checked on; its flag is set in memory per check.
const ASPECT := &"earthshaper"

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var ground: StationGround
var meta: Meta
var failures: int = 0
var _flag_before: bool = false


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(ASPECT)
	_flag_before = Cycle.director().aspect().shared_loop
	_check_data()
	print("")
	await _check_plain_cast()
	await _check_overcharge_hold()
	await _check_draw_cut()
	await _check_old_loop_unchanged()
	await _check_break_payout()
	await _check_announcements()
	await _check_look_toggle()
	print("")
	print("MANUAL  How a held Surge feels, the noise ring and the gem at high Strain, and F2's look switch need a rendered recording and your playtest.")
	print("")
	_set_loop(_flag_before)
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


func _set_loop(on: bool) -> void:
	Cycle.director().aspect().shared_loop = on


func _fresh(loop: bool) -> void:
	paused = false
	meta.set_aspect(ASPECT)
	_set_loop(loop)
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	swarm = station.get_node("SwarmServer")
	ground = station.get_node("StationGround")
	(station.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(station.get_node("Awareness") as Awareness).enabled = false
	(station.get_node("SpawnDirector") as SpawnDirector).paused = true
	await ground.ground_changed
	taln.global_position = Vector3(OPEN.x, ground.get_surface_height_at(OPEN.x, OPEN.z), OPEN.z)
	taln.velocity = Vector3.ZERO
	taln.investiture.add(500.0, &"debug")
	await _ticks(3)


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _surge() -> SurgeBehavior:
	return taln.loadout.get_surge_behavior(0)


# --- checks ------------------------------------------------------------------

func _check_data() -> void:
	var loop: LoopTuning = load("res://data/tuning/loop_tuning.tres")
	_check("LoopTuning: break window, bonus, crowd reference and cap, overcharge hold and Strain, noise ring time all set",
			loop.break_window > 0.0 and loop.break_bonus_per_kill > 0.0 and loop.break_crowd_ref >= 1.0
			and loop.break_crowd_cap > 0.0 and loop.overcharge_hold > 0.0 and loop.overcharge_strain > 0.0
			and loop.noise_ring_time > 0.0,
			"hold %.2f s, Strain %.2f, bonus %.1f/kill" % [loop.overcharge_hold, loop.overcharge_strain, loop.break_bonus_per_kill])
	var b1: float = BreakPayout.bonus_for(1)
	var b10: float = BreakPayout.bonus_for(10)
	var b20: float = BreakPayout.bonus_for(20)
	_check("A break pays more per kill as the crowd grows: bonus(20)/20 > bonus(10)/10 > bonus(1)",
			b20 / 20.0 > b10 / 10.0 and b10 / 10.0 > b1 and BreakPayout.bonus_for(0) == 0.0,
			"bonus 1 %.2f, 10 %.1f, 20 %.1f" % [b1, b10, b20])
	var actions: Array = InputMap.get_actions()
	_check("toggle_look is an input action (F2)", actions.has(&"toggle_look"), "")


func _check_plain_cast() -> void:
	await _fresh(true)
	var surge: SurgeBehavior = _surge()
	var before: float = taln.investiture.current
	var used: Array[bool] = []
	taln.toauma.used.connect(func(_d: bool, _e: Toauma.Effect) -> void: used.append(true))
	_press(&"surge_1", true)
	await _frames(2)
	_press(&"surge_1", false)
	await _frames(2)
	_check("Shared loop: a tapped Surge casts plain on release: cooldown started, no Investiture, no Strain, no gem use (no noise)",
			surge.cooldown_left > 0.0 and is_equal_approx(taln.investiture.current, before)
			and taln.toauma.strain == 0.0 and used.is_empty() and surge.cost() == 0.0,
			"%s: cooldown %.1f, Investiture %.0f → %.0f, Strain %.2f, uses %d" % [surge.skill.id, surge.cooldown_left,
			before, taln.investiture.current, taln.toauma.strain, used.size()])
	surge.cooldown_left = 0.0
	taln.investiture.spend(taln.investiture.current)
	_check("Shared loop: a Surge is ready with no Investiture at all", surge.is_ready(),
			"Investiture %.0f" % taln.investiture.current)


func _check_overcharge_hold() -> void:
	await _fresh(true)
	var surge: SurgeBehavior = _surge()
	var casts: Array[bool] = []
	surge.cast.connect(func(_dir: Vector3, _hits: int, through: bool, _e: Toauma.Effect) -> void: casts.append(through))
	_press(&"surge_1", true)
	await _frames(3)
	var progress: float = taln.loadout.hold_progress(0)
	var early: int = casts.size()
	await _frames(ceili(Toauma.LOOP.overcharge_hold * 60.0) + 4)
	var strain: float = taln.toauma.strain
	_press(&"surge_1", false)
	await _frames(2)
	_check("Shared loop: holding a Surge charges (hold progress shows) and overcharges once past overcharge_hold, through Toa'uma, adding its Strain; release casts nothing more",
			early == 0 and progress > 0.0 and casts == [true] and is_equal_approx(strain, Toauma.LOOP.overcharge_strain),
			"progress %.2f, casts %s, Strain %.2f" % [progress, casts, strain])
	var effects: Dictionary[int, int] = {}
	taln.toauma.rng.seed = 7
	for i in 400:
		var e: Toauma.Effect = taln.toauma.overcharge(true)
		effects[e] = effects.get(e, 0) + 1
	_check("An overcharge never rolls a second Overcharge; with the Honorblade it adds no Strain",
			not effects.has(Toauma.Effect.OVERCHARGE) and is_equal_approx(taln.toauma.strain, strain),
			"effects %s, Strain %.2f" % [effects, taln.toauma.strain])


func _check_draw_cut() -> void:
	await _fresh(true)
	var before: float = taln.investiture.current
	var drew: bool = taln.toauma.draw()
	await _frames(2)
	var hud: Node = station.get_node("Hud")
	var row_hidden: bool = not (hud.get("_draw_name") as Label).get_parent().visible
	var surge_text: String = (hud.get("_surge_names") as Array)[0].text
	_check("Shared loop: the Draw is cut (draw() refuses, no Investiture) and its HUD row is hidden; Surge rows show no cost and the hold prompt",
			not drew and is_equal_approx(taln.investiture.current, before) and row_hidden
			and surge_text.contains("overcharge"),
			"drew %s, row hidden %s, row '%s'" % [drew, row_hidden, surge_text])


func _check_old_loop_unchanged() -> void:
	await _fresh(false)
	var surge: SurgeBehavior = _surge()
	var before: float = taln.investiture.current
	var cast: bool = surge.try_cast()
	var after_cast: float = taln.investiture.current
	var strain: float = taln.toauma.strain
	var drew: bool = taln.toauma.draw()
	_check("Without shared_loop nothing changes: a Surge spends its cost through Toa'uma (Strain), and the Draw works",
			cast and is_equal_approx(after_cast, before - surge.skill.investiture_cost) and strain > 0.0 and drew
			and taln.investiture.current > after_cast,
			"cost %.0f, Investiture %.0f → %.0f, Strain %.2f, drew %s" % [surge.skill.investiture_cost, before,
			after_cast, strain, drew])


func _check_break_payout() -> void:
	for loop: bool in [true, false]:
		await _fresh(loop)
		var breaks: BreakPayout = taln.loadout.breaks
		var ash: SwarmType = load(ASH_WALKER)
		var at: Vector3 = taln.global_position + Vector3(8.0, 0.0, 0.0)
		for i in 12:
			swarm.spawn(ash, at + Vector3(cos(i * 0.52), 0.0, sin(i * 0.52)) * 1.5, 1.0, 1.0)
		await _ticks(1)
		var closed: Array = []
		breaks.closed.connect(func(c: Vector3, kills: int, bonus: float) -> void: closed.append([kills, bonus]))
		var motes: MoteServer = station.get_node("MoteServer")
		var motes_before: int = motes.get_count()
		breaks.open(at, 3.0)
		swarm.apply_damage_in_radius(at, 3.0, 100000.0, Damage.Type.KINETIC)
		await _ticks(ceili(Toauma.LOOP.break_window * 60.0) + 4)
		var kills: int = closed[0][0] if not closed.is_empty() else -1
		var bonus: float = closed[0][1] if not closed.is_empty() else -1.0
		if loop:
			_check("A break counts the kills it caused and drops a bonus mote of bonus_for(kills) at its centre",
					kills == 12 and is_equal_approx(bonus, BreakPayout.bonus_for(12)) and motes.get_count() > motes_before + 12,
					"kills %d, bonus %.1f, motes %d → %d" % [kills, bonus, motes_before, motes.get_count()])
		else:
			_check("Without shared_loop a break still counts but pays no bonus", kills == 12 and bonus == 0.0,
					"kills %d, bonus %.1f" % [kills, bonus])


func _check_announcements() -> void:
	await _fresh(true)
	var hud: Node = station.get_node("Hud")
	taln.toauma.add_strain(3.0)
	await _frames(2)
	var notice: String = (hud.get("_notice") as Label).text
	var gem: ToaumaGem = taln.get_node("Body/ToaumaGem") if taln.has_node("Body/ToaumaGem") else null
	if gem == null:
		for node: Node in taln.find_children("*", "ToaumaGem", true, false):
			gem = node
	var low: float = 0.0
	var high: float = 0.0
	if gem:
		taln.toauma.reset_strain()
		await _frames(1)
		low = gem.rest_energy + gem.energy_per_strain * taln.toauma.strain
		taln.toauma.add_strain(6.0)
		high = gem.rest_energy + gem.energy_per_strain * taln.toauma.strain
	_check("Toa'uma's Notice pack is announced as his doing; the gem's resting glow rises with Strain",
			notice.contains("Toa'uma") and gem != null and gem.energy_per_strain > 0.0 and high > low,
			"notice '%s', gem energy %.2f → %.2f" % [notice, low, high])
	var aware: Awareness = station.get_node("Awareness")
	aware.enabled = true
	var ring: FlashRing = station.get_node_or_null("NoiseRing")
	taln.toauma.overcharge()
	await _frames(1)
	_check("Every use of the gem shows its noise as a ring at the noise's reach", ring != null and ring.visible,
			"ring %s" % ("visible" if ring and ring.visible else "missing or hidden"))


func _check_look_toggle() -> void:
	await _fresh(true)
	var view: PixelView = station.get_node_or_null("PixelView")
	var rig: CameraRig = station.get_node("CameraRig")
	if view == null or view.viewport == null:
		_check("The look toggle switches the pixel render off and on", false, "no PixelView with a SubViewport")
		return
	var on_3d: bool = station.get_viewport().disable_3d
	var on_ortho: bool = rig.orthographic
	view.set_pixel(false)
	var off_ok: bool = not station.get_viewport().disable_3d and not rig.orthographic and not view.pixel_on
	view.set_pixel(true)
	var back_ok: bool = station.get_viewport().disable_3d == on_3d and rig.orthographic == on_ortho
	_check("toggle_look: off draws the world in the window with a perspective camera; on restores the pixel render and its projection",
			on_3d and off_ok and back_ok, "pixel 3D off %s, ortho %s; off ok %s, back ok %s" % [on_3d, on_ortho, off_ok, back_ok])
