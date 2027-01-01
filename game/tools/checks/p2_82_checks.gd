extends "res://tools/checks/p2_41_base.gd"
## P2-82 (spec v1.96): a clear picture and buttons that answer. What pops up in the
## world keeps out of the HUD, he stays over his buttons when he falls, a button
## pressed a moment too early counts, one pressed much too early says no, and his
## two ways out show when they are ready.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_82_checks.gd

const LONG := "The first lot I ever had was thirty-six. Somebody'd given me a list, but he'd written it down how it sounded, so they were all wrong."

var hud: KitHud


func _run() -> void:
	_check_room()
	await _check_pops()
	await _check_at_top()
	await _check_middle()
	await _check_legend()
	await _check_mark()
	await _check_fall()
	await _check_early()
	await _check_no()
	await _check_ways_out()
	await _check_corner()
	await _check_left()
	await _check_words()
	await _check_under_elites()
	await _check_behind_menu()
	await _check_nothing_to_use()
	await _check_what_it_takes()
	await _check_box()
	await _check_last_of_it()
	await _check_at_a_wall()


func _begin(kit: StringName = &"meteor", everything: bool = true) -> void:
	for one: StringName in KitMarch.KITS:
		meta.know_kit_hint(StringName("kit." + one))
	await _fresh(kit, everything)
	root.size = Vector2i(1280, 720)
	hud = run.get_node(^"KitHud")
	await _ticks(4)


func _check_room() -> void:
	var screen := Rect2(0.0, 0.0, 1000.0, 500.0)
	var box := Rect2(100.0, 100.0, 80.0, 20.0)
	_check("Room: nothing there, it stays", HudRoom.clear(box, [Rect2(300.0, 100.0, 50.0, 50.0)] as Array[Rect2], screen) == box.position, "")
	var at: Vector2 = HudRoom.clear(box, [Rect2(50.0, 60.0, 400.0, 50.0)] as Array[Rect2], screen)
	_check("Room: the shortest way out", at == Vector2(100.0, 110.0 + HudRoom.GAP), "%s" % at)
	at = HudRoom.clear(box, [Rect2(50.0, 60.0, 400.0, 50.0), Rect2(90.0, 112.0, 100.0, 60.0)] as Array[Rect2], screen)
	_check("Room: and not into the next thing", at == Vector2(100.0, 60.0 - 20.0 - HudRoom.GAP), "%s" % at)
	at = HudRoom.clear(box, [Rect2(0.0, 0.0, 1000.0, 500.0)] as Array[Rect2], screen)
	_check("Room: with none anywhere it stays on the screen", at == box.position, "%s" % at)


## Where what is over that spot of the screen would be, so many metres off.
func _under(on: Vector2, far: float = 30.0) -> Vector3:
	var lens: Camera3D = camera.view_camera()
	return lens.project_position(on, far)


