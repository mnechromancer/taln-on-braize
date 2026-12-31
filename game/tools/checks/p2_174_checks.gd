extends "res://tools/checks/p2_41_base.gd"
## P2-174 checks: the first round of comfort and looks on the five Desolations (spec
## v2.85). The days before each one at the place itself, what stands there for each
## lesson, the fires that say which road a Fused comes down, its lights that go to him,
## and what the start screen says while a Desolation waits.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_174_checks.gd

var tuning: KitCycleTuning
var menu: KitMenu


func _run() -> void:
	tuning = KitCycle.TUNING
	await _fresh()
	await _check_days()
	await _check_places()
	await _check_fires()
	await _check_home()
	await _check_waits()
	await _check_people()
	await _check_hold()
	print("\nMANUAL  How each place looks in the days before, a day going by, the fires from far off, the lights on their way to him.")


## At the place where that one is, as the screens before it lead there.
func _begin(of: KitCycle.State) -> void:
	scene = KitMapLayout.scene_of(KitCycle.map_of(of))
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	await _ticks(12)
	menu = run.get_node(^"KitMenu") as KitMenu
	menu._shut()
	menu.cycle.begin(of)
	await _ticks(10)


func _made(at: int, part: KitCycle.Part, level: int = 0) -> KitCycle.State:
	meta.wipe()
	var of: KitCycle.State = KitCycle.fresh(5)
	KitCycle.take_kit(of, &"meteor")
	KitCycle.take_kit(of, &"earth")
	of.at = at
	of.days = 3
	of.part = part
	for lesson in KitCycle.LESSONS:
		if level > 0:
			of.lessons[lesson] = level
	return of


func _pick(lesson: StringName) -> void:
	menu._held = 0.0
	menu.press(KitCycle.LESSONS.find(lesson))
	await process_frame


func _down(one: KitFused.One) -> void:
	swarm.set_enemy_hurt_mult(one.slot, 1.0)
	swarm.strike(one.slot, 1.0e6, Damage.Type.KINETIC, Vector3.ZERO)


func _pieces() -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(run.cycle.taught.get_children())
	return out


# --- the days before --------------------------------------------------------------------

func _check_days() -> void:
	var of: KitCycle.State = _made(0, KitCycle.Part.TEACH)
	await _begin(of)
	_check("Days: he is at the place, with the lessons beside it, and the world goes on", run.cycle.days != null and menu.asks == &"cycle_teach" and not paused and camera.lifted_share >= 1.0, menu.asks)
	_check("Days: a click beside the rows doesn't take the mouse from him", camera.capture_locked, "")
	_check("Days: nothing of the HUD is there", not (run.get_node(^"KitHud") as KitHud).visible, "")
	var folk: KitTownsfolk = (run.find_children("*", "KitTown", true, false)[0] as KitTown).folk
	var was: Array = folk.all.map(func(one: KitTownsfolk.One) -> Vector3: return one.at)
	await _ticks(480)
	_check("Days: people go about", range(was.size()).any(func(i: int) -> bool: return folk.all[i].at.distance_to(was[i]) > 1.0), "")
	_check("Days: nobody comes, and it is no time he has fought", swarm.get_alive_count() == 0 and Cycle.director().play_time < 0.1 and run.wave == 0, "%d" % swarm.get_alive_count())
	var pause := run.pause_menu
	_check("Days: the pause doesn't open over it", not pause.can_open(), "")
	await _pick(&"drill")
	_check("Days: a lesson is a day less", of.days == 2 and of.knows(&"drill") == 1, "%d" % of.days)
	_check("Days: what they learned isn't there before the next morning", run.units().is_empty(), "")
	await _ticks(ceili(tuning.day_goes * 60.0) + 40)
	_check("Days: then three with spears are", run.units().size() == tuning.drill[0], "%d" % run.units().size())
	await _pick(&"masons")
	await _pick(&"bronze")
	await _ticks(ceili(tuning.day_goes * 60.0) + 40)
	_check("Days: two in a row, and both are there", run.earth().walls.size() > 0 and _pieces().size() == 1, "%d walls, %d pieces" % [run.earth().walls.size(), _pieces().size()])
	_check("Days: it is as light as before", absf(((run.get_node(^"KitPlace") as KitPlace).pushed[&"kit_storm"] as Vector4).y) < 0.001, "")
	_check("Days: once they are over he can only go", of.part == KitCycle.Part.FIGHT and menu._rows.size() == KitCycle.LESSONS.size() + 2, "")
	menu._held = 0.0
	menu.press(KitCycle.LESSONS.size())
	await _ticks(ceili((tuning.days_dark.x + tuning.days_dark.y) * 60.0) + 20)
	_check("They come: the camera is behind him, the HUD is there", run.cycle.days == null and camera.lifted_share <= 0.0 and (run.get_node(^"KitHud") as KitHud).visible and hands.by_player == false, "")
	_check("They come: the mouse turns the view again", not camera.capture_locked, "")
	_check("They come: nothing dark is left", run.cycle.get_children().all(func(one: Node) -> bool: return one is not KitDays), "")
	_check("They come: who stood there still does", run.units().size() == tuning.drill[0] and run.earth().walls.size() > 0, "%d" % run.units().size())
	for i in 2400:
		if run.wave > 0:
			break
		await physics_frame
	await _ticks(30)
	_check("They come: the first of them are on their way", run.wave > 0 and swarm.get_alive_count() > 0, "%d" % run.wave)
	_check("One day is a day", KitText.counted(KitText.CYCLE_DAYS % 1).begins_with("1 day until"), KitText.counted(KitText.CYCLE_DAYS % 1))


