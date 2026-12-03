extends SceneTree
## P2-24 (the meta curve: known skills, the between-run screen's cap rows for
## known skills and the next kit, the bots' MetaPolicy, cycles in a row with
## meta kept, the table by cycle index) checks, run headless at a fixed 60
## fps. Prints PASS/FAIL per check and exits with the number of failures.
## Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_24_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const CHECKS_META := "user://checks_meta.json"
const RunBot := preload("res://tools/bots/run_bot.gd")
const MetaPolicy := preload("res://tools/bots/meta_policy.gd")
const A := preload("res://tools/telemetry_analysis.gd")
## Seconds of play per cycle in the two-cycle bot run.
const BOT_SECONDS := 30.0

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
	await _check_known()
	await _check_rows()
	print("")
	await _check_policy()
	await _check_cycles()
	_check_table()
	print("")
	print("MANUAL  run_bot.gd --slice --aspect=all --seeds=1,2,3 --cycles=5 for the meta curve by cycle index.")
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


func _fresh(aspect: StringName) -> BraizeSlice:
	meta.set_aspect(aspect)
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


func _ids(list: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id in list:
		out.append(String(id))
	out.sort()
	return out


func _check_known() -> void:
	meta.wipe()
	var slice: BraizeSlice = await _fresh(&"earthshaper")
	var start: Array[String] = _ids(meta.known_skills)
	slice.take_kit(load("res://data/skills/palisade.tres"))
	await _frames(1)
	var grew: bool = meta.is_skill_known(&"palisade")
	await _done(slice)
	meta.redirect(CHECKS_META)
	var kept: bool = meta.is_skill_known(&"palisade") and meta.is_skill_known(&"bulwark")
	_check("Known skills: a cycle's starting kit and innate skill become known, a kit take adds one, and they survive a reload",
			start == ["bearer_of_agonies", "breaking_stroke", "bulwark", "collapse", "sentinel"] and grew and kept,
			"start %s, palisade %s, kept %s" % [start, grew, kept])
	var old := FileAccess.open("user://checks_meta_old.json", FileAccess.WRITE)
	old.store_string(JSON.stringify({"schema_version": 1, "caps": {}, "banked_agony": 2, "banked_total": 2}))
	old.close()
	meta.redirect("user://checks_meta_old.json")
	var old_ok: bool = meta.known_skills.is_empty() and meta.banked_agony == 2
	var old_known: int = meta.known_skills.size()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://checks_meta_old.json"))
	meta.redirect(CHECKS_META)
	_check("A file from before P2-24 loads with no known skills", old_ok, "%d known" % old_known)
	meta.wipe()


func _row(screen: BetweenRunScreen, id: StringName) -> Button:
	for i in screen.cap_skills.size():
		if screen.cap_skills[i].id == id:
			return screen._cap_rows[i]
	return null


func _check_rows() -> void:
	meta.wipe()
	var slice: BraizeSlice = await _fresh(&"earthshaper")
	var screen: BetweenRunScreen = slice.get_node("BetweenRunScreen")
	Cycle.director().end_cycle(Cycle.Outcome.CLOSED)
	await _frames(2)
	var shown: int = screen._cap_rows.filter(func(b: Button) -> bool: return b.visible).size()
	var earth: bool = shown == 5 and _row(screen, &"bulwark").visible and not _row(screen, &"palisade").visible \
			and not _row(screen, &"heave").visible
	screen.choose_aspect(1)  # Meteor next: its kit shows before it's ever owned.
	var meteor: bool = _row(screen, &"heave").visible and _row(screen, &"impact").visible and _row(screen, &"bulwark").visible
	_check("Cap rows show the skills Taln has owned and the next Aspect's starting kit, and nothing else",
			earth and meteor and screen._cap_rows.size() == 31,  # P2-30: Collapse's row (once the slice is rebuilt).
			"shown after Earthshaper %d, Earthshaper rows %s, Meteor's kit shown %s" % [shown, earth, meteor])
	await _done(slice)
	meta.wipe()


func _check_policy() -> void:
	meta.wipe()
	var slice: BraizeSlice = await _fresh(&"earthshaper")
	var screen: BetweenRunScreen = slice.get_node("BetweenRunScreen")
	var aspect: AspectDef = load("res://data/aspects/earthshaper.tres")
	Cycle.director().end_cycle(Cycle.Outcome.CLOSED)
	await _frames(2)
	meta.reveal_gate(&"shelf_drop")
	meta.grant(3)
	var policy := MetaPolicy.new()
	var first: Dictionary = policy.act(screen, aspect)
	var gate_first: bool = first.gates == ["shelf_drop"] and first.caps == 0 and meta.banked_agony == 1
	meta.grant(5)
	var second: Dictionary = policy.act(screen, aspect)
	# 6 points: three raises from cap 3 (2 each) across Earthshaper's starting skills, none outside them.
	var raised: int = 0
	for skill: SkillDef in aspect.starting_skills:
		raised += meta.get_cap(skill.id) - 3
	var caps_ok: bool = second.caps == 3 and raised == 3 and meta.banked_agony == 0 and meta.get_cap(&"heave") == 3
	_check("MetaPolicy opens the cheapest revealed gate first, then raises the cheapest caps in its Aspect's kit",
			gate_first and caps_ok, "first %s, second %s, raised %d, left %d" % [first, second, raised, meta.banked_agony])
	await _done(slice)
	meta.wipe()


func _check_cycles() -> void:
	meta.wipe()
	meta.set_aspect(&"meteor")
	var aspect: AspectDef = load("res://data/aspects/meteor.tres")
	var policy := MetaPolicy.new()
	var after := func(slice: BraizeSlice) -> void:
		meta.reveal_gate(&"shelf_drop")
		meta.grant(6)  # Enough for the gate and two raises, whatever the bot banked.
		policy.act(slice.get_node("BetweenRunScreen"), aspect)
	var first: Dictionary = await RunBot.run_slice_one(self, 2401, &"meteor", BOT_SECONDS, Callable(), after)
	var caps: Dictionary = {}
	var gate_open: Array[bool] = [false]
	var setup := func(slice: BraizeSlice, _bot: SliceBot) -> void:
		var taln: Taln = slice.get_node("Taln")
		for skill: SkillDef in aspect.starting_skills:
			caps[String(skill.id)] = taln.loadout.get_cap(skill.id)
		for gate: Gate in slice.gates:
			if gate.def.id == &"shelf_drop":
				gate_open[0] = not gate.is_closed()
	var second: Dictionary = await RunBot.run_slice_one(self, 2402, &"meteor", BOT_SECONDS, setup)
	var raised: int = 0
	for id: String in caps:
		raised += int(caps[id]) - 3
	_check("Two cycles in a row keep meta: the second starts with the gate the policy opened and the caps it raised",
			first.aspect == &"meteor" and second.aspect == &"meteor" and gate_open[0] and raised == 2,
			"second cycle caps %s, Shelf's drop open %s" % [caps, gate_open[0]])
	meta.wipe()


func _cycle(aspect: String, seed: int, levels: Array) -> Dictionary:
	var header: Dictionary = A.FALLBACK.duplicate()
	header.merge({"ev": "cycle_begin", "aspect": aspect, "seed": seed}, true)
	var all: Array[Dictionary] = [header]
	for e: Dictionary in levels:
		all.append(e)
	var summary: Dictionary = {"ev": "summary", "outcome": "CLOSED", "time": 60.0, "banked": 3}
	all.append(summary)
	return {"path": "synthetic", "events": all, "header": header, "summary": summary, "finished": true}


func _check_table() -> void:
	var lv := func(choice: String) -> Dictionary: return {"ev": "level", "t": 10.0, "n": 0, "choice": choice, "cost": 54.0, "station": 0}
	var entries: Array[Dictionary] = [
		{"index": 1, "cycle": _cycle("meteor", 101, [lv.call("heave"), lv.call("consolidate")])},
		{"index": 2, "cycle": _cycle("meteor", 102, [lv.call("heave"), lv.call("heave"), lv.call("impact")])},
	]
	var events: Array[Dictionary] = [
		{"ev": "gate_open", "id": "shelf_drop", "cost": 2, "seed": 101, "aspect": "meteor"},
		{"ev": "cap_raise", "id": "heave", "cap": 4, "cost": 2, "seed": 102, "aspect": "meteor"},
		# Another Aspect's choices after a cycle with the same seed don't count here.
		{"ev": "cap_raise", "id": "bulwark", "cap": 4, "cost": 2, "seed": 101, "aspect": "earthshaper"},
	]
	var groups: Dictionary = A.aggregate_by_cycle_index(entries, events)
	var one: Dictionary = groups.get("meteor #1", {})
	var two: Dictionary = groups.get("meteor #2", {})
	var table: Array[String] = A.cycle_index_table(groups)
	_check("aggregate_by_cycle_index: per Aspect and cycle index, Agony banked and spent on gates or caps, presses split",
			one.get("mean_gate_agony", -1.0) == 2.0 and two.get("mean_cap_agony", -1.0) == 2.0 and one.get("mean_real", -1.0) == 1.0
			and one.get("mean_consolidates", -1.0) == 1.0 and two.get("mean_real", -1.0) == 3.0 and two.get("mean_banked", -1.0) == 3.0
			and table.size() == 3 and table[1].begins_with("meteor #1") and table[2].begins_with("meteor #2"),
			"\n    " + "\n    ".join(table))
