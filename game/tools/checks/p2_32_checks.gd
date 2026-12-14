extends SceneTree
## P2-32 (the playtest pass, spec v1.19: the Break row for a kit whose break
## takes no button, "hold: aim", a break's kills on the HUD and its bonus
## logged as its own income, benched Surges off the Invest offer, the bottom
## panels apart, the bots walking to motes) checks, run headless against the
## Braize slice at a fixed 60 fps. Prints PASS/FAIL per check and exits with
## the number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_32_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"

var station: BraizeSlice
var taln: Taln
var hud: Hud
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	await _check_break_rows()
	await _check_panels_apart()
	print("")
	await _check_break_income_and_notice()
	_check_income_shift()
	print("")
	await _check_benched_not_offered()
	print("")
	await _check_bot_collects()
	_check_break_table()
	print("")
	print("MANUAL  Whether the Break row and the \"caught\" line read at a glance in play needs your playtest.")
	print("")
	meta.wipe()
	paused = false
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


# --- the HUD --------------------------------------------------------------

func _check_break_rows() -> void:
	await _fresh(&"meteor")
	var meteor: Array[String] = _rows()
	await _fresh(&"doomhunter_shade")
	var shade: Array[String] = _rows()
	_check("A kit whose break takes no button names it on the Break row with what sets it off (v1.19 #1)",
			meteor[2] == "Break  Impact  land on a crowd" and shade[2] == "Break  Rend  kill a commander",
			"'%s' / '%s'" % [meteor[2], shade[2]])
	_check("Heave's row says hold: aim, the other Surges hold: overcharge",
			meteor[1] == "Move  Heave  [RMB / LT]  hold: aim" and meteor[0] == "Set  Cairn  [LMB / RT]  hold: overcharge",
			"%s" % [meteor])
	taln.loadout.add_skill(load("res://data/skills/palisade.tres") as SkillDef)
	await _frames(2)
	_check("A Surge taken onto that free button shows as any Surge row", _rows()[2].begins_with("Set  Palisade  [Q / Y]"),
			"'%s'" % _rows()[2])
	await _fresh(&"unaspected")
	_check("Without a break in the kit the empty row shows its key only", _rows()[2] == "—  [Q / Y]", "'%s'" % _rows()[2])


func _check_panels_apart() -> void:
	await _fresh(&"earthshaper")
	taln.investiture.add(10000.0, &"ambient")
	await _frames(3)
	var status: Control = hud._status_panel
	var surges: Control = hud._abilities_panel
	var shown: bool = hud._ready_mark.visible
	_check("With Invest showing, the Surge rows start right of the status panel at the project's window size",
			shown and surges.position.x >= status.position.x + status.size.x,
			"status ends %.0f, Surge rows start %.0f, window %.0f" % [status.position.x + status.size.x, surges.position.x,
			surges.get_parent_area_size().x])
	hud._notice.text = UiText.NOTICE_BANKED
	hud._notice_left = 2.0
	await _frames(3)
	var field: Control = hud._wave_panel
	var notice: Control = hud._notice.get_parent().get_parent()
	_check("A notice shows under the field panel, not over its lines",
			notice.visible and notice.position.y >= field.position.y + field.size.y,
			"field ends %.0f, notice starts %.0f" % [field.position.y + field.size.y, notice.position.y])


# --- the break's payout -----------------------------------------------------

func _check_break_income_and_notice() -> void:
	await _fresh(&"meteor")
	var swarm: SwarmServer = station.get_node("SwarmServer")
	var breaks: BreakPayout = taln.loadout.breaks
	var ash: SwarmType = load(ASH_WALKER)
	var at: Vector3 = taln.global_position + Vector3(4.0, 0.0, 0.0)
	for i in 12:
		swarm.spawn(ash, at + Vector3(cos(i * 0.52), 0.0, sin(i * 0.52)) * 1.5, 1.0, 1.0)
	await _ticks(1)
	var before: Dictionary = taln.investiture.income_by_source.duplicate()
	breaks.open(at, 3.0)
	swarm.apply_damage_in_radius(at, 3.0, 100000.0, Damage.Type.KINETIC)
	await _ticks(ceili(Toauma.LOOP.break_window * 60.0) + 4)
	await _frames(2)
	var line: String = hud._wave.text
	taln.global_position = Vector3(at.x, taln.global_position.y, at.z)
	await _ticks(90)
	var scale: float = station.region_tuning.income_scale
	var gained: float = taln.investiture.income_by_source.get(&"break", 0.0) - before.get(&"break", 0.0)
	var kills: float = taln.investiture.income_by_source.get(&"kill", 0.0) - before.get(&"kill", 0.0)
	var expect: float = BreakPayout.bonus_for(12) * scale
	_check("A break's bonus mote is income from \"break\", apart from its kills' motes (v1.19 #2)",
			absf(gained - expect) < 0.05 * expect + 0.01 and kills > 0.0,
			"break %.2f (expected %.2f), kill %.2f" % [gained, expect, kills])
	_check("The HUD's field panel says how many the break caught", line.contains("Break  12 caught"), "'%s'" % line.replace("\n", " | "))
	await _ticks(ceili(hud.notice_time * 60.0) + 10)
	await _frames(2)
	_check("And drops the line after notice_time", not hud._wave.text.contains("caught"), "'%s'" % hud._wave.text.replace("\n", " | "))


