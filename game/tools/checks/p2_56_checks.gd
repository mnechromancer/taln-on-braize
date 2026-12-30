extends "res://tools/checks/p2_41_base.gd"
## P2-56 (spec v1.71): stations five to nine. Those who aren't there and the
## nine at the back, the dark and what lights it, soldiers who fall within
## seconds, kits that change by themselves and have no names, a run where nobody
## counts and the wall with his marks; and what the later stations give him.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_56_checks.gd

var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var hud: KitHud


func _run() -> void:
	await _check_parting()
	await _check_descent()
	await _check_muster()
	await _check_stair()
	await _check_count()
	await _check_try()
	print("")
	print("MANUAL  Whether the dark can be played on a bright screen, and whether losing the kit he likes is fun or only annoying.")


## At this station, with all that comes before it Held.
func _at(id: StringName) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	meta.wipe()
	var station: KitStation = tuning.station(id)
	var before: Array[StringName] = station.after.duplicate()
	while not before.is_empty():
		var one: StringName = before.pop_back()
		if not meta.stations_held.has(one):
			meta.mark_station(one, true)
			before.append_array(tuning.station(one).after)
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	hud = run.get_node(^"KitHud")
	Cycle.director().next_seed = 56
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)


func _count_of(type_id: StringName) -> int:
	var out: int = 0
	for slot: int in run.everyone():
		if swarm.get_enemy_type(slot).id == type_id:
			out += 1
	return out


func _check_parting() -> void:
	await _at(&"parting")
	var summon: SummonKit = run.summon()
	_check("Parting: he begins with all he could do with the kit, and gets the rest there", summon.known.get(&"sling", false) and not summon.known.get(&"giant", false)
			and run.story.abilities_of(summon) == [&"hound", &"call", &"sling", &"giant", &"bull"], str(run.story.abilities_of(summon)))
	run.story._gift_left = 0.01
	await _ticks(3)
	_check("Parting: the first of it comes soon", summon.known.get(&"giant", false), "")
	taln.reset_body(Vector3(0, 0, -20))
	run._ring(run.walker, 20, Vector3(0, 0, -60), 6.0)
	await _ticks(3)
	var ghosts: int = _count_of(KitStory.NOT_THERE)
	_check("Parting: half of a wave isn't there, and looks the same", ghosts == 10 and _count_of(run.walker.id) == 10
			and run.story._ghost_types[run.walker.id].figure == run.walker.figure, "%d of 20" % ghosts)
	# They look the same, but for the ground under them.
	taln.reset_body(Vector3(0, 0, -56))
	await _ticks(3)
	var place: KitPlace = run.find_children("*", "KitPlace", true, false)[0]
	place._show_shades()
	var dark := func(at: Vector3) -> bool: return place.shaded.any(func(one: Vector3) -> bool: return Vector2(one.x - at.x, one.z - at.z).length() < 0.05)
	var right: bool = place.shaded.size() > 5
	for slot: int in run.everyone():
		right = right and dark.call(swarm.get_enemy_position(slot)) != (swarm.get_enemy_type(slot).id == KitStory.NOT_THERE)
	_check("Parting: whoever isn't there has no shadow, everybody else does", right, "%d shadows" % place.shaded.size())
	var kills: int = run.kills
	var motes: float = summon.motes
	var popped: Array[String] = []
	var hears := func(text: String, _at: Vector3) -> void: popped.append(text)
	run.popped.connect(hears)
	for slot: int in run.everyone():
		if swarm.get_enemy_type(slot).id == KitStory.NOT_THERE:
			swarm.strike(slot, 1.0, Damage.Type.KINETIC, Vector3.ZERO)
			break
	await _ticks(3)
	_check("Parting: one touch, and it is gone; no kill, no motes", _count_of(KitStory.NOT_THERE) == ghosts - 1 and run.kills == kills
			and summon.motes - motes < 0.5, "%d kills, %.2f motes" % [run.kills - kills, summon.motes - motes])
	await _seconds(KitRun.GONE_TOGETHER + 0.1)
	run.popped.disconnect(hears)
	_check("Parting: and a word over the place says so", popped == [KitText.NOT_THERE % 1], str(popped))
	swarm.clear_all()
	var full: float = run.well_health
	for i in 6:
		swarm.spawn(run.story._ghost_types[run.walker.id], run.well_at() + Vector3(i * 0.4 - 1.0, 0, 1.0), 1.0, 1.0)
	await _ticks(20)
	_check("Parting: they do nothing to the Well", is_equal_approx(run.well_health, full) and swarm.get_alive_count() == 0, "%.1f" % (full - run.well_health))
	taln.reset_body(OPEN)
	for i in 6:
		_put(run.walker if i % 2 == 0 else run.story._ghost_types[run.walker.id], OPEN + Vector3(i * 2.0 - 5.0, 0, -9.0))
	place._show_steps()
	_check("Parting: from below he sees the steps of those who are there", place._steps.visible_instance_count == 2 + 3, "%d steps" % place._steps.visible_instance_count)
	swarm.clear_all()
	run._ring(run.walker, 20, Vector3(0, 0, -60), 6.0)
	await _ticks(2)
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(20)
	_check("Parting: they all go when a Fortress falls", _count_of(KitStory.NOT_THERE) == 0, "")
	_check("Parting: with two Fortresses, two kits come back with the first", run.owned_kits().size() == 3, str(run.owned_kits().size()))
	run.outposts[1].hurt(99999.0, run.outposts[1].global_position)
	await _ticks(5)
	_check("Parting: and the last one with the second", run.owned_kits().size() == 4 and run.earth().known.get(&"walk", false), "")
	var nine: int = run.story.watchers.left()
	var one: Vector2 = run.story.station.watchers[0]
	taln.reset_body(Vector3(one.x, 0, one.y + run.story.station.watchers_go - 2.0))
	await _ticks(4)
	_check("Parting: nine at the back, and whoever he gets near is gone", nine == 9 and run.story.watchers.left() < 9 and run.story.watchers.left() > 0,
			"%d, then %d" % [nine, run.story.watchers.left()])