func _check_pops() -> void:
	await _begin()
	run.story.spoke.emit(KitTalkText.TALN, LONG)
	await _ticks(3)
	var talk: Rect2 = hud._talk.get_global_rect()
	for i in 3:
		run.popped.emit("%d burst" % (20 + i), _under(talk.get_center()))
	await _ticks(3)
	var shown: Array[Rect2] = []
	for one in hud._pops:
		if (one.label as Label).visible:
			shown.append((one.label as Label).get_global_rect())
	_check("Pops: over what they say there would be three", shown.size() == 3 and hud._talk.visible, "%d" % shown.size())
	_check("Pops: none lies on it", shown.all(func(box: Rect2) -> bool: return not box.intersects(talk)), "%s, the talk %s" % [shown, talk])
	var clear: bool = true
	for i in shown.size():
		for j in range(i + 1, shown.size()):
			clear = clear and not shown[i].intersects(shown[j])
	_check("Pops: and none on another", clear, "")
	await _seconds(KitHud.POP_SECONDS + 0.2)
	run.popped.emit("22 burst", _under(Vector2(640.0, 400.0)))
	await _ticks(1)
	await process_frame
	var one: Label = hud._pops[posmod(hud._next_pop - 1, KitHud.POPS)].label
	_check("Pops: where nothing is they stand at their place", one.visible and absf(one.get_global_rect().get_center().x - 640.0) < 6.0
			and absf(one.get_global_rect().get_center().y - 400.0) < 20.0, "%s" % one.get_global_rect().get_center())
	# "41" before "21 m/s" is 4121 m/s (P2-127).
	hud._cross.landed(21.0)
	await _seconds(0.3)
	var gauge: Array[Rect2] = hud._cross.boxes()
	run.popped.emit("41", _under(gauge[0].get_center() + Vector2(-20.0, 26.0)) if not gauge.is_empty() else Vector3.ZERO)
	await _ticks(1)
	await process_frame
	one = hud._pops[posmod(hud._next_pop - 1, KitHud.POPS)].label
	var beside: bool = one.visible and gauge.size() == 2 and not gauge.any(func(box: Rect2) -> bool: return one.get_global_rect().intersects(box))
	await _seconds(KitHud.KitCross.LANDED + 0.3)
	_check("Pops: beside the gauge with his speed, while it is there", beside and hud._cross.boxes().is_empty(), "%s, the gauge %s" % [one.get_global_rect(), gauge])
	var map: Rect2 = hud._map.get_global_rect()
	run.popped.emit("12", _under(map.position + Vector2(20.0, 70.0)))
	await _ticks(1)
	await process_frame
	one = hud._pops[posmod(hud._next_pop - 1, KitHud.POPS)].label
	_check("Pops: beside the small map, not on it", one.visible and not one.get_global_rect().intersects(map), "%s, the map %s" % [one.get_global_rect(), map])
	run.popped.emit("9", _under(Vector2(640.0, 2.0)))
	await _ticks(1)
	await process_frame
	one = hud._pops[posmod(hud._next_pop - 1, KitHud.POPS)].label
	_check("Pops: half off the screen there is none", not one.visible, "%s" % one.get_global_rect())


## Beside a bar at the top a number reads as that bar's (spec v2.27).
func _check_at_top() -> void:
	var row: Rect2 = hud._top_row.get_global_rect()
	run.popped.emit("9", _under(row.get_center()))
	await _ticks(1)
	await process_frame
	var one: Label = hud._pops[posmod(hud._next_pop - 1, KitHud.POPS)].label
	_check("Pops: over the bars at the top there is none", row.has_area() and not one.visible, "%s, the bars %s" % [one.get_global_rect(), row])
	run.warn("Get out of there")
	await _ticks(2)
	var stood: bool = hud._warning.visible
	run.settle("Something else")
	await _seconds(KitHud.WARN_GOES + 0.1)
	var stays: bool = hud._warning.visible
	run.settle("Get out of there")
	await _seconds(KitHud.WARN_GOES + 0.1)
	_check("Warning: it goes as soon as it is over, and nobody else's does", stood and stays and not hud._warning.visible, "")


## A long warning over a story at the left went right through it (P2-129).
func _check_middle() -> void:
	await _begin()
	var said: Array[String] = [KitText.BREAKER_OPENED, KitText.BREAKER_ROSE]
	for kind: StringName in KitText.HABITS:
		said.append_array((KitText.HABITS[kind] as Dictionary).values())
	said.append_array(KitText.WHEEL.values())
	var over: Array[String] = []
	var most: float = 0.0
	for text in said:
		run.say("")
		run.story.spoke.emit(KitTalkText.TALN, LONG)
		run.warn(text)
		run.say(text)
		await _ticks(2)
		await process_frame
		var talk: Rect2 = hud._talk.get_global_rect()
		most = maxf(most, talk.end.x)
		for one: Control in [hud._warning, hud._line]:
			var box: Rect2 = one.get_global_rect()
			if not hud._talk.visible or not one.visible or box.intersects(talk) or box.intersects(hud._map.get_global_rect()) or absf(box.get_center().x - hud._root.size.x * 0.5) > 2.0 or box.size.y > 100.0:
				over.append("%s %s" % [text, box])
	_check("Middle: no warning reaches into what they tell each other, or the small map", over.is_empty() and said.size() > 10, "%d of %d: %s, talk to %.0f" % [over.size(), said.size(), over.slice(0, 2), most])