# --- what stands there ------------------------------------------------------------------

func _check_places() -> void:
	for at in KitCycle.RETURNS:
		await _begin(_made(at, KitCycle.Part.FIGHT, 2))
		var place: StringName = tuning.places[at]
		var pieces: Array[Node3D] = _pieces()
		var own: Dictionary[Node, bool] = {}
		for road in run.cycle.taught.fires:
			for flame: Node in road:
				own[flame] = true
		var fires: int = own.size()
		_check("%s: something stands there for every lesson that shows itself no other way" % place, pieces.size() - fires == KitTaught.PIECES.size() * 2, "%d" % (pieces.size() - fires))
		var bad: Array[String] = []
		for one in pieces:
			if not run.on_map(one.global_position, 0.5) or run.is_stone_at(one.global_position + Vector3.UP * 0.9, 0.7):
				bad.append("%s %.1f %.1f" % [one.name, one.global_position.x, one.global_position.z])
		_check("%s: on open ground" % place, bad.is_empty(), ", ".join(bad))
		var close: Array[String] = []
		for i in pieces.size():
			for k in i:
				if pieces[i].global_position.distance_to(pieces[k].global_position) < 2.0:
					close.append("%s %s" % [pieces[i].global_position, pieces[k].global_position])
		_check("%s: none in another" % place, close.is_empty(), ", ".join(close))
		var under: Array[String] = []
		for one in pieces:
			if _off_the_road(one.global_position) < 1.8:
				under.append("%.1f %.1f: %.1f" % [one.global_position.x - run.well_at().x, one.global_position.z - run.well_at().z, _off_the_road(one.global_position)])
		_check("%s: none on a road" % place, under.is_empty(), ", ".join(under))
		_check("%s: fires along each road" % place, run.cycle.taught.fires.size() == run.layout.roads.size() and run.cycle.taught.fires.all(func(road: Array) -> bool: return road.size() >= 3), "%d" % fires)
		var walls: Array = run.cycle.wall_places(2).map(func(one: Array) -> float: return (one[0] as Vector3).distance_to(run.well_at()))
		_check("%s: the masons' walls stand before the place, not at the far end of the road" % place, walls.size() >= 2 and walls.all(func(far: float) -> bool: return far > 8.0 and far < 26.0), "%s" % [walls])
		_check("%s: nothing of it is in anybody's way" % place, run.cycle.taught.find_children("*", "CollisionObject3D", true, false).is_empty(), "")
	await _begin(_made(0, KitCycle.Part.FIGHT, 0))
	_check("Where they know nothing nothing stands", _pieces().is_empty(), "%d" % _pieces().size())


