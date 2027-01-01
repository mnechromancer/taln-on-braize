extends "res://tools/checks/p2_41_base.gd"
## P2-96 checks: every map of Braize with a look of its own and something behind it
## that has nine lights (spec v2.10). Each map's land and landmark, a light that goes
## out for a run he Holds and one that comes back when the Well closes, the file, where
## none of it is, the first look at a place, the last look up when a run is over, what
## the end screen says, what they say about it.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_96_checks.gd

const FOLDER := "res://data/map/kits/"
## So many triangles for one of them, and a map shows one.
const MOST_TRIANGLES := 8000

var tuning: KitLandmarkTuning = KitLandmark.TUNING


func _run() -> void:
	_check_every_map()
	_check_models()
	_check_state()
	await _check_lights()
	await _check_run_ends()
	await _check_nowhere_else()
	await _check_first_look()
	await _check_way_down()
	await _check_last_look()
	await _check_beside()
	await _check_talk()
	await _check_round()
	print("\nMANUAL  All eleven maps from the start and from halfway, the first look at each, and a light going out.")


func _layouts() -> Array[KitMapLayout]:
	var out: Array[KitMapLayout] = []
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.trim_suffix(".remap").ends_with(".tres"):
			out.append(load(FOLDER + file.trim_suffix(".remap")) as KitMapLayout)
	return out


func _of_braize() -> Array[KitMapLayout]:
	return _layouts().filter(func(one: KitMapLayout) -> bool: return not KitText.PAST.values().any(func(past: Dictionary) -> bool: return past.get("map", &"") == one.id) and one.place == null)


func _check_every_map() -> void:
	var bare: Array[StringName] = []
	var kinds: Dictionary = {}
	var marks: Dictionary = {}
	for one in _of_braize():
		if one.land == null or one.land.landmark == &"":
			bare.append(one.id)
			continue
		kinds["%d %d %.1f %.1f" % [one.land.cracks, one.land.rock, one.land.crack_cell, one.land.crack_long]] = one.id
		marks[one.land.landmark] = one.id
	var many: int = _of_braize().size()
	_check("Every map of Braize has a land and something behind it", bare.is_empty() and many >= 10, "%d maps, bare: %s" % [many, bare])
	_check("No two have the same ground and stones, or the same thing behind them", kinds.size() == many and marks.size() == many, "%d, %d of %d" % [kinds.size(), marks.size(), many])
	var there: Array[KitMapLayout] = _layouts().filter(func(one: KitMapLayout) -> bool: return one.place != null)
	_check("Those on Roshar have neither", not there.is_empty() and there.all(func(one: KitMapLayout) -> bool: return one.land == null), "%d" % there.size())


func _check_models() -> void:
	var from: Node = KitLandmark.MODEL.instantiate()
	var missing: Array[String] = []
	var most: int = 0
	var unknown: Array[String] = []
	for one in _of_braize():
		var called: String = one.land.landmark
		var sum: int = 0
		for part: String in [called] + range(1, KitLandmark.LIGHTS + 1).map(func(i: int) -> String: return "%s_%d" % [called, i]):
			var node := from.find_child(part, true, false) as MeshInstance3D
			if node == null:
				missing.append(part)
				continue
			sum += node.mesh.get_faces().size() / 3
			var has_light: bool = false
			for i in node.mesh.get_surface_count():
				var named: StringName = node.mesh.surface_get_material(i).resource_name
				has_light = has_light or named == KitLandmark.LIGHT
				if not named in [&"Land_Stone", KitLandmark.LIGHT]:
					unknown.append(named)
			if part != called and not has_light:
				missing.append(part + " has no light")
		most = maxi(most, sum)
	from.free()
	_check("Each is a body and nine parts with a light", missing.is_empty() and unknown.is_empty(), "%s %s" % [missing, unknown])
	_check("The biggest one is no heavier than it should be", most <= MOST_TRIANGLES, "%d triangles" % most)