## What the small map's marks are, while he looks from above.
func _check_legend() -> void:
	await _begin(&"meteor", true)
	await _seconds(0.3)
	var before: bool = hud._legend.visible
	hands.press(&"over")
	await _seconds(0.8)
	var kinds: Array = hud._legend.rows().map(func(row: Array) -> StringName: return row[0])
	var box: Rect2 = hud._legend.get_global_rect()
	_check("Legend: beside the small map while he looks from above, and only then", not before and hud._legend.visible and box.end.x <= hud._map.global_position.x
			and hud._root.get_global_rect().encloses(box), "%s, the map from %.0f" % [box, hud._map.global_position.x])
	_check("Legend: what is on the map, and nothing that isn't", kinds.has(&"him") and kinds.has(&"goal") and kinds.has(&"fortress") and kinds.has(&"breaker") and not kinds.has(&"broken")
			and not kinds.has(&"elite") and hud._legend.rows().all(func(row: Array) -> bool: return not String(row[1]).is_empty()), str(kinds))
	run._outpost_on(0).hurt(99999.0, run._outpost_on(0).global_position)
	await _ticks(3)
	kinds = hud._legend.rows().map(func(row: Array) -> StringName: return row[0])
	_check("Legend: one he broke is there from then on", kinds.has(&"broken"), str(kinds))
	hands.release(&"over")
	hands.press(&"over")
	await _seconds(0.8)
	hands.release(&"over")
	_check("Legend: gone when he is back down", not hud._legend.visible, "")


func _check_mark() -> void:
	await _begin()
	var mark: KitGoalMark = hud._mark
	var goal: KitFoeStone = run.goal_stone()
	taln.reset_body(goal.global_position + Vector3(4.0, 0.0, 60.0))
	_look_at(goal.global_position)
	run.story.spoke.emit(KitTalkText.TALN, LONG)
	var ahead: float = camera.yaw
	# Down until the place over the Fortress is behind what he says.
	var on: bool = false
	for i in 160:
		camera.yaw = ahead - deg_to_rad(20.0 + 6.0 * (i / 32))
		camera.pitch = deg_to_rad(4.0 - (i % 32) * 1.5)
		await _ticks(1)
		await process_frame
		if mark.visible and mark.is_in_view() and hud._talk.get_global_rect().has_point(mark.place()):
			on = true
			break
	_check("Mark: there is a way to look where it would lie on what he says", on, "%s" % mark.place())
	await process_frame
	var talk: Rect2 = hud._talk.get_global_rect()
	_check("Mark: it stands beside it instead", not mark.box().intersects(talk) and not mark._far.get_global_rect().grow_individual(-12.0, 0.0, -12.0, 0.0).intersects(talk), "%s, the talk %s" % [mark.box(), talk])
	var to: Vector2 = (mark.place() + Vector2.DOWN * KitPointer.RADIUS * 1.5 - mark._at).normalized()
	_check("Mark: and points at the Fortress from there", mark._to().dot(to) > 0.99, "%s" % mark._to())
	var bad: Array[String] = []
	camera.pitch = deg_to_rad(-8.0)
	for i in 24:
		camera.yaw = TAU * i / 24.0
		await _ticks(1)
		await process_frame
		for box in hud.taken:
			if mark.visible and mark.box().intersects(box):
				bad.append("%d° %s" % [i * 15, box])
	_check("Mark: whichever way he looks, on nothing else of the HUD", bad.is_empty(), ", ".join(bad))
	# With the camera straight over him, or under him, his head isn't above his feet in the picture.
	var least: float = INF
	for i in 24:
		camera.pitch = deg_to_rad(-88.0 + i * 7.5)
		await _ticks(1)
		await process_frame
		least = minf(least, mark._him().size.y)
	camera.set_physics_process(false)
	camera.view_camera().rotation_degrees = Vector3(20.0, 0.0, 180.0)
	least = minf(least, mark._him().size.y)
	camera.set_physics_process(true)
	_check("Mark: what he takes up is never less than nothing", least >= 0.0, "%.1f" % least)


func _check_fall() -> void:
	await _begin()
	var slots: float = (hud._slots[&"left"].box as Control).get_global_rect().position.y
	var worst: float = 0.0
	for speed: float in [6.0, 14.0, 25.0, 40.0]:
		_quiet()
		camera.recenter()
		await _ticks(20)
		var way: Vector3 = KitTaln.way(camera.yaw)
		taln.launch(way * speed * 0.7 + Vector3.UP * minf(speed * 0.7, 18.0))
		for i in 240:
			await _ticks(1)
			await process_frame
			if not taln.airborne:
				break
			var lens: Camera3D = camera.view_camera()
			var middle: Vector2 = lens.unproject_position(taln.get_global_transform_interpolated().origin + Vector3.UP * 0.5)
			worst = maxf(worst, middle.y)
	_check("Fall: at any speed he stays over his buttons, down to his knees", worst < slots, "%.0f of %.0f" % [worst, slots])


