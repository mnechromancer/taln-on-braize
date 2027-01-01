extends "res://tools/checks/p2_41_base.gd"
## P2-47 (spec v1.62): the four-kit run's maps. Every map's layout fits its
## ground and its scene, the swarm comes down every road of it, the bigger map's
## waves take two of three roads, the fast way under a road whose outpost is
## down, one kit on the maps made for one, picking a map, and what is counted on
## each kind of ground.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_47_checks.gd

const LAYOUTS := "res://data/map/kits/%s.tres"
const PILLAR := 1.15
## The breaker is 4 m from its middle to its side.
const BREAKER_ROOM := 4.4
const TOWER_ROOM := 1.5


func _run() -> void:
	_check_layouts()
	_check_waves()
	for map: StringName in KitText.MAPS:
		await _check_map(map)
	await _check_under()
	await _check_one_kit()
	await _check_menu()
	await _check_ground()
	await _check_round()


func _layout(map: StringName) -> KitMapLayout:
	return load(LAYOUTS % map)


## From a place to the nearest stone's side.
func _room(layout: KitMapLayout, at: Vector2) -> float:
	var least: float = INF
	for pillar in layout.pillars:
		least = minf(least, pillar.distance_to(at) - PILLAR)
	for ledge in layout.ledges:
		least = minf(least, at.distance_to(at.clamp(ledge.position, ledge.end)))
	return least


## Where the breaker, which goes along these points, would get stuck.
func _narrow(layout: KitMapLayout, points: PackedVector2Array, called: StringName) -> Array[String]:
	var faults: Array[String] = []
	for i in range(1, points.size()):
		for step in 11:
			var at: Vector2 = points[i - 1].lerp(points[i], step / 10.0)
			if _room(layout, at) < BREAKER_ROOM - 1.0:
				faults.append("%s is narrow at %.0v" % [called, at])
				break
	return faults


func _check_layouts() -> void:
	for map: StringName in KitText.MAPS:
		var layout: KitMapLayout = _layout(map)
		var faults: Array[String] = []
		var half := Vector2.ONE * layout.ground_size * 0.5
		if not Rect2(layout.ground_at - half, half * 2.0).encloses(layout.rect):
			faults.append("the ground is smaller than the map")
		if layout.ledge_heights.size() != layout.ledges.size() or layout.seam_kinds.size() != layout.seams.size() \
				or layout.stretch_kinds.size() != layout.stretches.size():
			faults.append("lists that go together differ in length")
		for kind in layout.stretch_kinds:
			if not KitText.GROUNDS.has(kind):
				faults.append("no such ground: %s" % kind)
		for i in layout.seams.size():
			if _room(layout, layout.seams[i]) < TOWER_ROOM or not EarthKit.TOWERS.has(layout.seam_kinds[i]):
				faults.append("seam at %.0v" % layout.seams[i])
		for road in layout.roads:
			if not KitText.SIDES.has(road.id):
				faults.append("no words for the road %s" % road.id)
			for place: Vector2 in [road.outpost, road.guards_from, road.first_from, road.wave_from, road.wave_from_far]:
				if not layout.rect.has_point(place) or _room(layout, place) < 1.0:
					faults.append("%s: %.0v" % [road.id, place])
			# Today's map has a few stones nearer than that: the breaker walks through them.
			if map != KitMapLayout.FIRST and layout.breaker_points.is_empty():
				faults.append_array(_narrow(layout, road.points, road.id))
		if layout.breaker_points.size() > 0:
			faults.append_array(_narrow(layout, layout.breaker_points, &"the breaker's way"))
		_check("Layout %s: everything has its place" % map, faults.is_empty(), ", ".join(faults))


func _check_waves() -> void:
	var three: KitMapLayout = _layout(&"three")
	var left_out: Array[int] = []
	for wave in range(1, 4):
		for road in 3:
			if not road in three.roads_of(wave):
				left_out.append(road)
	left_out.sort()
	_check("Waves: two of the three roads, and each is left out in its turn", left_out == [0, 1, 2], str(left_out))
	_check("Waves: both roads of the first map, the one road of a kit's map",
			_layout(&"two").roads_of(5) == [0, 1] and _layout(&"gaps").roads_of(2) == [0], "")
	var one: Array = range(1, 4).map(func(wave: int) -> Array[int]: return three.roads_of(wave, true))
	_check("Three roads: with one kit a wave takes one road, and all three take turns", one.all(func(roads: Array[int]) -> bool: return roads.size() == 1)
			and one.reduce(func(seen: Array, roads: Array[int]) -> Array: return seen + roads, []).size() == 3 and one[0] != one[1] and one[1] != one[2] and one[0] != one[2], str(one))
	_check("Three roads: that lasts until the third kit, and its Fortresses have less Health than two of them have elsewhere",
			three.alone_until == 3 and three.fortress_times < 1.0 and _layout(&"two").fortress_times == 1.0 and _layout(&"two").alone_until == 2,
			"until %d kits, %.2f" % [three.alone_until, three.fortress_times])


