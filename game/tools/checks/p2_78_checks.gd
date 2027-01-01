extends "res://tools/checks/p2_41_base.gd"
## P2-78 (spec v1.92): what somebody sees who has never played: the two buttons
## of the kit he begins with, each on a card until he has used it, and where the
## Fortress is that he is told to break, or the Thunderclast.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_78_checks.gd

var hud: KitHud
var mark: KitGoalMark


func _run() -> void:
	await _check_buttons()
	await _check_mark()
	await _check_eye()
	await _check_behind()
	await _check_open()
	await _check_elsewhere()
	await _check_screens()


func _begin(everything: bool = false) -> void:
	await _fresh(&"meteor", everything)
	hud = run.get_node(^"KitHud")
	mark = hud._mark
	root.size = Vector2i(1280, 720)


func _title() -> String:
	return hud._card_name.text if hud._card.visible else ""


func _check_buttons() -> void:
	meta.wipe()
	await _begin()
	var strike: String = KitText.of(&"meteor", &"left")[0]
	var throws: String = KitText.of(&"meteor", &"right")[0]
	await _seconds(KitHud.CARD_SECONDS + 0.3)
	_check("Buttons: after the Well's his first run has a card for the first one", _title().contains(throws) and hud._card_line.text == KitText.of(&"meteor", &"right")[1], _title())
	await _seconds(KitHud.CARD_SECONDS + 2.0)
	_check("Buttons: it stays while he hasn't used it, and its button glows", _title().contains(throws) and (hud._slots[&"right"].style as StyleBoxFlat).bg_color != KitHud.DARK, _title())
	run.meteor().used.emit(&"right", true)
	await _seconds(2.0)
	_check("Buttons: what the kit does by itself isn't him", _title().contains(throws), _title())
	run.meteor().used.emit(&"right", false)
	await _seconds(KitHud.TEACH_AFTER + 0.3)
	_check("Buttons: he uses it, and soon the next one is there", _title().contains(strike), _title())
	run.meteor().used.emit(&"left", false)
	await _seconds(0.5)
	_check("Buttons: used right away, there is still time to look at it", _title().contains(strike), _title())
	await _seconds(KitHud.TEACH_LEAST + KitHud.TEACH_AFTER)
	_check("Buttons: then it goes", not _title().contains(strike), _title())

	await _begin()
	_check("Buttons: never again in a later run", _title().is_empty(), _title())
	meta.wipe()
	meta.know_kit_hint(&"well")
	await _begin()
	await _seconds(KitHud.TEACH_MOST + KitHud.TEACH_AFTER + 0.5)
	_check("Buttons: a card nobody heeds doesn't stay for ever", _title().contains(strike), _title())

	meta.wipe()
	await _begin()
	run.meteor().used.emit(&"right", false)
	run.meteor().used.emit(&"left", false)
	await _seconds(KitHud.CARD_SECONDS + 0.5)
	_check("Buttons: what he has found himself meanwhile he isn't told", not _title().contains(throws) and not _title().contains(strike), _title())

	for id: StringName in [&"meteor", &"plague", &"earth", &"summon"]:
		await _fresh(id, false)
		hud = run.get_node(^"KitHud")
		var due: Array = hud._cards.map(func(one: Array) -> StringName: return one[6] if one.size() > 6 else &"")
		var knows: Array[StringName] = []
		for button: StringName in [&"q", &"e", &"r"]:
			var ability: StringName = run.hand.ability_on(button)
			if ability != &"" and run.hand.knows(ability):
				knows.append(ability)
		_check("Buttons: what else %s has from the start is told too" % id, due.slice(1) == knows if id != &"meteor" else knows.is_empty(), "%s of %s" % [due, knows])

	meta.wipe()
	await _begin()
	run.story.begin(load("res://data/map/kits/stations/shelf.tres"))
	await _ticks(6)
	_quiet()
	await _seconds(KitHud.CARD_SECONDS + 0.3)
	_check("Buttons: at his first station they come before what the station takes", _title().contains(throws), _title())