func _check_state() -> void:
	meta.wipe()
	_check("Nothing is out at first, and none can come back", meta.lights_out.is_empty() and not meta.turn_light(&"stones", false, 9) and meta.light_news.is_empty(), str(meta.lights_out))
	for i in 9:
		meta.turn_light(&"stones", true, 9)
	_check("Nine go out and no more", meta.lights_out[&"stones"] == 9 and not meta.turn_light(&"stones", true, 9) and not meta.lights_out.has(&"view"), str(meta.lights_out))
	meta.turn_light(&"stones", false, 9)
	meta.look_at_land(&"stones")
	meta.load_state()
	_check("It is all there from the file", meta.lights_out == {&"stones": 8} and meta.light_news == {&"stones": -1} and meta.looked_at == [&"stones"], "%s %s %s" % [meta.lights_out, meta.light_news, meta.looked_at])
	meta.begin_story_again()
	_check("His story from the start has all of them lit", meta.lights_out.is_empty() and meta.looked_at.is_empty() and meta.light_news.is_empty(), "")


func _lit() -> Array:
	return run.landmark()._parts.map(func(part: Array) -> float: return part[0].get_shader_parameter("lit"))


func _check_lights() -> void:
	meta.wipe()
	await _fresh()
	var land: KitLandmark = run.landmark()
	var inside: bool = run.map_rect.has_point(Vector2(land.global_position.x, land.global_position.z))
	_check("It stands behind the map and nobody can walk into it", not inside and land.find_children("*", "CollisionObject3D", true, false).is_empty(), str(land.global_position))
	_check("All nine are lit", _lit().count(1.0) == 9 and land.out == 0, str(_lit()))
	land.show_out(4)
	_check("Four of them out", _lit().count(0.0) == 4 and _lit().count(1.0) == 5, str(_lit()))
	var turned: bool = land.turn_one(false)
	await _frames(tuning.waits * 0.5)
	var before: int = _lit().count(1.0)
	await _frames(tuning.waits + tuning.takes)
	_check("One more goes out, not at once", turned and before == 5 and _lit().count(0.0) == 5 and land.turning() == -1, str(_lit()))
	land.turn_one(true)
	await _frames(tuning.waits + tuning.takes + 0.2)
	_check("It is the same one that comes back", _lit().count(1.0) == 5 and land.out == 4, str(_lit()))
	land.show_out(9)
	_check("With all of them out none can go out", not land.turn_one(false) and land.out == 9, str(land.out))


## So long by the clock on the wall.
func _frames(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func _end(how: Cycle.Outcome) -> void:
	run._end(how)
	await _frames(tuning.waits + tuning.takes + 0.2)


func _facts() -> String:
	return " ".join((run.get_node(^"KitMenu") as KitMenu).find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text))


func _check_run_ends() -> void:
	meta.wipe()
	await _fresh()
	await _end(Cycle.Outcome.HELD)
	_check("A run he Holds puts one out", meta.lights_out == {run.layout.id: 1} and run.landmark().out == 1 and run.light_turned == 1, str(meta.lights_out))
	await _frames(3.0)
	_check("The end screen says so", _facts().contains(KitText.light_line(true, 1)), _facts().right(120))
	await _fresh()
	_check("It is out when he comes back", run.landmark().out == 1 and _lit().count(0.0) == 1, str(_lit()))
	await _end(Cycle.Outcome.CLOSED)
	_check("When the Well closes one is back", meta.lights_out == {run.layout.id: 0} and run.light_turned == -1 and _lit().count(1.0) == 9, str(meta.lights_out))
	await _frames(3.0)
	_check("And the end screen says that", _facts().contains(KitText.light_line(false, 0)), _facts().right(120))
	await _fresh()
	await _end(Cycle.Outcome.CLOSED)
	_check("With all nine lit nothing changes and nobody says so", run.light_turned == 0 and meta.lights_out.get(run.layout.id, 0) == 0, str(meta.lights_out))
	meta.lights_out[run.layout.id] = 8
	await _fresh()
	await _end(Cycle.Outcome.HELD)
	_check("The last one has its own line", KitText.light_line(true, 9) == KitText.LIGHT_LAST and meta.lights_out[run.layout.id] == 9, KitText.light_line(true, 9))