func _check_map(map: StringName) -> void:
	scene = KitMapLayout.scene_of(map)
	await _fresh(&"meteor", true)
	var layout: KitMapLayout = run.layout
	var right: bool = layout.id == map and run.outposts.size() == layout.roads.size() \
			and run.breaker.global_position.is_equal_approx(KitMapLayout.on_ground(layout.breaker))
	for stone in run.outposts:
		right = right and stone.global_position.is_equal_approx(KitMapLayout.on_ground(layout.roads[stone.road].outpost))
	right = right and run.get_node(^"Map").get_child_count() == layout.pillars.size() + layout.ledges.size() \
			and run.get_node(^"Seams").get_child_count() == layout.seams.size()
	_check("Map %s: its scene is what its layout says" % map, right, "%d roads" % layout.roads.size())
	# One walker from everywhere a wave starts, with him out of their way.
	_quiet(KitMapLayout.on_ground(layout.breaker) + Vector3(20, 0, 0))
	taln.global_position.y = 60.0
	taln.process_mode = Node.PROCESS_MODE_DISABLED
	# Nobody joins the guards of the road whose outpost is down: they would stop the walkers (P2-49 checks them).
	var won: Dictionary[StringName, int] = run.foes.tuning.won
	run.foes.tuning.won = {}
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(20)
	run.foes.tuning.won = won
	var sent: int = 0
	for road in layout.roads:
		for from: Vector2 in [road.wave_from, road.first_from, road.wave_from_far]:
			_put(run.walker, KitMapLayout.on_ground(from), false)
			sent += 1
	var full: float = run.well_health
	var ticks: int = 0
	while swarm.get_alive_count() > 0 and ticks < 60 * 150:
		await physics_frame
		ticks += 1
	_check("Map %s: whoever starts on a road gets to the Well" % map, absf(full - run.well_health - sent * run.tuning.well_cost) < 0.1,
			"%d of %d, the last after %d s" % [roundi((full - run.well_health) / run.tuning.well_cost), sent, ticks / 60])


func _pace_under(at: Vector3) -> float:
	_quiet(at)
	hands.press(&"under")
	camera.yaw = 0.0
	hands.walk(Vector2(0, 1))
	await _ticks(40)
	var pace: float = taln.speed()
	hands.walk(Vector2.ZERO)
	hands.release(&"under")
	await _until_down()
	return pace


func _check_under() -> void:
	scene = KitMapLayout.scene_of(&"three")
	await _fresh(&"meteor", true)
	for i in 9:
		run._send_guards()
	var guards: int = run.structures().of_kind(&"kit_guard").filter(func(unit: KitUnit) -> bool: return unit.road == 0).size()
	_check("Guards: twice as many of the Well's own on each of the three roads", guards == run.tuning.guards_most * 2, "%d" % guards)
	_quiet()
	var at: Vector3 = KitMapLayout.on_ground(run.layout.roads[0].points[3]) + Vector3(0, 0, 20)
	var before: float = await _pace_under(at)
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	await _ticks(5)
	var after: float = await _pace_under(at)
	var beside: float = await _pace_under(Vector3(0, 0, -30))
	var body: KitBodyTuning = taln.body
	_check("Under: twice as fast below a road whose outpost is down, and nowhere else",
			absf(before - body.under_speed) < 0.5 and absf(after - body.under_speed * run.layout.under_pace) < 1.0 and absf(beside - body.under_speed) < 0.5,
			"%.0f before, %.0f after, %.0f under another road" % [before, after, beside])
	_check("Aim: two are left, and which", run.aim_text() == KitText.AIM_OUTPOSTS_LEFT % [2, "middle", "right"], run.aim_text())
	var hud: KitHud = run.get_node(^"KitHud")
	_check("HUD: a bar for every outpost", hud._bars.keys() == [&"well", &"left", &"middle", &"right", &"breaker"], str(hud._bars.keys()))


func _check_one_kit() -> void:
	scene = KitMapLayout.scene_of(&"gaps")
	meta.kit_runs_held = 2
	await _fresh(&"earth", false)
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	run.progress._in_spell = true
	await _seconds(8.0)
	var menu: KitMenu = run.get_node(^"KitMenu")
	_check("One kit: a kit's own map never hands him another", run.progress.kits_most == 1 and run.owned_kits().size() == 1 and menu.asks == &"", "")
	run.breaker.hurt(99999.0, run.breaker.global_position)
	await _seconds(4.0)
	paused = false
	_check("One kit: a run Held there doesn't count for the next run's kits", Cycle.director().outcome == Cycle.Outcome.HELD and meta.kit_runs_held == 2,
			"%d" % meta.kit_runs_held)
	meta.wipe()