func _check_early() -> void:
	await _begin(&"plague")
	var plague: PlagueKit = run.plague()
	var early: float = taln.body.press_early
	_look_at(taln.global_position + Vector3(0.0, 0.0, -12.0))
	var threw: Array[StringName] = []
	plague.used.connect(func(ability: StringName, by_itself: bool) -> void:
		if not by_itself:
			threw.append(ability))
	plague.cool(PlagueKit.SPORES, early * 0.7)
	await _tap(&"q")
	_check("Early: pressed a moment before it is ready, nothing yet", threw.is_empty(), "")
	await _seconds(early)
	_check("Early: it goes as soon as it is", threw.size() == 1 and threw[0] == PlagueKit.SPORES, "%s" % [threw])
	await _seconds(0.5)
	_check("Early: once", threw.size() == 1, "%s" % [threw])
	threw.clear()
	plague.cool(PlagueKit.SPORES, early * 3.0)
	await _tap(&"q")
	await _seconds(early * 4.0)
	_check("Early: much too early doesn't count", threw.is_empty() and plague.is_ready(PlagueKit.SPORES), "%s" % [threw])
	plague.cool(PlagueKit.SPORES, early * 0.7)
	await _tap(&"q")
	hands.take(run.meteor())
	await _seconds(early * 2.0)
	_check("Early: another kit in hand, it is forgotten", threw.is_empty() and run.meteor().is_ready(MeteorKit.CAIRN), "%s" % [threw])
	_quiet()
	taln.leap_left = early * 0.7
	await _tap(&"space")
	_check("Early: the leap as well, not yet", not taln.airborne, "")
	await _seconds(early)
	_check("Early: then he leaps", taln.airborne and taln.leap_left > 0.0, "")


func _check_no() -> void:
	await _begin(&"plague")
	var slot: Dictionary = hud._slots[&"e"]
	run.plague().cool(PlagueKit.BURST, 9.0)
	await _ticks(2)
	hands.press(&"e")
	var least: float = 0.0
	for i in 8:
		await _ticks(1)
		await process_frame
		least = maxf(least, absf((slot.style as StyleBoxFlat).content_margin_left - 5.0))
	_check("No: pressed much too early its button shakes", least > 1.0, "%.1f" % least)
	_check("No: and doesn't light as if it had worked", (slot.style as StyleBoxFlat).bg_color == KitHud.DARK, "")
	await _seconds(KitHud.NO_SECONDS + 0.1)
	_check("No: then it stands still", is_equal_approx((slot.style as StyleBoxFlat).content_margin_left, 5.0), "")
	hands.release(&"e")
	run.plague().cooldowns.clear()
	await _ticks(2)
	hands.press(&"q")
	await _ticks(2)
	await process_frame
	_check("No: a button that works lights", (hud._slots[&"q"].style as StyleBoxFlat).bg_color != KitHud.DARK, "")
	hands.release(&"q")