# --- the fires -------------------------------------------------------------------------

func _check_fires() -> void:
	var of: KitCycle.State = _made(1, KitCycle.Part.FIGHT)
	of.lessons[&"signals"] = 1
	await _begin(of)
	var taught: KitTaught = run.cycle.taught
	var all := func() -> int:
		var many: int = 0
		for road in taught.fires.size():
			many += taught.lit(road)
		return many
	_check("Fires: none burns before anybody comes", all.call() == 0, "%d" % all.call())
	_quiet()
	run.cycle._clock = tuning.fused_at[1][0] - tuning.signals_before - 0.05
	await _ticks(15)
	var road: int = run.cycle._road
	var many: int = taught.fires[road].size()
	_check("Fires: they see it, and the farthest one on its road is lit first", taught.lit(road) == 1 and taught.fires[road][many - 1].visible and run.fused.ones.is_empty(), "%d" % taught.lit(road))
	await _ticks(ceili(tuning.fire_next * many * 60.0) + 10)
	_check("Fires: then all of that road's, and no other's", taught.lit(road) == many and all.call() >= many, "%d" % all.call())
	_check("Fires: the small map has them", taught.burning().size() == many, "%d" % taught.burning().size())
	run.cycle._clock = tuning.fused_at[1][0]
	await _ticks(5)
	_check("Fires: it comes down that road", run.fused.ones.size() == 1 and _road_of(run.fused.ones[0].at) == road, "%s" % [run.fused.ones.size()])
	var legend: Array = (run.find_children("*", "KitLegend", true, false)[0] as KitLegend).rows().map(func(row: Array) -> String: return row[1])
	_check("Fires: and beside it stands what they are", legend.has(KitText.LEGEND[&"fire"]) and legend.has(KitText.LEGEND[&"fused"]), "%s" % [legend])
	await _ticks(ceili(tuning.fires_least * 60.0) + 20)
	_check("Fires: they burn for as long as it is there", taught.lit(road) == many, "%d" % taught.lit(road))
	_down(run.fused.ones[0])
	await _ticks(20)
	_check("Fires: and no longer", all.call() == 0, "%d" % all.call())
	of.lessons.clear()


## How far that is from the nearest road, but for its last steps to what he guards.
func _off_the_road(at: Vector3) -> float:
	var near: float = INF
	for road in run.layout.roads:
		for i in road.points.size() - 1:
			near = minf(near, Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), road.points[i], road.points[i + 1]).distance_to(Vector2(at.x, at.z)))
	return near


## Which road is nearest there.
func _road_of(at: Vector3) -> int:
	var best: int = -1
	var near: float = INF
	for road in run.layout.roads.size():
		var line: PackedVector2Array = run.layout.roads[road].points
		for i in line.size() - 1:
			var off: float = Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), line[i], line[i + 1]).distance_to(Vector2(at.x, at.z))
			if off < near:
				near = off
				best = road
	return best


# --- its lights ------------------------------------------------------------------------

func _check_home() -> void:
	scene = KitMapLayout.scene_of(&"two")
	meta.wipe()
	await _fresh()
	run.take_kit(run.meteor())
	_quiet()
	var one: KitFused.One = run.fused.send(&"fused_skater", OPEN + Vector3(0.0, 0.0, -9.0), 1.0, 3)
	one.cool = 1.0e9
	await _ticks(3)
	one.out.assign([KitFused.ARTS.find(&"meteor.left"), KitFused.ARTS.find(&"plague.left")])
	var came: Array[Color] = []
	run.fused.home.came.connect(func(color: Color) -> void: came.append(color))
	_down(one)
	await _ticks(4)
	_check("Lights: one that is down leaves all it had", run.fused.home.all.size() == 3 and came.is_empty(), "%d" % run.fused.home.all.size())
	_check("Lights: each in the color of what put it out, or its own", run.fused.home.all.map(func(light: KitFusedLights.Light) -> Color: return light.color) == [KitLook.kit_color(&"meteor"), KitLook.kit_color(&"plague"), KitLook.foe_light()], "")
	taln.global_position += Vector3(12.0, 0.0, 6.0)
	await _ticks(150)
	_check("Lights: they get to him wherever he goes", came.size() == 3 and run.fused.home.all.is_empty(), "%d" % came.size())
	run.fused.home.rise(taln.global_position, [Color.WHITE] as Array[Color])
	run.fused.reset()
	_check("Lights: begun again, none is left", run.fused.home.all.is_empty(), "")