func _check_descent() -> void:
	await _at(&"descent")
	var dark: KitDark = run.story.dark
	var station: KitStation = run.story.station
	taln.reset_body(Vector3(0, 0, -47))
	await process_frame
	await process_frame
	var me: Vector3 = taln.global_position
	_check("Descent: he sees near himself and near the Well, and no farther", dark.sees(me + Vector3(station.sight * 0.7, 0, 0))
			and dark.sees(run.well_at() + Vector3(0, 0, -10)) and not dark.sees(me + Vector3(station.sight * 1.4, 0, 0)), "")
	_check("Descent: nobody shows through a wall of his, where he can't see his hands", run.figures.material.next_pass == null, "")
	var view: PixelView = run.find_children("*", "PixelView", true, false)[0]
	run.camera().lifted_share = 1.0
	dark._process(0.0)
	var up: float = float(view._outline.material_override.get_shader_parameter("dark"))
	run.camera().lifted_share = 0.0
	dark._process(0.0)
	_check("Descent: what stands behind it can be seen while the camera is up there, and it is dark again down here", up > 0.5 and is_equal_approx(float(view._outline.material_override.get_shader_parameter("dark")), station.dark),
			"%.2f, then %.2f" % [up, float(view._outline.material_override.get_shader_parameter("dark"))])
	var line: Color = view._outline.material_override.get_shader_parameter("edge_color")
	_check("Descent: where no light is, stone has a line round it, darker than what is lit", line == station.dark_edges and line.get_luminance() > 0.1 and line.get_luminance() < 0.4, str(line))
	_check("Descent: his map shows no more than that", not run.story.shows(me + Vector3(station.sight * 1.4, 0, 0)), "")
	var there: Vector3 = me + Vector3(-14, 0, 0)
	var before: bool = dark.sees(there)
	run.landed_hard.emit(there, 20.0, 3)
	await process_frame
	await process_frame
	var lit: bool = dark.sees(there)
	await _seconds(station.sight_landing_seconds + 0.3)
	_check("Descent: a hard landing lights the place for a while", not before and lit and not dark.sees(there), "")
	run.story._gift_left = 0.01
	await _ticks(3)
	var summon: SummonKit = run.summon()
	summon.motes = 90.0
	_check("Descent: he gets the lantern there, before giants and bulls", summon.known.get(&"lantern", false) and not summon.known.get(&"giant", false), "")
	summon.raise(&"lantern")
	await _ticks(2)
	var unit: KitUnit = summon.army()[-1]
	unit.global_position = me + Vector3(14, 0, 0)
	unit.order(unit.global_position, 0.0)
	await _ticks(2)
	await process_frame
	_check("Descent: whoever carries a lantern lights his place", dark.sees(me + Vector3(18, 0, 0)), "")
	for i in 30:
		run.landed_hard.emit(Vector3(i, 0, -90), 20.0, 1)
	await process_frame
	await process_frame
	var far: Vector4 = dark.lights[0]
	_check("Descent: never more lights than the picture takes, and his is the first", dark.lights.size() <= PixelView.MOST_LIGHTS
			and Vector3(far.x, 0, far.z).distance_to(me) < 0.5, str(dark.lights.size()))