func _check_ways_out() -> void:
	await _begin(&"earth", false)
	var leap: Dictionary = hud._ways_out[&"space"]
	var under: Dictionary = hud._ways_out[&"under"]
	await _ticks(2)
	_check("Ways out: both ready, each with its button", (leap.icon as KitIcon).share >= 1.0 and (under.icon as KitIcon).share >= 1.0
			and (leap.key as Label).text == KitText.button(&"space", true) and (under.key as Label).text == KitText.button(&"under", true), "%s, %s" % [leap.key.text, under.key.text])
	await _tap(&"space")
	await _ticks(4)
	_check("Ways out: he has leapt, it fills again", (leap.icon as KitIcon).share < 0.2 and (leap.icon as KitIcon).shown == &"leap", "%.2f" % (leap.icon as KitIcon).share)
	await _begin(&"meteor")
	leap = hud._ways_out[&"space"]
	under = hud._ways_out[&"under"]
	await _tap(&"space")
	await _ticks(4)
	_check("Ways out: with Meteor his, in the air it is the drop", taln.airborne and (leap.icon as KitIcon).shown == &"drop" and (leap.icon as KitIcon).share >= 1.0, "%s" % (leap.icon as KitIcon).shown)
	await _seconds(2.0)
	hands.press(&"under")
	await _seconds(0.6)
	hands.release(&"under")
	await _seconds(0.5)
	_check("Ways out: up again, the way down has to wait", taln.under_left > 0.0 and (under.icon as KitIcon).share < 0.5, "%.2f" % (under.icon as KitIcon).share)
	await _seconds(taln.under_left + 0.1)
	_check("Ways out: and is there again", (under.icon as KitIcon).share >= 1.0, "")
	# On nothing else, with the longest card there is.
	hud.card("Spores", "You throw spores. Everybody they come down on is ill, and so is whoever stands near them a while later.", Color.WHITE)
	hud._card_left = 0.0
	await _seconds(0.5)
	_check("Ways out: clear of the card beside them", hud._card.visible and not hud._card.get_global_rect().intersects((under.box as Control).get_global_rect()),
			"%s, %s" % [hud._card.get_global_rect(), (under.box as Control).get_global_rect()])


## His kits in the corner are as wide with every wave, or they jump whenever the line under them changes (P2-154).
func _check_corner() -> void:
	await _begin()
	var wide: Dictionary[String, float] = {}
	for text: String in [KitText.LIGHT, KitText.SPELL, KitText.WAVES_LEFT % 4, KitText.LAST_WAVE, KitText.WAVE_NOW % 12, KitText.PRACTICE_AGAIN]:
		hud._light_text.text = text
		wide[text] = hud._light_plate.get_combined_minimum_size().x
	var first: float = wide[KitText.LIGHT]
	var corner: float = hud._corner.size.x
	_check("Corner: as wide whatever the line under his kits says, and no kit's row is wider than that",
			wide.values().all(func(x: float) -> bool: return is_equal_approx(x, first)) and corner <= first + 0.5, "%s, the corner %.0f" % [wide, corner])
	(hud._light.back as Control).visible = false
	hud._light_text.text = "Options: " + KitText.PRACTICE_BAR.trim_prefix("{pause}: ")
	_check("Corner: nor with what practice says, with a controller's button", hud._light_plate.get_combined_minimum_size().x <= first, "%.0f" % hud._light_plate.get_combined_minimum_size().x)


func _check_left() -> void:
	await _begin(&"plague")
	hands.press(Kit.LEFT)
	hands.press(Kit.RIGHT)
	await _ticks(3)
	hands.take(run.earth())
	_check("Left: held while he takes another kit, it goes on", hands.held(Kit.LEFT), "")
	_check("Left: nothing else does", not hands.held(Kit.RIGHT) and not run.plague().sighted, "")
	hands.release(Kit.LEFT)
	_check("Left: until he lets go", not hands.held(Kit.LEFT), "")