func _check_nowhere_else() -> void:
	meta.wipe()
	await _fresh()
	run.story.is_trying = true
	await _end(Cycle.Outcome.HELD)
	_check("Not where nothing is kept", meta.lights_out.is_empty() and run.light_turned == 0, str(meta.lights_out))
	scene = KitMapLayout.scene_of(&"eleven")
	await _fresh()
	KitLandView.on = true
	run.show_place()
	_check("There is none of it on Roshar", run.landmark() == null and run.first_look == null, "")
	KitLandView.on = false
	scene = RUN


func _press(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _key(code: Key, down: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	return event


func _check_first_look() -> void:
	meta.wipe()
	await _fresh()
	KitLandView.on = true
	var hud: KitHud = run.get_node(^"KitHud")
	run._next_wave = 0.1
	run.show_place()
	await _frames(0.4)
	var look: KitFirstLook = run.first_look
	_check("The first time he is on a map he is shown it", look != null and run.is_looking() and meta.looked_at == [run.layout.id], str(meta.looked_at))
	if look == null:
		return
	_check("By its name", look._line.text == KitText.MAPS[run.layout.id][0] and look._line.modulate.a > 0.9, look._line.text)
	var before: Vector3 = taln.global_position
	hands.walk(Vector2(0.0, 1.0))
	hands.press(&"left")
	await _ticks(30)
	hands.release(&"left")
	hands.walk(Vector2.ZERO)
	_check("Nothing begins without him", run.wave == 0 and not hands.can_act() and not hud.visible and taln.global_position.distance_to(before) < 0.5, "wave %d, %.1f m" % [run.wave, taln.global_position.distance_to(before)])
	_check("The camera is up there", camera.lifted_share == 1.0 and run.landmark().is_seen_by(camera.view_camera(), 0.97), "%.2f" % camera.lifted_share)
	_press(_key(KEY_E))
	_press(_key(KEY_E, false))
	await process_frame
	_check("Any button ends it, and only that", not run.is_looking() and hands.can_act(), "")
	await _frames(tuning.down_seconds + 0.2)
	await _ticks(20)
	_check("The camera comes down to him and it goes on", run.first_look == null and camera.lifted_share == 0.0 and run.wave == 1 and hud.visible, "%.2f, wave %d" % [camera.lifted_share, run.wave])
	run.show_place()
	_check("Once for each map", run.first_look == null, "")
	KitLandView.on = false
	await _fresh()
	KitLandView.on = true
	meta.looked_at.clear()
	run.show_place()
	await _frames(tuning.look_seconds + tuning.down_seconds + 0.4)
	_check("Without a button it ends by itself", run.first_look == null and not run.is_looking() and camera.lifted_share == 0.0, "%.1f s" % (tuning.look_seconds + tuning.down_seconds))
	KitLandView.on = false


## On its way down to him the camera flew through stone on eight maps of ten (P2-110).
func _check_way_down() -> void:
	var through: Array[String] = []
	for id: StringName in KitText.MAPS:
		meta.wipe()
		if is_instance_valid(run):
			run.queue_free()
			await process_frame
		run = (load(KitMapLayout.scene_of(id)) as PackedScene).instantiate()
		root.add_child(run)
		for i in 4:
			await process_frame
		if run.landmark() == null:
			continue
		(run.get_node(^"KitMenu") as KitMenu)._shut()
		run.begin(&"meteor")
		KitLandView.on = true
		run.show_place()
		await _ticks(2)
		var ball := SphereShape3D.new()
		ball.radius = 0.6
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = ball
		query.exclude = [run.taln().get_rid()]
		run.first_look.end()
		var hits: int = 0
		while is_instance_valid(run.first_look):
			await process_frame
			query.transform.origin = run.camera().view_camera().global_position
			hits += int(not run.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty())
		if hits > 0:
			through.append("%s %d" % [id, hits])
		KitLandView.on = false
	_check("The camera comes down over what stands there, on every map", through.is_empty(), "%s" % [through])
	await _fresh()


func _check_last_look() -> void:
	meta.wipe()
	await _fresh()
	KitLandView.on = true
	var ended: Array[bool] = [false]
	run.ended.connect(func(_how: Cycle.Outcome) -> void: ended[0] = true)
	run._end(Cycle.Outcome.HELD)
	var look: KitLastLook = run.last_look
	_check("A run is over: the camera goes up", look != null, "")
	if look == null:
		return
	await _frames(tuning.last_waits * 0.5)
	_press(_key(KEY_E))
	await _frames(0.1)
	_check("Not at once, and a button from the fight doesn't cut it short", camera.lifted_share == 0.0 and not look.is_over and _lit().count(1.0) == 9, "%.2f" % camera.lifted_share)
	await _frames(tuning.last_waits * 0.5 + tuning.up_seconds + 0.1)
	_check("It looks at the light before that is out", camera.lifted_share == 1.0 and run.landmark().turning() == 0 and not ended[0] and not (run.get_node(^"KitHud") as KitHud).visible, "%.2f, %d" % [camera.lifted_share, run.landmark().turning()])
	await _frames(tuning.waits + tuning.takes)
	_check("It says what happened, and nobody waits for the end screen longer than that", look._line.text == KitText.light_line(true, 1) and _lit().count(0.0) == 1, look._line.text)
	await _frames(tuning.last_seconds)
	_check("Then the end screen is there, with the place behind it", ended[0] and look.is_over and look._line.modulate.a == 0.0 and camera.lifted_share == 1.0, "")
	KitLandView.on = false
	await _fresh()
	KitLandView.on = true
	ended[0] = false
	run.ended.connect(func(_how: Cycle.Outcome) -> void: ended[0] = true)
	run._end(Cycle.Outcome.HELD)
	await _frames(tuning.last_waits + tuning.up_seconds + 0.1)
	_press(_key(KEY_E))
	await _frames(tuning.beside_seconds + 0.1)
	_check("Once it is up a button brings the end screen, and it turns aside for it", ended[0], "")
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.begin(&"meteor", true)
	await _ticks(3)
	_check("Begun again the camera is his", run.last_look == null and camera.lifted_share == 0.0 and (run.get_node(^"KitHud") as KitHud).visible, "%.2f" % camera.lifted_share)
	meta.lights_out[run.layout.id] = 0
	var burn: int = _lit().count(1.0)
	run._end(Cycle.Outcome.CLOSED)
	_check("Where no light turns it goes up all the same, without a word", run.last_look != null and run.light_turned == 0 and run.last_look._line.text.is_empty(), "")
	await _frames(tuning.last_waits + tuning.up_seconds + tuning.last_seconds)
	_check("And no light goes out there", _lit().count(1.0) == burn, "%d of %d" % [_lit().count(1.0), burn])
	KitLandView.on = false


## Where the middle of what stands behind the map is on the screen, 0 to 1 from the left.
func _across() -> float:
	var eye: Camera3D = camera.view_camera()
	return eye.unproject_position(run.landmark().global_position + Vector3.UP * tuning.look_at_height * run.landmark().scale.y).x / eye.get_viewport().get_visible_rect().size.x


## A menu stands at the left edge and the place beside it, with nothing over it.
func _stands_beside(menu: KitMenu) -> bool:
	var box: Rect2 = (menu._column.get_parent() as Control).get_global_rect()
	return is_equal_approx(box.position.x, MenuLook.SIDE) and menu._cover.color.a == 0.0 and _across() * menu._cover.size.x > box.end.x


## The start screen and the end screen beside the place (P2-97, spec v2.11).
func _check_beside() -> void:
	meta.wipe()
	var size: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	await _fresh()
	var menu: KitMenu = run.get_node(^"KitMenu")
	KitLandView.on = true
	run.queue_free()
	await process_frame
	var hidden: Array[String] = []
	for map: String in ["two", "three", "stones", "view", "gaps", "field", "gates", "descent", "stair", "count"]:
		run = (load(KitMapLayout.scene_of(StringName(map))) as PackedScene).instantiate()
		root.add_child(run)
		menu = run.get_node(^"KitMenu")
		camera = run.camera()
		await _frames(0.4)
		var eye: Camera3D = camera.view_camera()
		var him: float = eye.unproject_position(run.taln().global_position + Vector3.UP).x
		if menu.asks != &"start" or not _stands_beside(menu) or him < (menu._column.get_parent() as Control).get_global_rect().end.x or him > menu._cover.size.x * 0.95:
			hidden.append("%s %.2f" % [map, _across()])
		if map != "count":
			paused = false
			run.queue_free()
			await process_frame
	_check("On every map the start screen stands beside him and what is behind the map", hidden.is_empty(), "%s" % [hidden])
	menu.ask_story()
	await _frames(0.1)
	_check("So does the next page, however wide it is", _stands_beside(menu), "")
	menu._shut()
	meta.look_at_land(run.layout.id)
	run.begin(&"meteor", true)
	run.show_place()
	await _frames(tuning.title_seconds * 0.5)
	_check("From there the camera goes straight on to him", camera.lifted_share > 0.05 and camera.lifted_share < 0.95 and camera.far_share == 0.0, "%.2f" % camera.lifted_share)
	await _frames(tuning.title_seconds * 0.5 + 0.1)
	_check("And is his", camera.lifted_share == 0.0 and camera.sinks_in == 0.0, "%.2f" % camera.lifted_share)
	menu.ask_next(run.kits)
	await _frames(0.1)
	_check("What he is asked in a run stands in the middle", absf((menu._column.get_parent() as Control).get_global_rect().get_center().x - menu._cover.size.x * 0.5) < 1.0 and is_equal_approx(menu._cover.color.a, KitMenu.SHADE), "")
	menu._shut()
	run._end(Cycle.Outcome.HELD)
	await _frames(tuning.last_waits + tuning.up_seconds + tuning.last_seconds + 0.4)
	_check("When the run is over the end screen stands beside its lights", menu.asks != &"" and _stands_beside(menu), "%s %.2f" % [menu.asks, _across()])
	root.size = size
	KitLandView.on = false
	paused = false


func _check_talk() -> void:
	var missing: Array[String] = []
	var asked: Array[String] = ["light.out", "light.back", "light.last"]
	for one: KitStation in (load("res://data/tuning/kits/kit_story_tuning.tres") as KitStoryTuning).stations:
		asked.append("land.%s" % one.map)
	for pool in asked:
		if KitTalkText.pieces(StringName(pool)).is_empty():
			missing.append(pool)
	for pool: String in KitTalkText.book():
		if String(pool).get_slice(".", 0) in ["land", "light"] and not pool in asked:
			missing.append("nobody says " + pool)
	_check("There is something to say about what stands at each of his stations", missing.is_empty(), str(missing))
	_check("All of it can be cut short", KitTalk.is_remark(&"land.two") and KitTalk.is_remark(&"light.out") and KitTalk.is_remark(&"left.wall") and not KitTalk.is_remark(&"bark.opens"), "")
	meta.wipe()
	await _fresh()
	run.story.station = run.story.tuning.station(&"parting")
	var talks: Array[String] = []
	run.story.talk.began.connect(func(what: StringName, _index: int) -> void: talks.append(what))
	var about := func() -> Array: return talks.filter(func(what: String) -> bool: return what.get_slice(".", 0) in ["land", "light"])
	await _look(PI, 4.0)
	_check("With his back to it nobody says anything", about.call().is_empty(), str(talks))
	await _look(0.0, 4.0)
	_check("Looking at it, when it is quiet, they do", about.call() == ["land.two"], str(talks))
	await _look(0.0, 6.0)
	_check("Once a run", about.call().size() == 1, str(talks))
	talks.clear()
	meta.turn_light(run.layout.id, true, 9)
	run.landmark().show_out(1)
	run.story.talk.reset()
	await _look(0.0, 4.0)
	_check("A light that went out since last time comes first", about.call() == ["light.out"] and meta.light_news.is_empty(), "%s %s" % [talks, meta.light_news])
	talks.clear()
	for i in 8:
		meta.turn_light(run.layout.id, true, 9)
	run.landmark().show_out(9)
	run.story.talk.reset()
	await _look(0.0, 4.0)
	_check("And the last one", about.call() == ["light.last"], str(talks))
	talks.clear()
	meta.turn_light(run.layout.id, false, 9)
	run.landmark().show_out(8)
	run.story.talk.reset()
	await _look(0.0, 4.0)
	_check("One that is back too", about.call() == ["light.back"], str(talks))
	talks.clear()
	meta.talk_used[&"land.two"] = range(KitTalkText.pieces(&"land.two").size())
	run.story.talk.reset()
	await _look(0.0, 4.0)
	_check("Nothing of it twice in all his runs", about.call().is_empty(), str(talks))
	run.story.station = null


## He stands there with nobody near and looks this way, well into the run.
func _look(yaw: float, seconds: float) -> void:
	_quiet(Vector3(0.0, 0.0, 20.0))
	camera.yaw = yaw
	await _ticks(30)
	for i in ceili(seconds * 2.0):
		swarm.clear_all()
		camera.yaw = yaw
		taln.since_hurt = 1.0e6
		run.story.talk._clock = maxf(run.story.talk._clock, run.story.talk.tuning.place_after + 1.0)
		run.story.talk._since_remark = 1.0e6
		run.story.talk._since_call = 1.0e6
		run.story.talk._gap = 1.0e6
		await _ticks(30)


## What goes round a whole map (P2-123, spec v2.37): the first look turns with it, the last one goes to the light it is about.
func _check_round() -> void:
	meta.wipe()
	scene = KitMapLayout.scene_of(&"round")
	await _fresh(&"meteor")
	var land: KitLandmark = run.landmark()
	var map: Rect2 = run.map_rect
	var sides: Array[float] = []
	var over: Array[int] = []
	for i in KitLandmark.LIGHTS:
		var at: Vector3 = land.looks_at(i)
		sides.append(fposmod(rad_to_deg(atan2(at.x, -at.z)), 360.0))
		if map.grow(8.0).has_point(Vector2(at.x, at.z)):
			over.append(i)
	sides.sort()
	var widest: float = 0.0
	for i in sides.size():
		widest = maxf(widest, fposmod(sides[(i + 1) % sides.size()] - sides[i], 360.0))
	_check("All round: its nine lights stand on every side, and none on the map", land.is_round() and widest < 60.0 and over.is_empty(), "%.0f degrees at most, %s" % [widest, over])
	KitLandView.on = true
	run.show_place()
	var turned: float = 0.0
	var before: Vector3 = -camera.lifted.basis.z
	for i in roundi(tuning.round_seconds * 60.0) - 4:
		await process_frame
		var now: Vector3 = -camera.lifted.basis.z
		turned += rad_to_deg(before.angle_to(now))
		before = now
	_check("The first look turns with it and ends up the map", run.is_looking() and turned > tuning.round_turns * 0.7 and land.is_seen_by(camera.view_camera(), 0.97), "%.0f degrees" % turned)
	await _frames(tuning.down_seconds + 0.6)
	var seen: Array[bool] = []
	for held: bool in [true, true, false]:
		KitLandView.on = false
		run.begin(&"meteor", true)
		await _ticks(3)
		var which: int = land.out if held else land.out - 1
		KitLandView.on = true
		run._end(Cycle.Outcome.HELD if held else Cycle.Outcome.CLOSED)
		await _frames(tuning.last_waits + tuning.up_seconds + 0.3)
		var to: Vector3 = land.looks_at(which) - camera.view_camera().global_position
		seen.append(land.turning() == which and to.normalized().dot(-camera.view_camera().global_basis.z) > 0.98)
		await _frames(tuning.last_seconds + 0.6)
		(run.get_node(^"KitMenu") as KitMenu)._shut()
	_check("The last look goes to the light that goes out, or comes back, wherever that is", not seen.has(false) and land.out == 1, "%s, %d out" % [seen, land.out])
	KitLandView.on = false