func _check_muster() -> void:
	await _at(&"muster")
	var summon: SummonKit = run.summon()
	summon.motes = 90.0
	var cost: float = SummonKit.UNITS[&"shield"].cost
	var had: float = summon.motes
	summon.raise(&"shield")
	var paid: float = had - summon.motes
	await _ticks(2)
	var unit: KitUnit = summon.army()[-1]
	_check("Muster: a soldier costs half and stands for seconds", is_equal_approx(paid, cost * run.story.station.unit_cost)
			and absf(unit.lifetime_left - run.story.station.unit_seconds) < 0.1, "%.1f motes, %.1f s" % [paid, unit.lifetime_left])
	var fresh: float = unit.light_left()
	unit.lifetime_left = unit.lives * 0.5
	var half: float = unit.light_left()
	var last: Array[float] = []
	for i in 12:
		unit.lifetime_left = KitUnit.FLICKERS - 0.05 - i * 0.1
		last.append(unit.light_left())
	_check("Muster: his light is how long he has left, and it flickers before he falls", fresh > 0.95 and is_equal_approx(half, 0.5) and last.has(0.0) and last.max() > 0.0,
			"%.2f, %.2f, %s" % [fresh, half, last])
	unit.lifetime_left = unit.lives
	for i in 5:
		summon.raise(&"shield")
	await _ticks(2)
	summon.bind()
	await _ticks(2)
	var giant: Array[KitUnit] = summon.army().filter(func(one: KitUnit) -> bool: return one.sort == &"giant")
	_check("Muster: four of them bound into a giant last as long as a giant does", giant.size() == 1 and giant[0].lifetime_left > run.story.station.unit_seconds,
			"%.0f s" % (giant[0].lifetime_left if not giant.is_empty() else 0.0))
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(5)
	var first: int = run.owned_kits().size()
	run.outposts[1].hurt(99999.0, run.outposts[1].global_position)
	await _ticks(5)
	_check("Muster: three Fortresses, and a kit comes back with each", first == 2 and run.owned_kits().size() == 3, "%d, %d" % [first, run.owned_kits().size()])


func _check_stair() -> void:
	await _at(&"stair")
	var story: KitStory = run.story
	_check("Stair: he has all four from the start, with all they can do", run.owned_kits().size() == 4 and run.kits.all(func(kit: Kit) -> bool: return kit.next_ability() == &""), "")
	var had: Kit = run.hand
	hands.take(run.kits[2])
	_check("Stair: he can't change them himself", run.hand == had, "")
	await process_frame
	var slot: Dictionary = hud._slots[&"left"]
	_check("Stair: nothing has its name, but it has its icon", (slot.name as Label).text.is_empty() and (slot.icon as KitIcon).shown != &""
			and not (hud._bars[&"well"].name as Label).visible and not (hud._kits[0].name as Label).text.contains("Meteor") and hud._aim.text == KitText.NAMELESS[&"both"], hud._aim.text)
	hud.reset()
	hud._introduce(run.earth())
	hud._on_combo(&"pack", Vector3.ZERO, true)
	var titles: Array = hud._cards.map(func(one: Array) -> String: return one[0])
	_check("Stair: nor do the cards name it, or what is said of a kit", titles == ["{left}", "{right}", "{q}", ""] and run.called(run.hand.id) == KitText.THIS_ONE and run.called(&"earth") != KitText.NAMES[&"earth"], str(titles))
	hud.reset()
	story.kit_left = story.station.kit_warning - 0.05
	await _ticks(3)
	var strip_was: float = hud._how_long.size.x
	story.kit_left = story.station.kit_seconds * 0.9
	await _ticks(2)
	_check("Stair: how long he has this one runs along the foot of its row", hud._how_long.visible and hud._how_long.size.x > strip_was * 4.0
			and (hud._kits[run.kits.find(run.hand)].box as Control).get_global_rect().encloses(hud._how_long.get_global_rect().grow(-0.5)), "%.0f, then %.0f" % [hud._how_long.size.x, strip_was])
	story.kit_left = story.station.kit_warning - 0.05
	await _ticks(2)
	var next: Kit = story.next_kit
	_check("Stair: he sees which comes next before it does", next != null and next != run.hand and hud._next_up.visible and (hud._next_bar.icon as KitIcon).shown == next.id,
			String(next.id) if next else "")
	await process_frame
	await process_frame
	var strip: Rect2 = (hud._slots[&"left"].box as Control).get_global_rect()
	var says: Rect2 = hud._next_up.get_global_rect()
	_check("Stair: that stands left of his buttons, on none of them and not on his kits", says.end.x <= strip.position.x and says.position.y >= strip.position.y - 4.0
			and not says.intersects(hud._corner.get_global_rect()), "%s, his buttons from %s" % [says, strip.position])
	hands.press(&"left")
	story.kit_left = 0.05
	await _ticks(10)
	var waited: bool = run.hand == had
	hands.release(&"left")
	await _ticks(3)
	_check("Stair: it comes when he lets go", waited and run.hand == next and story.next_kit == null and story.kit_left > 1.0 and not hud._next_up.visible, "")
	hud.say("")
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(3)
	_check("Stair: which one is down, without its name", hud._line.text == KitText.fell(run.side_of(run.outposts[0]), false) and not "Fortress" in hud._line.text, hud._line.text)