## P2-88: small words can be read wherever he is, and one mote is one.
func _check_words() -> void:
	_check("Words: one of a thing is one", KitText.counted(KitText.MOTES % [1, 1, 8]) == "1 mote   1 of 8" and KitText.counted("1 storms took 1 of them") == "1 storm took 1 of them", KitText.counted(KitText.MOTES % [1, 1, 8]))
	_check("Words: eleven are eleven", KitText.counted(KitText.MOTES % [11, 1, 8]) == KitText.MOTES % [11, 1, 8] and KitText.counted("21 people") == "21 people", "")
	await _begin(&"earth")
	var row: Rect2 = hud._health_row.get_global_rect()
	_check("Words: his Health and both ways out stand on something dark", hud._health_row is PanelContainer and row.encloses((hud._health.back as Control).get_global_rect())
			and hud._ways_out.values().all(func(one: Dictionary) -> bool: return (one.style as StyleBoxFlat).bg_color == KitHud.DARK), "%s" % row)
	_check("Words: so does the wave", hud._light_text.get_parent().get_parent() is PanelContainer, "")
	var shade: float = _shade()
	scene = KitMapLayout.scene_of(&"eleven")
	await _fresh()
	hud = run.get_node(^"KitHud")
	await _ticks(4)
	_check("Words: under a bright sky it is darker behind the top row", _shade() > shade + 0.15 and hud._top_row.get_global_rect().end.y < KitHud.SHADE_HIGH_DAY, "%.2f, was %.2f" % [_shade(), shade])
	# The brightest thing behind them there is the sky at noon.
	run.story.spoke.emit(KitTalkText.TALN, "Get behind that stone.")
	run.story.spoke.emit(KitTalkText.TOAUMA, "Which stone?")
	hud.say("It's out. They go for the fish")
	await _ticks(2)
	var sky := Color("d6cba8")
	var plate: Color = (hud._talk.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color
	var thin: Array[String] = []
	for label: Label in [hud._before, hud._speaker, hud._spoken]:
		var far: float = _contrast(label.get_theme_color(&"font_color"), sky.lerp(Color(plate, 1.0), plate.a))
		if far < 4.5:
			thin.append("%s %.1f" % [label.text, far])
	_check("Words: what they say can be read before the brightest sky, the line before it as well", thin.is_empty() and hud._before.visible, ", ".join(thin))
	plate = (hud._line.get_theme_stylebox(&"normal") as StyleBoxFlat).bg_color
	_check("Words: a line over the middle stands on something dark", _contrast(hud._line.get_theme_color(&"font_color"), sky.lerp(Color(plate, 1.0), plate.a)) > 3.0
			and hud._line.visible and hud._line.modulate.a > 0.9, "%.1f" % _contrast(hud._line.get_theme_color(&"font_color"), sky.lerp(Color(plate, 1.0), plate.a)))
	_check("Words: where there is no hint there is no plate for one", hud._hint.text.is_empty() and not hud._hint.visible, hud._hint.text)


## How far two colors are from each other, 1 to 21 (WCAG).
static func _contrast(one: Color, other: Color) -> float:
	var a: float = one.srgb_to_linear().get_luminance()
	var b: float = other.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


## How dark it is behind the names at the top.
func _shade() -> float:
	for one: Node in hud._root.get_children():
		if one is TextureRect and (one as TextureRect).texture is GradientTexture2D:
			return ((one as TextureRect).texture as GradientTexture2D).gradient.sample(0.55).a
	return 0.0


## Two elites have a bar as wide as what they say at the left (P2-117).
func _check_under_elites() -> void:
	await _begin()
	run.story.spoke.emit(KitTalkText.TALN, "No. That was the other one.")
	hud._talk_calls = false
	await _ticks(3)
	_check("Elites: without one a story stands at its place", hud._talk.position == KitHud.STORY_AT, "%s" % hud._talk.position)
	for kind: String in ["duelist", "porter"]:
		run.foes.send(load("res://data/swarm/kits/kit_%s.tres" % kind), taln.global_position + Vector3(12.0, 0.0, -20.0))
	await _ticks(6)
	await process_frame
	var cells: Array[Rect2] = []
	for bar: Dictionary in hud._elites:
		if (bar.cell as Control).visible:
			cells.append((bar.cell as Control).get_global_rect())
	_check("Elites: with two it stands clear of their bars", cells.size() == 2 and hud._talk.visible
			and cells.all(func(cell: Rect2) -> bool: return not cell.intersects(hud._talk.get_global_rect())), "%s, the talk %s" % [cells, hud._talk.get_global_rect()])


## A menu comes up over the HUD: what was just said isn't behind its title.
func _check_behind_menu() -> void:
	await _begin()
	run.say("The left road is open.")
	await _ticks(2)
	var before: bool = hud._line.visible
	paused = true
	await process_frame
	var during: bool = hud._line.visible
	paused = false
	await process_frame
	_check("Menu: the line in the middle goes while one is up, and comes back", before and not during and hud._line.visible, "%s, %s, %s" % [before, during, hud._line.visible])


func _faint(button: StringName) -> bool:
	return hud._slots[button].icon.modulate.a < 0.5


## P2-122: a button that is ready but has nothing to work on says so before he presses.
func _check_nothing_to_use() -> void:
	await _begin(&"earth")
	await _quiet()
	var earth: EarthKit = run.earth()
	_look_at(OPEN + Vector3(0.0, 0.0, -9.0))
	await _ticks(3)
	_check("No use: Push without a wall", _faint(&"e") and not _faint(&"left"), earth.lacks(EarthKit.PUSH))
	run.hands.press(&"e")
	run.hands.release(&"e")
	await _ticks(3)
	var said_so: bool = hud._line.text == KitText.NO_WALL and hud._line_left > 1.0
	earth.stone = 20.0
	var wall: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -4.0), 0.0, 3))
	await _ticks(3)
	_check("No use: the words that there is none go once there is one", said_so and hud._line_left <= KitHud.WARN_GOES, "%.2f s" % hud._line_left)
	_check("No use: with one before him it is as bright as the rest", not _faint(&"e") and earth.lacks(EarthKit.PUSH).is_empty(), "%d" % wall.blocks.size())
	earth.stone = 0.0
	await _ticks(2)
	_check("No use: no wall without stone", _faint(&"right"), "%.1f" % earth.stone)
	await _begin(&"plague")
	await _quiet()
	var told: Array[String] = []
	run.said.connect(func(text: String) -> void: told.append(text))
	await _ticks(2)
	var before: bool = _faint(&"e")
	await _tap(&"e")
	await _ticks(2)
	_check("No use: Burst with nobody ill is faint, and says why", before and KitText.NONE_ILL in told, "%s %s" % [before, told])
	var slot: int = _put(run.walker, OPEN + Vector3(0.0, 0.0, -12.0))
	swarm.infect_enemy(slot, 1)
	await _ticks(2)
	_check("No use: with one of them ill it isn't", not _faint(&"e"), "%d ill" % run.swarm().get_infected_count())
	await _begin(&"summon")
	await _quiet()
	var army: SummonKit = run.hand as SummonKit
	for unit: KitUnit in army.army():
		run.lose_unit(unit)
	army.motes = 0.0
	await _ticks(2)
	_check("No use: nobody to send, to call or to bind, and nothing to raise one with",
			[&"right", &"q", &"e", &"r"].all(_faint), "%s" % [[&"right", &"q", &"e", &"r"].map(_faint)])