func _check_income_shift() -> void:
	var loop: LoopTuning = Toauma.LOOP
	var region: RegionTuning = load("res://data/tuning/region_tuning.tres")
	_check("Income sits on the break more than on the breaker's fall (v1.20): bonus 2 per kill, breaker 135, slice scale 0.23",
			is_equal_approx(loop.break_bonus_per_kill, 2.0) and is_equal_approx(region.breaker_income, 135.0)
			and is_equal_approx(region.income_scale, 0.23) and is_equal_approx(BreakPayout.bonus_for(20), 80.0),
			"bonus %.1f/kill, breaker %.0f, scale %.2f, bonus_for(20) %.1f" % [loop.break_bonus_per_kill, region.breaker_income,
			region.income_scale, BreakPayout.bonus_for(20)])


# --- the Invest offer ---------------------------------------------------------

func _check_benched_not_offered() -> void:
	await _fresh(&"earthshaper")
	var sentinel: SkillDef = load("res://data/skills/sentinel.tres")
	taln.loadout.add_skill(sentinel)
	var benched: Array = taln.loadout.benched().map(func(s: SkillDef) -> StringName: return s.id)
	var eligible: Array = taln.leveling.eligible().map(func(s: SkillDef) -> StringName: return s.id)
	var offered: Dictionary = {}
	for i in 60:
		for s: SkillDef in taln.leveling.offer():
			offered[s.id] = true
	_check("A benched Surge isn't offered a level; the Surge that replaced it is (v1.19 #3)",
			benched == [&"bulwark"] and not eligible.has(&"bulwark") and eligible.has(&"sentinel")
			and not offered.has(&"bulwark") and offered.has(&"sentinel"),
			"benched %s, eligible %s" % [benched, eligible])


# --- the bots -------------------------------------------------------------------

func _check_bot_collects() -> void:
	await _fresh(&"meteor")
	var motes: MoteServer = station.get_node("MoteServer")
	var bot := SliceBot.new()
	bot.taln = taln
	bot.ground = station.get_node("StationGround")
	bot.motes = motes
	bot.swarm = station.get_node("SwarmServer")
	bot.collects = true
	var p: Vector3 = taln.global_position
	motes.spawn(p + Vector3(6.0, 0.0, 0.0), 1.0)
	motes.spawn(p + Vector3(0.0, 0.0, -4.0), 1.0)
	motes.spawn(p + Vector3(30.0, 0.0, 0.0), 1.0)
	await _ticks(2)
	var target: Vector3 = bot._mote_target(1.0)
	_check("A slice bot told to collect heads for the nearest mote waiting within collect_radius",
			target != Vector3.INF and Vector2(target.x - p.x, target.z - (p.z - 4.0)).length() < 0.6,
			"target %s from %s" % [target, p])
	bot.collects = false
	_check("With collects off (the default) it has no mote target", bot._mote_target(1.0) == Vector3.INF, "")
	bot.free()


func _check_break_table() -> void:
	var analysis: GDScript = load("res://tools/telemetry_analysis.gd")
	var cycle: Dictionary = {"path": "", "finished": true,
			"header": {"aspect": "meteor", "stations": 3, "waves": 9, "wave_length": 45.0, "lull_seconds": 15.0,
			"level_cost_base": 54.0, "level_cost_growth": 1.1, "map": "braize_slice", "seed": 1, "schema": 1},
			"events": [{"ev": "break", "t": 5.0, "kills": 12, "bonus": 14.4}, {"ev": "break", "t": 9.0, "kills": 8, "bonus": 6.4}],
			"summary": {"ev": "summary", "t": 60.0, "outcome": "HELD", "income": {"kill": 30.0, "break": 10.0},
			"breaks": {"opened": 5, "kills": 20, "bonus": 20.8, "bonus_lost": 5.2}}}
	var typed: Array[Dictionary] = [cycle]
	var lines: Array[String] = analysis.break_table(analysis.aggregate_by_aspect(typed))
	var row: String = lines[1] if lines.size() > 1 else ""
	_check("The break table gives breaks that caught kills, kills per break, the bonus, the share lost and the share of income",
			row.contains("2.0 /   5.0") and row.contains("10.0 kills") and row.contains("20.8") and row.contains("25% lost")
			and row.contains("25% of income"), "'%s'" % row)


# --- helpers ----------------------------------------------------------------------

func _rows() -> Array[String]:
	var rows: Array[String] = []
	for label: Label in hud._surge_names:
		rows.append(label.text)
	return rows


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _fresh(aspect: StringName) -> void:
	paused = false
	meta.set_aspect(aspect)
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	hud = station.get_node("Hud")
	(station.get_node("Awareness") as Awareness).enabled = false
	(station.get_node("SpawnDirector") as SpawnDirector).paused = true
	await (station.get_node("StationGround") as StationGround).ground_changed
	await _frames(2)