func _check_count() -> void:
	await _at(&"count")
	for i in 8:
		meta.mark_station(&"count", false)
	run.tally.draw()
	await process_frame
	await process_frame
	_check("Count: neither the Well nor the Thunderclast has a bar, the Fortresses do", not (hud._bars[&"well"].back as Control).visible
			and not (hud._bars[&"breaker"].back as Control).visible and (hud._bars[&"left"].back as Control).visible, "")
	var menu: KitMenu = run.get_node(^"KitMenu")
	var facts: String = " ".join(menu.end_lines(Cycle.Outcome.HELD))
	_check("Count: nor does the end screen say how it stood", not facts.contains("Well"), facts)
	_check("Count: his wall has a bright mark for every run", run.tally.bright == meta.station_marks and run.tally._mine.multimesh.instance_count == meta.station_marks
			and run.tally._old.multimesh.instance_count == run.tally.room() - meta.station_marks, "%d of %d" % [run.tally.bright, run.tally.room()])
	meta.station_marks = 999
	run.tally.draw()
	_check("Count: and no more than there is room for", run.tally.bright == run.tally.room(), "")
	run._hurt_well(run.well_health - 5.0)
	await _ticks(20)
	_check("Count: nobody calls out that the Well is low", not run.story.talk._last_call.has(KitTalk.WELL_LOW), "")


# --- trying one ----------------------------------------------------------------------

func _check_try() -> void:
	await _at(&"shelf")
	var menu: KitMenu = run.get_node(^"KitMenu")
	run.story.reset()
	run.hand = null
	menu.ask_try()
	# Those, the whole way (P2-81) and the row back.
	var rows: int = menu.option_texts().size()
	_check("Try: a tester can pick any of the nine from the first start", tuning.try_on and rows == tuning.stations.size() + 2 and meta.stations_held.is_empty(), "%d rows" % rows)
	menu._shut()
	run.story.begin(tuning.station(&"muster"), true)
	await _ticks(3)
	_check("Try: he has what the stations before it give", run.story.kits_from_before().size() == 3 and run.summon().owned
			and run.summon().knows(&"giant") and run.summon().knows(&"lantern"),
			"%s, %s" % [run.story.kits_from_before(), run.summon().known.keys()])
	run._end(Cycle.Outcome.HELD)
	for i in 600:
		await physics_frame
		if menu.asks == &"end":
			break
	_check("Try: nothing of it is kept, and the end screen leads back to the nine", meta.stations_held.is_empty() and meta.station_marks == 0 and meta.memories_due == 0
			and menu.option_texts().size() == 4 and menu.option_texts()[1].ends_with(KitText.TRY_ROW), "%s" % [menu.option_texts()])
	tuning.try_on = false
	menu._held = 0.0
	menu.ask_story()
	_check("Try: one switch takes the row away", not " ".join(menu.option_texts()).contains(KitText.TRY_ROW), "%s" % [menu.option_texts()])
	tuning.try_on = true
	menu._shut()