## And what a press would take stands out.
func _check_what_it_takes() -> void:
	await _begin(&"earth")
	await _quiet()
	var earth: EarthKit = run.earth()
	earth.stone = 40.0
	var tuning: KitEarthTuning = earth.tuning
	var far: float = (tuning.push_find + tuning.push_look) * 0.5
	var wall: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -far), 0.0, 3))
	var other: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, far), 0.0, 3))
	_look_at(wall.middle())
	await _ticks(4)
	_check("It takes: the wall under his mark, from farther off", wall.blocks[0].meant > 1.0 and other.blocks[0].meant == 1.0, "%.1f m" % far)
	_look_at(OPEN + Vector3(-9.0, 0.0, -2.0))
	await _ticks(4)
	_check("It takes: not one as far off that he doesn't look at", wall.blocks[0].meant == 1.0 and not earth.lacks(EarthKit.PUSH).is_empty(), "")
	_look_at(wall.middle())
	await _ticks(4)
	await _tap(&"e")
	await _ticks(2)
	_check("It takes: and that one slides", wall.is_going() and not other.is_going(), "")
	await _begin(&"earth")
	await _quiet()
	earth = run.earth()
	earth.stone = 40.0
	wall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -4.0), 0.0, 3))
	_look_at(wall.middle())
	await _ticks(4)
	var lit: bool = wall.blocks[0].meant > 1.0
	hands.take(run.meteor())
	await _ticks(4)
	_check("It takes: with another kit in his hand nothing stands out", lit and wall.blocks[0].meant == 1.0, "")


## A box that was narrow and high for one line isn't as high for the next.
func _check_box() -> void:
	await _begin()
	await _quiet()
	hud._on_spoke(KitTalkText.TALN, "What is that?")
	await _ticks(4)
	hud._on_spoke(KitTalkText.TOAUMA, "I don't know. It wasn't there when we came.")
	await _ticks(6)
	var fits: float = hud._talk.get_combined_minimum_size().y
	_check("Box: no higher than what it says", absf(hud._talk.size.y - fits) < 1.0, "%.0f, needs %.0f" % [hud._talk.size.y, fits])