func _check_menu() -> void:
	paused = false
	run.queue_free()
	await process_frame
	run = (load(KitMapLayout.scene_of(&"view")) as PackedScene).instantiate()
	root.add_child(run)
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 10:
		await process_frame
	var start: Array[String] = menu.option_texts()
	menu._held = 0.0
	menu.press(KitMenu.FIRST_KIT + 4)
	var maps: Array[String] = menu.option_texts()
	menu._held = 0.0
	menu.press(maps.find(maps.filter(func(row: String) -> bool: return row.ends_with(KitText.MAPS[&"view"][0]))[0]))
	for i in 10:
		await process_frame
	_check("Menu: he can pick a map, and comes back to the kits", start.size() == 11 and start[KitMenu.FIRST_KIT + 4].ends_with("Map: Long view") \
			and maps.size() == 10 and maps[-1].ends_with(KitText.BACK) and menu.maps().size() == 9 and menu.asks == &"start", ", ".join(maps))
	paused = false


func _check_ground() -> void:
	scene = KitMapLayout.scene_of(&"three")
	await _fresh(&"meteor", true)
	var on: Array[StringName] = []
	for kind: StringName in KitText.GROUNDS:
		var i: int = run.layout.stretch_kinds.find(kind)
		if i >= 0:
			on.append(run.layout.stretch_at(KitMapLayout.on_ground(run.layout.stretches[i].get_center())))
	_check("Ground: the bigger map has all four kinds", on == KitText.GROUNDS.keys(), str(on))
	_quiet(Vector3(-44, 0, -60))
	run.by_ground.clear()
	_put(run.walker, Vector3(-44, 0, -80))
	await _ticks(60)
	swarm.blast(Vector3(-44, 0, -80), 3.0, 999.0, Damage.Type.KINETIC, 1.0, 1.0, 1.0)
	taln.health.damage(20.0, Damage.Type.KINETIC)
	await _ticks(30)
	var here: KitRun.OnGround = run.by_ground.get("plague.meteor")
	_check("Ground: seconds, who fell and what he lost are counted where he stands",
			run.by_ground.size() == 1 and here != null and absf(here.seconds - 1.5) < 0.2 and here.kills == 1 and here.hurt > 15.0,
			"" if here == null else "%.1f s, %d, %.0f" % [here.seconds, here.kills, here.hurt])


## The Well in the middle, a Fortress on three sides (P2-123).
func _check_round() -> void:
	scene = KitMapLayout.scene_of(&"round")
	await _fresh(&"meteor", true)
	var layout: KitMapLayout = run.layout
	var well: Vector3 = run.well_at()
	var turned: Array[float] = []
	var sides: Array[int] = []
	for stone in run.outposts:
		var to: Vector3 = (well - stone.global_position).normalized()
		turned.append(snappedf(rad_to_deg(stone.global_basis.z.angle_to(to)), 0.1))
		sides.append(posmod(roundi(atan2(-to.x, -to.z) / (PI * 0.5)), 4))
	sides.sort()
	_check("All round: each of the three Fortresses has a side of its own and looks at the Well", turned.max() < 1.0 and sides[0] != sides[1] and sides[1] != sides[2], "%s, %s" % [turned, sides])
	var straight: KitMapLayout = _layout(&"three")
	_check("Elsewhere they look down the map", not straight.faces_well and not _layout(&"two").faces_well, "")
	var faults: Array[String] = []
	for road in layout.roads:
		var line: PackedVector2Array = road.to_outpost(layout.well)
		var middle: Vector2 = line[line.size() - 2].lerp(line[-1], 0.5)
		if line[0] != layout.well or line[-1] != road.outpost or line.size() < 4 or line.size() > road.points.size():
			faults.append("%s has %d" % [road.id, line.size()])
		if road.off(KitMapLayout.on_ground(road.outpost), well) > 0.1 or road.off(KitMapLayout.on_ground(middle), well) > 0.1 or road.off(KitMapLayout.on_ground(road.points[-1]), well) < 20.0:
			faults.append("%s doesn't end at its Fortress" % road.id)
	_check("The way under a road goes as far as its Fortress, whichever way that lies", faults.is_empty(), "%s" % [faults])
	_check("Its Thunderclast has less Health, since they keep him from it", is_equal_approx(run.breaker.max_hp, run.tuning.breaker_health * run.tuning.everything_health * layout.clast_times) and layout.clast_times < 1.0 and straight.clast_times == 1.0,
			"%.0f of %.0f" % [run.breaker.max_hp, run.tuning.breaker_health])
	_check("The words for the third side", KitText.fell("back", true) == "The Fortress at the back is down." or KitText.fell("back", true).contains("at the back"), KitText.fell("back", true))