## An eye opens on the other side of the stone, or over his head.
func _check_eye() -> void:
	meta.wipe()
	await _fresh(&"plague", true)
	hud = run.get_node(^"KitHud")
	var arrow: KitEyeMark = hud._eye
	var stone: KitFoeStone = run.outposts[0]
	var front: Vector3 = (stone.eye_at(0) - stone.global_position) * Vector3(1, 0, 1)
	front = front.normalized()
	run._next_eye = 1.0e9
	stone.open_left[0] = 0.0
	taln.reset_body(stone.global_position + front * (stone.radius + 14.0))
	_look_at(stone.eye_at(0))
	await _seconds(0.4)
	_check("Eye: nothing is shown while none is open", not arrow.visible, "")
	stone.open_an_eye(0, 60.0)
	await _seconds(0.5)
	_check("Eye: nor while he sees it", arrow.is_seen() and not arrow.visible, "")
	_look_at(taln.global_position + front * 20.0)
	await _seconds(0.5)
	_check("Eye: he looks away, and an arrow goes to it", arrow.visible and arrow._to().y > 0.5, "%s %s" % [arrow.visible, arrow._to()])
	taln.reset_body(stone.global_position - front * (stone.radius + 14.0))
	_look_at(stone.eye_at(0))
	await _seconds(0.5)
	_check("Eye: on the other side of the stone it is shown too", arrow.visible, "")
	taln.reset_body(stone.global_position + front * (stone.radius + KitRun.EYE_NEAR + 5.0))
	_look_at(taln.global_position + front * 20.0)
	await _seconds(0.5)
	_check("Eye: not from so far off", not arrow.visible, "")
	taln.reset_body(stone.global_position + front * (stone.radius + 14.0))
	_look_at(taln.global_position + front * 20.0)
	await _seconds(0.5)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(4.0, 40.0, 4.0)
	wall.add_child(shape)
	wall.collision_layer = PlagueKit.SOLID
	run.add_child(wall)
	var said: Array[String] = []
	run.said.connect(func(text: String) -> void: said.append(text))
	run._next_eye = 0.0
	await _seconds(0.1)
	var eye: Vector3 = stone.eye_at(stone.open_left.find(stone.open_left.max()))
	_check("Eye: he is told on which side one opens", said.has(KitText.EYE_OPENS % run.from_him(eye)), str(said))
	said.clear()
	wall.global_position = taln.global_position - front * 5.0
	await _seconds(0.5)
	_check("Eye: with a wall between them no arrow", not arrow.visible, "")
	run._next_eye = 0.0
	await _seconds(0.1)
	_check("Eye: and nobody tells him", said.is_empty(), str(said))
	wall.queue_free()
	run._next_eye = 1.0e9
	run.hands.take(run.meteor())
	await _seconds(0.5)
	_check("Eye: nor with a kit that doesn't shoot at eyes", not arrow.visible, "")


func _check_mark() -> void:
	meta.wipe()
	await _begin()
	var tuning: KitRunTuning = run.tuning
	await _seconds(0.6)
	var goal: KitFoeStone = run.goal_stone()
	var here: Vector3 = taln.global_position
	_check("Mark: the nearest Fortress, from the first moment", goal in run.outposts and run.outposts.all(func(one: KitFoeStone) -> bool: return goal.gap_to(here) <= one.gap_to(here))
			and mark.visible and mark._icon.shown == &"fortress", "")
	_check("Mark: with how far it is", mark._far.text == "%d m" % roundi(goal.global_position.distance_to(here)), mark._far.text)
	await _seconds(tuning.goal_told)
	_check("Mark: it goes once he has been told", not mark.visible, "")
	await _seconds(tuning.goal_idle - tuning.goal_told + 2.0)
	_check("Mark: and is back when he has struck nothing of it for a while", mark.visible, "")
	taln.reset_body(goal.global_position + Vector3(0.0, 0.0, goal.radius + tuning.goal_near * 0.5))
	await _seconds(0.6)
	_check("Mark: not while he stands near it", not mark.visible, "")
	taln.reset_body(OPEN)
	await _seconds(0.6)
	goal.hurt(1.0, goal.global_position)
	await _seconds(0.6)
	_check("Mark: a blow on it, and it goes", not mark.visible, "")
	await _seconds(tuning.goal_idle + 1.0)
	camera.set_view(KitCamera.View.OVER)
	await _ticks(4)
	_check("Mark: not over the whole map, which shows it", not mark.visible, "")
	camera.set_view(KitCamera.View.BEHIND)
	await _ticks(4)
	var whole := Rect2(Vector2.ZERO, mark.size)
	var out: Array[float] = []
	for i in 16:
		camera.yaw = TAU * i / 16.0
		await process_frame
		if not whole.grow(-60.0).has_point(mark.place()) or hud._map.get_global_rect().grow(KitPointer.RADIUS).has_point(mark.place()):
			out.append(camera.yaw)
	_check("Mark: whichever way he looks it is on the picture and clear of the map", mark.visible and out.is_empty(), "%s" % [out])
	taln.reset_body(Vector3(0.0, 0.0, -90.0))
	for i in 2:
		_put(run.brute, run.well_at() + Vector3(i * 2.0, 0.0, -20.0))
	await _seconds(0.8)
	_check("Mark: never while the Well needs him", run.watch.warns and hud._pointer.visible and not mark.visible, "")