## With little Health left the edges stay red and his heart is heard, not only as he is struck.
func _check_last_of_it() -> void:
	await _begin()
	await _quiet()
	var most: float = taln.tuning.max_health
	var share: float = taln.body.last_share
	taln.health.current = most * (share + 0.1)
	taln.since_hurt = 0.0
	hud._last_health = taln.health.current
	await _ticks(20)
	var enough: Array = [hud._hurt.visible, run.sounds.bed(&"heart")]
	taln.since_hurt = 0.0
	taln.health.current = most * share * 0.3
	hud._last_health = taln.health.current
	await _ticks(30)
	var little: Array = [hud._hurt.visible, run.sounds.bed(&"heart")]
	taln.health.refill()
	await _ticks(60)
	var whole: Array = [hud._hurt.visible, run.sounds.bed(&"heart")]
	_check("Last of it: red at the edges and his heart, only while there is little left", not enough[0] and enough[1] < 0.02 and little[0] and little[1] > 0.1
			and not whole[0] and whole[1] < 0.02, "%s, %s, %s" % [enough, little, whole])


## A rock right behind him draws the camera in: then it looks from higher up.
func _check_at_a_wall() -> void:
	await _begin()
	await _quiet()
	var way := Vector3(0.0, 0.0, 1.0)
	camera.yaw = KitTaln.bearing_of(way)
	camera.pitch = 0.0
	await _ticks(60)
	var free: float = camera.view_camera().global_position.y - taln.global_position.y
	var tall: int = 0
	for i in run.layout.ledges.size():
		if run.layout.ledge_heights[i] > run.layout.ledge_heights[tall]:
			tall = i
	var rock: Rect2 = run.layout.ledges[tall]
	taln.reset_body(Vector3(rock.get_center().x, 0.0, rock.end.y + 1.3))
	camera.yaw = KitTaln.bearing_of(way)
	camera.pitch = 0.0
	await _ticks(90)
	var eye: Vector3 = camera.view_camera().global_position - taln.global_position
	_check("Rock behind him: the camera is near, and higher", Vector2(eye.x, eye.z).length() < 2.5 and eye.y > free + 0.2,
			"%.1f m off, %.1f high, was %.1f, at %s" % [Vector2(eye.x, eye.z).length(), eye.y, free, rock])
	# He goes along the rock, and leaps off it: his head and shoulders stay in the picture (P2-172).
	var out: Array[int] = [0, 0, 0]
	var moves: Array[Vector3] = [Vector3(9.0, 0.0, 0.0), Vector3(-9.0, 0.0, 0.0), Vector3(0.0, 9.0, 8.0)]
	for i in moves.size():
		taln.reset_body(Vector3(rock.get_center().x, 0.0, rock.end.y + 1.3))
		camera.yaw = KitTaln.bearing_of(way)
		camera.pitch = 0.0
		await _ticks(60)
		taln.launch(moves[i] + Vector3.UP * (3.0 if i < 2 else 0.0))
		for k in 60:
			await _ticks(1)
			await process_frame
			if not taln.airborne:
				break
			for up: float in [1.5, 1.8]:
				var seen: Vector2 = camera.view_camera().unproject_position(taln.get_global_transform_interpolated().origin + Vector3.UP * up)
				if not Rect2(0.0, 0.0, 1280.0, 720.0).has_point(seen):
					out[i] += 1
	_check("Rock behind him: he stays in the picture along it and on a leap off it", out == ([0, 0, 0] as Array[int]), "%s times out of it" % [out])
	# One of theirs behind him gets a hole instead.
	for stone: KitFoeStone in [run.outposts[0], run.breaker]:
		taln.reset_body(stone.global_position * Vector3(1, 0, 1) + way * (stone.radius + 1.2))
		camera.yaw = KitTaln.bearing_of(way)
		camera.pitch = 0.0
		await _ticks(90)
		eye = camera.view_camera().global_position - taln.global_position
		_check("%s behind him: the camera stays where it is" % stone.name, Vector2(eye.x, eye.z).length() > 4.0, "%.1f m off" % Vector2(eye.x, eye.z).length())
		# In front of him it is what he aims at.
		camera.yaw = KitTaln.bearing_of(-way)
		await _ticks(30)
		var to: Vector3 = camera.aim_point()
		_check("%s in front of him: he aims at it" % stone.name, Vector2(to.x - stone.global_position.x, to.z - stone.global_position.z).length() < stone.radius + 0.5, "at %.1v, it is at %.1v" % [to, stone.global_position])
