extends SceneTree
## P2-18 (HUD readouts: a row per Surge binding, the Draw's amount, the side
## effect rolled; bargains as stat lines with a Bane line) checks, run
## headless against the Braize slice at a fixed 60 fps. Prints PASS/FAIL per
## check and exits with the number of failures. Meta state goes to
## user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_18_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const CHECKS_META := "user://checks_meta.json"
const OPEN := Vector3(20.0, 0.0, 115.0)

var station: BraizeSlice
var taln: Taln
var spawner: SpawnDirector
var ground: StationGround
var hud: Hud
var boons: Boons
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_boon_lines()
	print("")
	await _check_earthshaper_rows()
	await _check_empty_rows()
	await _check_draw_row()
	await _check_effect_note()
	await _check_bane_menu()
	print("")
	print("MANUAL  The rows' fit at 1280×720 and their legibility in play need a rendered recording.")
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


func _fresh(aspect: StringName) -> void:
	paused = false
	meta.set_aspect(aspect)
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	spawner = station.get_node("SpawnDirector")
	ground = station.get_node("StationGround")
	hud = station.get_node("Hud")
	boons = station.get_node("Boons")
	(station.get_node("Awareness") as Awareness).enabled = false
	spawner.paused = true
	await ground.ground_changed
	taln.global_position = Vector3(OPEN.x, ground.get_surface_height_at(OPEN.x, OPEN.z), OPEN.z)
	await _ticks(3)
	await _frames(2)


func _rows() -> Array[String]:
	var texts: Array[String] = []
	for label: Label in hud._surge_names:
		texts.append(label.text)
	return texts


# --- bargain text ------------------------------------------------------------

func _check_boon_lines() -> void:
	var bt: BoonTuning = load("res://data/tuning/boon_tuning.tres")
	var bad: Array[StringName] = []
	for boon: BoonDef in bt.pool:
		var digits: bool = _has_digit(boon.line) and (boon.bane_line.is_empty() or _has_digit(boon.bane_line))
		var bane_ok: bool = (boon.source == BoonDef.Source.CULTURE) == not boon.bane_line.is_empty()
		if boon.line.is_empty() or not digits or not bane_ok:
			bad.append(boon.id)
	_check("Every bargain reads as a stat line with a number; every culture bargain (and only those) has a Bane line, also numeric",
			bad.is_empty(), "off: %s" % [bad])
	var stone: BoonDef = load("res://data/boons/overcharged_stone.tres")
	var carrier: BoonDef = load("res://data/boons/carrier.tres")
	_check("Overcharged Stone: \"Surge magnitude ×1.3. +0.25 Strain per Surge.\"; Carrier: \"10% of weapon hits infect.\", Bane \"Detection range ×1.25.\"",
			stone.line == "Surge magnitude ×1.3. +0.25 Strain per Surge." and carrier.line == "10% of weapon hits infect."
			and carrier.bane_line == "Detection range ×1.25.", "'%s' / '%s' / '%s'" % [stone.line, carrier.line, carrier.bane_line])


func _has_digit(text: String) -> bool:
	for c in text:
		if c >= "0" and c <= "9":
			return true
	return false


# --- the HUD -----------------------------------------------------------------

func _check_earthshaper_rows() -> void:
	await _fresh(&"earthshaper")
	var rows: Array[String] = _rows()
	# On the shared loop (spec v1.12) a Surge costs no Investiture: its row shows
	# the key and the overcharge hold instead of a cost.
	_check("Earthshaper's HUD shows all three Surges with role, key and the overcharge hold", rows == [
			"Set  Bulwark  [LMB / RT]  hold: overcharge", "Set  Sentinel  [RMB / LT]  hold: overcharge",
			"Break  Collapse  [Q / Y]  hold: overcharge"], "%s" % [rows])


func _check_empty_rows() -> void:
	await _fresh(&"unaspected")
	var before: Array[String] = _rows()
	taln.loadout.add_skill(load("res://data/skills/upheave.tres"))
	await _frames(1)
	var after: Array[String] = _rows()
	_check("Unaspected shows Settle and two empty bindings with their keys; a Surge taken from a drop fills the next row",
			before == ["Settle  25  [LMB / RT]", "—  [RMB / LT]", "—  [Q / Y]"] and after[1].begins_with("Upheave")
			and after[1].ends_with("[RMB / LT]") and after[2] == "—  [Q / Y]", "%s → %s" % [before, after])


func _check_draw_row() -> void:
	await _fresh(&"unaspected")
	var base: String = hud._draw_name.text
	# Rooted Landing's bane is the one Draw multiplier left (P2-31 moved Deeper Draw onto the overcharge).
	boons.take(load("res://data/boons/rooted_landing.tres"))
	await _frames(1)
	var banned: String = hud._draw_name.text
	_check("The Draw row shows what a Draw gives (before the station value) and its key: +30, +23 (22.5) under Rooted Landing's bane",
			base == "Draw  +30  [E / X]" and banned == "Draw  +23  [E / X]" and is_equal_approx(taln.toauma.draw_amount(), 22.5),
			"'%s' → '%s'" % [base, banned])


func _check_effect_note() -> void:
	await _fresh(&"unaspected")
	var hidden: bool = not hud._effect.visible
	taln.toauma.used.emit(true, Toauma.Effect.OVERCHARGE)
	await _frames(1)
	var shown: bool = hud._effect.visible and hud._effect.text == "Overcharge  (Draw)"
	await _frames(roundi(hud.notice_time * 60.0) + 5)
	var gone: bool = not hud._effect.visible
	taln.toauma.used.emit(false, Toauma.Effect.MISFIRE)
	await _frames(1)
	var surge: String = hud._effect.text
	taln.toauma.used.emit(false, Toauma.Effect.NONE)
	await _frames(1)
	_check("The side effect rolled shows beside the Strain pips with what rolled it, then hides after the notice time; no effect, no note change",
			hidden and shown and gone and surge == "Misfire  (Surge)" and hud._effect.text == surge,
			"hidden %s, shown %s, gone %s, '%s'" % [hidden, shown, gone, surge])


func _check_bane_menu() -> void:
	await _fresh(&"unaspected")
	var menu: BoonOfferMenu = station.get_node("BoonOfferMenu")
	menu._open([load("res://data/boons/carrier.tres"), load("res://data/boons/overcharged_stone.tres")])
	await _frames(1)
	var texts: Array[String] = menu.option_texts()
	paused = false
	_check("The offer shows the culture's bane on its own Bane row; Toa'uma's bargains have none",
			texts.size() == 2 and texts[0].ends_with("\n      Bane: Detection range ×1.25.") and not texts[1].contains("Bane:"),
			"%s" % [texts])
