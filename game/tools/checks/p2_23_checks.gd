extends SceneTree
## P2-23 (gates revealed by breakers, opened with banked Agony: the gate
## data, MetaState's revealed gates, the reveal on a breaker's fall and its
## HUD notice and telemetry, the Shelf's drop in the world, the between-run
## screen's gate rows, the meta log) checks, run headless at a fixed 60 fps.
## Prints PASS/FAIL per check and exits with the number of failures. Meta
## state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_23_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const CHECKS_META := "user://checks_meta.json"
const CHECKS_TELEMETRY := "user://checks_telemetry_p2_23"
const A := preload("res://tools/telemetry_analysis.gd")
## The Shelf's drop: its seal's cell on the ridge line, and a cell just past its gate (as P2-10's GATE_CELL).
const DROP_SEAL_CELL := Vector3(-80.0, 0.0, 43.0)
const DROP_GATE_CELL := Vector3(-80.0, 0.0, 40.5)

var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_data()
	_check_meta_state()
	print("")
	await _check_reveal()
	await _check_drop()
	print("")
	await _check_screen()
	print("")
	print("MANUAL  rendered capture: the Shelf's drop shut, then open the next cycle; the reveal notice on the HUD.")
	print("")
	meta.wipe()
	paused = false
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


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


func _fresh() -> BraizeSlice:
	meta.set_aspect(&"unaspected")
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	root.add_child(slice)
	(slice.get_node("KitOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(slice.get_node("SpawnDirector") as SpawnDirector).paused = true
	(slice.get_node("Awareness") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await (slice.get_node("StationGround") as StationGround).ground_changed
	return slice


func _done(slice: BraizeSlice) -> void:
	paused = false
	slice.queue_free()
	await _frames(2)


func _gate(slice: BraizeSlice, id: StringName) -> Gate:
	for gate in slice.gates:
		if gate.def.id == id:
			return gate
	return null


func _check_data() -> void:
	var drop: GateDef = load("res://data/map/shelf_drop.tres")
	var shortcut: GateDef = load("res://data/map/shortcut_gate.tres")
	_check("Two gates: the Shelf's drop (2 Agony, revealed by the Shelf) and the short way down (3, revealed by the Descent)",
			drop.id == &"shelf_drop" and drop.cost == 2 and drop.revealed_by == &"the_shelf" and drop.kind == &"ledge"
			and shortcut.id == &"descent_shortcut" and shortcut.cost == 3 and shortcut.revealed_by == &"ninefold_descent",
			"%s %d %s; %s %d %s" % [drop.id, drop.cost, drop.revealed_by, shortcut.id, shortcut.cost, shortcut.revealed_by])


func _check_meta_state() -> void:
	meta.wipe()
	meta.grant(5)
	var refused: bool = not meta.open_gate(&"shelf_drop", 2)
	var first: bool = meta.reveal_gate(&"shelf_drop")
	var second: bool = not meta.reveal_gate(&"shelf_drop")
	meta.redirect(CHECKS_META)
	var kept: bool = meta.is_gate_revealed(&"shelf_drop") and not meta.is_gate_revealed(&"descent_shortcut")
	var opened: bool = meta.open_gate(&"shelf_drop", 2) and meta.banked_agony == 3
	var old := FileAccess.open("user://checks_meta_old.json", FileAccess.WRITE)
	old.store_string(JSON.stringify({"schema_version": 1, "caps": {}, "banked_agony": 4, "banked_total": 4,
			"opened_gates": ["descent_shortcut"]}))
	old.close()
	meta.redirect("user://checks_meta_old.json")
	var old_ok: bool = meta.revealed_gates.is_empty() and meta.is_gate_open(&"descent_shortcut")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://checks_meta_old.json"))
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check("MetaState: an unrevealed gate won't open; a reveal happens once, survives a reload, then the gate opens; older files load with none revealed",
			refused and first and second and kept and opened and old_ok,
			"refused %s, revealed %s, once %s, kept %s, opened %s, old file %s" % [refused, first, second, kept, opened, old_ok])


func _check_reveal() -> void:
	meta.wipe()
	var recorder: Telemetry = Telemetry.recorder()
	recorder.enabled = true
	recorder.directory = CHECKS_TELEMETRY
	var slice: BraizeSlice = await _fresh()
	var path: String = recorder.path
	var hud: Hud = slice.get_node("Hud")
	var revealed: Array[StringName] = []
	slice.gate_revealed.connect(func(def: GateDef) -> void: revealed.append(def.id))
	slice.fell_breaker()
	await _frames(2)
	var notice: String = hud._notice.text
	var shown: bool = hud._notice.get_parent().get_parent().visible
	var meta_ok: bool = meta.is_gate_revealed(&"shelf_drop") and not meta.is_gate_revealed(&"descent_shortcut")
	await _done(slice)
	recorder.enabled = false
	var logged: Array = A.read(path).events.filter(func(e: Dictionary) -> bool: return e.ev == "gate_reveal")
	_check("The Shelf's breaker reveals the Shelf's drop only; the HUD says so; telemetry logs it",
			revealed == [&"shelf_drop"] and meta_ok and notice == "A way can open: The Shelf's drop  (2 Agony)" and shown
			and logged.size() == 1 and logged[0].id == "shelf_drop" and int(logged[0].cost) == 2,
			"revealed %s, meta %s, notice '%s' shown %s, logged %s" % [revealed, meta_ok, notice, shown, logged])
	# A later cycle's fall reveals nothing new.
	slice = await _fresh()
	revealed.clear()
	slice.gate_revealed.connect(func(def: GateDef) -> void: revealed.append(def.id))
	slice.fell_breaker()
	await _frames(2)
	_check("A later Shelf breaker reveals nothing again", revealed.is_empty(), "%s" % [revealed])
	await _done(slice)
	for name in DirAccess.get_files_at(CHECKS_TELEMETRY):
		DirAccess.remove_absolute(CHECKS_TELEMETRY.path_join(name))


func _check_drop() -> void:
	meta.wipe()
	var slice: BraizeSlice = await _fresh()
	var ground: StationGround = slice.get_node("StationGround")
	var shut: bool = ground.is_blocked_at(DROP_SEAL_CELL.x, DROP_SEAL_CELL.z) and ground.is_blocked_at(DROP_GATE_CELL.x, DROP_GATE_CELL.z)
	slice.fell_breaker()
	await _ticks(3)
	var seal_open: bool = not ground.is_blocked_at(DROP_SEAL_CELL.x, DROP_SEAL_CELL.z)
	var gate_held: bool = ground.is_blocked_at(DROP_GATE_CELL.x, DROP_GATE_CELL.z) and _gate(slice, &"shelf_drop").is_closed()
	await _done(slice)
	_check("The Shelf's drop starts sealed; the Shelf's breaker opens the seal, but the gate behind it holds",
			shut and seal_open and gate_held, "shut %s, seal open %s, gate holds %s" % [shut, seal_open, gate_held])
	meta.grant(2)
	var opened: bool = meta.open_gate(&"shelf_drop", 2)
	slice = await _fresh()
	ground = slice.get_node("StationGround")
	await _ticks(3)
	var through: bool = not _gate(slice, &"shelf_drop").is_closed() and not ground.is_blocked_at(DROP_GATE_CELL.x, DROP_GATE_CELL.z) \
			and _gate(slice, &"descent_shortcut").is_closed()
	await _done(slice)
	_check("Opened with banked Agony, the next cycle starts with the drop's gate gone (its seal waits for the breaker); the shortcut stays shut",
			opened and through, "opened %s, through %s" % [opened, through])
	meta.wipe()


func _check_screen() -> void:
	meta.wipe()
	var recorder: Telemetry = Telemetry.recorder()
	recorder.enabled = true
	recorder.directory = CHECKS_TELEMETRY
	var slice: BraizeSlice = await _fresh()
	var screen: BetweenRunScreen = slice.get_node("BetweenRunScreen")
	Cycle.director().end_cycle(Cycle.Outcome.CLOSED)
	await _frames(2)
	var hidden: bool = screen._gate_rows.size() == 2 and not screen._gate_rows[0].visible and not screen._gate_rows[1].visible \
			and not screen._gates_title.visible
	meta.reveal_gate(&"shelf_drop")
	await _frames(1)
	var one: bool = screen._gate_rows[0].visible and not screen._gate_rows[1].visible and screen._gates_title.visible \
			and screen._gate_rows[0].text == "The Shelf's drop   (costs 2)" and screen._gate_rows[0].disabled
	_check("Between-run screen: gate rows hide until revealed; a revealed gate shows its cost",
			hidden and one, "hidden %s, one shown %s ('%s')" % [hidden, one, screen._gate_rows[0].text])
	meta.grant(4)
	var cap_index: int = screen.cap_skills.find(load("res://data/skills/settle.tres"))
	screen.raise(cap_index)
	screen.open_gate(0)
	screen.choose_aspect(1)
	var events: Array[Dictionary] = A.read_meta(CHECKS_TELEMETRY.path_join(Telemetry.META_FILE))
	var m: Dictionary = A.meta_summary(events)
	_check("Between-cycle choices go to meta.jsonl: a cap raise, a gate opened, an Aspect picked, each with the seed",
			events.size() == 3 and m.cap_raises == 1 and m.cap_agony == 2 and m.caps == {"settle": 4}
			and m.gates == ["shelf_drop"] and m.gate_agony == 2 and m.aspects == {"meteor": 1}
			and events.all(func(e: Dictionary) -> bool: return e.has("seed")), "%s" % [m])
	recorder.enabled = false
	await _done(slice)
	for name in DirAccess.get_files_at(CHECKS_TELEMETRY):
		DirAccess.remove_absolute(CHECKS_TELEMETRY.path_join(name))
	meta.wipe()