# --- one that waits --------------------------------------------------------------------

func _check_waits() -> void:
	meta.wipe()
	menu = run.get_node(^"KitMenu") as KitMenu
	menu.ask_past()
	await process_frame
	_check("Waits: with none he begins one there", menu.option_texts()[0].contains(KitText.CYCLE_ROW), menu.option_texts()[0])
	var of: KitCycle.State = _made(1, KitCycle.Part.TEACH)
	of.people = 1234
	of.days = 1
	KitCycle.keep(of)
	menu.ask_past()
	await process_frame
	var first: String = menu.option_texts()[0]
	_check("Waits: the first row goes on, and says where, how long and how many", first.contains(KitCycleScreens.place_name(of)) and KitCycleScreens.waits(of).contains("1 day until") and KitCycleScreens.waits(of).contains("1,234"), "%s / %s" % [first, KitCycleScreens.waits(of)])
	_check("Waits: the other one stands below it", menu.option_texts()[1].contains(KitText.CYCLE_ROW), menu.option_texts()[1])
	of.part = KitCycle.Part.HOLD
	KitCycle.keep(of)
	_check("Waits: on Braize it says that", KitCycleScreens.where(KitCycle.kept()) == KitText.CYCLE_TO_HOLD and not KitCycleScreens.waits(KitCycle.kept()).contains("day"), KitCycleScreens.waits(KitCycle.kept()))
	menu._shut()


## The row of people on the screens after a Desolation and after a hold.
func _check_people() -> void:
	var of: KitCycle.State = _made(1, KitCycle.Part.AFTER, 1)
	of.before = 1000
	of.people = 600
	of.forgets = 1
	menu.cycle.go_on(of)
	await process_frame
	var row: PeopleLeft = _row()
	var title := menu._column.get_child(0) as Label
	_check("People: the row begins with all who were there", row != null and row._shown == PeopleLeft.MANY and title.text == KitText.CYCLE_LIVED % ["1,000", "1,000"], title.text)
	await _ticks(ceili((PeopleLeft.WAITS + PeopleLeft.TAKES) * 60.0) + 10)
	_check("People: then it stands at who still lives, the number too", row._shown == roundi(PeopleLeft.MANY * 0.6) and title.text == KitText.CYCLE_LIVED % ["600", "1,000"] and not row.is_processing(), "%d, %s" % [row._shown, title.text])
	await _pick(KitCycle.LESSONS[0])
	await process_frame
	row = _row()
	_check("People: it doesn't count again once he has picked what they forget", row == null or row._shown == roundi(PeopleLeft.MANY * 0.6), "" if row == null else "%d" % row._shown)
	of = _made(1, KitCycle.Part.WAY)
	of.before = 600
	of.people = 900
	of.years.assign([340])
	of.held.assign([118])
	menu.cycle._ask_years(of)
	await process_frame
	row = _row()
	title = menu._column.get_child(0) as Label
	_check("People: over the years the row gets longer", row._shown == roundi(PeopleLeft.MANY * 600.0 / 900.0), "%d" % row._shown)
	await _ticks(ceili((PeopleLeft.WAITS + PeopleLeft.TAKES) * 60.0) + 10)
	_check("People: to all there are now, and all the years", row._shown == PeopleLeft.MANY and title.text == KitText.counted(KitText.CYCLE_YEARS % 340), "%d, %s" % [row._shown, title.text])
	menu._shut()


func _row() -> PeopleLeft:
	for one in menu._column.get_children():
		if one is PeopleLeft and not one.is_queued_for_deletion():
			return one
	return null


func _check_hold() -> void:
	var of: KitCycle.State = _made(0, KitCycle.Part.HOLD, 2)
	await _begin(of)
	_check("On Braize nothing of it stands", run.cycle.taught == null and run.cycle.days == null and run.cycle.hold != null, "")
