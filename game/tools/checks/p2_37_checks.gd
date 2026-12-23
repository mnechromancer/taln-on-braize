extends SceneTree
## Automated checks for P2-37 (spec v1.46, a test in two ways, both off by
## default): an outpost that falls on the lane map takes all Strain off, or
## Strain wears off by itself.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_37_checks.gd
## Exit code is the number of failed checks.

const MAP := "res://scenes/lane_map.tscn"
## Out of every strike and out of the lane.
const AWAY := Vector3(40.0, 4.0, 0.0)

var failures: int = 0
var map: LaneMap
var lane: Region
var taln: Taln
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
	await _check_on()
	await _check_notices()
	await _check_quiet()
	await _check_fades()
	print("")
	print("MANUAL  Whether far throws feel freer, and whether it makes an outpost worth more.")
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


## A fresh lane map with the test on or off, Taln out of the way, no wave due
## and no constructs sent.
func _fresh(on: bool, fades: bool = false) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	meta.set_aspect(&"meteor")
	map = (load(MAP) as PackedScene).instantiate()
	map.allies_on = false
	map.lane_tuning.outpost_clears_strain = on
	map.lane_tuning.strain_fades = fades
	root.add_child(map)
	lane = map.regions[0]
	taln = map.get_node("Taln")
	await (map.get_node("StationGround") as StationGround).ground_changed
	map.wave_left = 100000.0
	taln.global_position = AWAY
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()
	await _ticks(3)


func _fell_one() -> void:
	var outpost: LaneOutpost = map.front_outpost(lane)
	outpost._wear(outpost.hp)


func _hud() -> Hud:
	return map.get_node("Hud")


# --- checks ----------------------------------------------------------------

func _check_off() -> void:
	var saved: LaneTuning = load("res://data/tuning/lane_tuning.tres")
	_check("both ways are off as saved", not saved.outpost_clears_strain and not saved.strain_fades,
			"%s, %s" % [saved.outpost_clears_strain, saved.strain_fades])
	await _fresh(false)
	taln.toauma.add_strain(5.0)
	_fell_one()
	await _ticks(2)
	_check("off: Strain stays when an outpost falls", is_equal_approx(taln.toauma.strain, 5.0), "%.1f" % taln.toauma.strain)
	map.lane_tuning.strain_fade_seconds = 0.5
	await _ticks(60)
	_check("off: nor does it wear off", is_equal_approx(taln.toauma.strain, 5.0), "%.1f" % taln.toauma.strain)
	map.lane_tuning.strain_fade_seconds = saved.strain_fade_seconds
	_check("off: the Strain row says what it said", _hud()._strain_hint.text == UiText.STRAIN_HINT, _hud()._strain_hint.text)


func _check_on() -> void:
	await _fresh(true)
	var told: Array[float] = []
	map.strain_cleared.connect(func(had: float) -> void: told.append(had))
	_check("on: the Strain row says an outpost clears it", _hud()._strain_hint.text == UiText.STRAIN_HINT_CLEARS, _hud()._strain_hint.text)
	taln.toauma.add_strain(5.0)
	var before: float = taln.toauma.side_effect_chance()
	_fell_one()
	await _ticks(2)
	_check("on: an outpost's fall takes all Strain off", taln.toauma.strain == 0.0 and told == ([5.0] as Array[float]), "%.1f left, told %s" % [taln.toauma.strain, told])
	_check("so a far throw goes wrong as seldom as at the start",
			is_equal_approx(taln.toauma.side_effect_chance(), taln.toauma.tuning.p_base) and before > taln.toauma.side_effect_chance(),
			"%.2f, was %.2f" % [taln.toauma.side_effect_chance(), before])
	_check("and the HUD says so", _hud()._notice.text == UiText.STRAIN_CLEARED and _hud()._notice_left > 0.0, _hud()._notice.text)
	taln.toauma.add_strain(2.0)
	_fell_one()
	await _ticks(2)
	_check("the second outpost does it again", taln.toauma.strain == 0.0 and told.size() == 2, "%.1f, %d times" % [taln.toauma.strain, told.size()])


func _check_notices() -> void:
	await _fresh(true)
	var packs: Array[float] = []
	taln.toauma.notice.connect(func(threshold: float, _hunters: int, _lifetime: float) -> void: packs.append(threshold))
	taln.toauma.add_strain(3.0)
	_fell_one()
	taln.toauma.add_strain(3.0)
	await _ticks(2)
	_check("a pack that came for him doesn't come twice", packs == ([3.0] as Array[float]), str(packs))
	taln.toauma.add_strain(3.0)
	_check("the next still comes at 6", packs == ([3.0, 6.0] as Array[float]), str(packs))
	map.reset_for_cycle()
	taln.toauma.add_strain(3.0)
	_check("a new run arms them all", packs == ([3.0, 6.0, 3.0] as Array[float]), str(packs))


func _check_quiet() -> void:
	await _fresh(true)
	var told: Array[float] = []
	map.strain_cleared.connect(func(had: float) -> void: told.append(had))
	_hud()._notice.text = ""
	_fell_one()
	await _ticks(2)
	_check("with no Strain it says nothing", told.is_empty() and _hud()._notice.text != UiText.STRAIN_CLEARED, "%d told" % told.size())


func _check_fades() -> void:
	await _fresh(false, true)
	_check("wearing off: the Strain row says so", _hud()._strain_hint.text == UiText.STRAIN_HINT_FADES, _hud()._strain_hint.text)
	var kept: float = map.lane_tuning.strain_fade_seconds
	map.lane_tuning.strain_fade_seconds = 2.0
	taln.toauma.add_strain(2.5)
	await _ticks(100)
	_check("not before its time", is_equal_approx(taln.toauma.strain, 2.5), "%.1f" % taln.toauma.strain)
	taln.toauma.add_strain(1.0)
	await _ticks(100)
	_check("each throw starts the time again", is_equal_approx(taln.toauma.strain, 3.5), "%.1f" % taln.toauma.strain)
	await _ticks(30)
	_check("then 1 comes off", is_equal_approx(taln.toauma.strain, 2.5), "%.1f" % taln.toauma.strain)
	await _ticks(125)
	_check("and 1 more after as long again", is_equal_approx(taln.toauma.strain, 1.5), "%.1f" % taln.toauma.strain)
	await _ticks(250)
	_check("down to none", taln.toauma.strain == 0.0, "%.1f" % taln.toauma.strain)
	_fell_one()
	taln.toauma.add_strain(4.0)
	_fell_one()
	await _ticks(2)
	_check("an outpost's fall takes nothing off then", is_equal_approx(taln.toauma.strain, 4.0), "%.1f" % taln.toauma.strain)
	map.lane_tuning.strain_fade_seconds = kept