func _check_behind() -> void:
	await _begin()
	taln.reset_body(OPEN)
	camera.yaw = PI
	await _seconds(0.8)
	await process_frame
	var slots: Rect2 = (hud._slots[&"left"].box as Control).get_global_rect()
	_check("Mark: behind him, its distance stands clear of his buttons", mark.visible and mark.way().y > 0.5 and mark._far.get_global_rect().end.y < slots.position.y, "%.0f over %.0f" % [mark._far.get_global_rect().end.y, slots.position.y])


func _check_open() -> void:
	await _begin()
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -8.0))
	await _seconds(run.tuning.goal_told + 1.0)
	for stone in run.outposts:
		stone.hurt(1.0e6, stone.global_position)
	await _seconds(1.0)
	_check("Mark: the Thunderclast as soon as it opens", run.goal_stone() == run.breaker and mark.visible and mark._icon.shown == &"thunderclast", "%s" % mark._icon.shown)
	run.breaker.hurt(1.0e6, run.breaker.global_position)
	await _seconds(0.5)
	_check("Mark: nothing left, no mark", run.goal_stone() == null and not mark.visible, "")


func _check_elsewhere() -> void:
	scene = KitMapLayout.scene_of(&"pass")
	await _begin(true)
	run.story.begin(load("res://data/map/kits/stations/pass.tres"))
	await _ticks(6)
	_quiet()
	_check("Mark: on The Pass the next Fortress in their road, not the nearest to him", run.goal_stone() == run.outposts[0], "")
	run.breaker.open_up()
	run.breaker.is_shut = false
	_check("Mark: and not the Thunderclast behind them", run.goal_stone() == run.outposts[0], "")
	scene = KitMapLayout.scene_of(&"count")
	await _begin(true)
	run.story.begin(load("res://data/map/kits/stations/count.tres"))
	await _seconds(0.8)
	_check("Mark: at Where He Kept the Count nobody says how far", mark.visible and mark._far.text.is_empty(), mark._far.text)
	scene = RUN


func _check_screens() -> void:
	meta.wipe()
	await _begin()
	run.story.begin(load("res://data/map/kits/stations/shelf.tres"))
	await _ticks(6)
	_quiet()
	var menu: KitMenu = run.get_node(^"KitMenu")
	menu._on_ended(Cycle.Outcome.HELD)
	await process_frame
	_check("Screens: at the end of a run nothing of the HUD is left behind the menu", not hud.visible, "")
	menu._shut()
	paused = false
	await _ticks(2)
	await process_frame
	_check("Screens: and it is back with the game", hud.visible, "")
	meta.mark_station(&"shelf", true)
	menu.ask_story()
	await process_frame
	var tags: Array[String] = []
	var fit: bool = true
	for row in menu._rows:
		if row.has_meta(&"tag"):
			var tag: Label = row.get_meta(&"tag")
			tags.append(tag.text)
			var title: float = row.get_theme_font(&"font").get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20).x
			fit = fit and tag.position.x - 30.0 > MenuLook.ICON_MARGIN + title and tag.position.x + tag.get_minimum_size().x <= row.size.x
	_check("Screens: at a fork he sees which kit he gets where", tags == [KitText.NAMES[&"plague"], KitText.NAMES[&"earth"]], "%s" % [tags])
	_check("Screens: and its name is clear of the station's", fit, "")
	paused = false
