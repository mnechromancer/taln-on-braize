extends "res://tools/checks/p2_41_base.gd"
## P2-55 (spec v1.70): the four-kit run's icons and faces: the sheet, a picture
## for everything that needs one, how an ability shows that it isn't ready, who
## talks with which face, the rows of the menus and how high they get, his
## stations as a path.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_55_checks.gd

## The lowest window it is played in.
const WINDOW_HIGH := 720.0

var story_tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")


func _run() -> void:
	_check_sheet()
	_check_program()
	_check_names()
	_check_path()
	await _check_hud()
	await _check_faces()
	await _check_menus()
	print("")
	print("MANUAL  Whether somebody who has never seen them can tell the icons apart in a fight.")


func _check_sheet() -> void:
	var sheet: Image = (load("res://art/sprites/icons.png") as Texture2D).get_image()
	var palette: Dictionary = {}
	for group: Dictionary in [KitLook.PALETTE.environment, KitLook.PALETTE.signals, KitLook.PALETTE.taln, KitLook.PALETTE.roshar]:
		for color: Color in group.values():
			palette[color.to_html(false)] = true
	var alpha: int = 0
	var strange: Dictionary = {}
	for y in sheet.get_height():
		for x in sheet.get_width():
			var at: Color = sheet.get_pixel(x, y)
			if at.a8 != 0 and at.a8 != 255:
				alpha += 1
			elif at.a8 == 255 and not palette.has(at.to_html(false)):
				strange[at.to_html(false)] = true
	_check("Sheet: only the palette's colors, each pixel there or not", alpha == 0 and strange.is_empty(), "%d half there, %s" % [alpha, strange.keys()])
	var empty: Array = []
	for name: String in KitIcons.names():
		var region: Rect2 = KitIcons.texture(name).region
		if not Rect2(Vector2.ZERO, sheet.get_size()).encloses(region) or sheet.get_region(Rect2i(region)).is_invisible():
			empty.append(name)
	_check("Sheet: a picture at every place it says there is one", empty.is_empty() and KitIcons.names().size() > 80, "%d icons, empty: %s" % [KitIcons.names().size(), empty])


## Before it runs the program shows its own picture, not the engine's (P2-110).
func _check_program() -> void:
	var icon: Texture2D = load(ProjectSettings.get_setting("application/config/icon")) as Texture2D
	var splash: Texture2D = load(ProjectSettings.get_setting("application/boot_splash/image")) as Texture2D
	_check("Program: its own icon, big enough for a Mac, and its own first picture", icon != null and icon.get_size() == Vector2(1024, 1024) and splash != null
			and splash.get_width() * 9 == splash.get_height() * 16 and not ProjectSettings.get_setting("application/boot_splash/use_filter"), str(icon))


func _check_names() -> void:
	var wanted: Array[StringName] = [&"taln", &"taln_less", &"taln_far", &"toauma", &"other", &"held"]
	for id: StringName in KitText.NAMES:
		wanted.append(id)
	wanted.append_array(KitText.FOES.keys())
	wanted.append_array(PauseMenu.ICONS.values())
	wanted.append_array(PauseMenu.TALK_ICONS)
	wanted.append_array(KitTalkText.TOPICS.keys().map(KitText.talk_icon))
	for id: StringName in KitText.STATIONS:
		wanted.append(KitText.STATIONS[id].icon)
	var without: Array = wanted.filter(func(name: StringName) -> bool: return not KitIcons.has(name))
	_check("Names: kits, enemies, maps, stations, memories and rows all have one", without.is_empty(), str(without))
	_check("Names: every map has its plan, and every pause row its icon", KitText.MAPS.keys().all(func(id: StringName) -> bool: return KitMapLayout.of(id) != null)
			and UiText.PAUSE_ROWS.keys().all(func(id: StringName) -> bool: return PauseMenu.ICONS.has(id))
			and PauseMenu.TALK_ICONS.size() == KitText.TALK_ROWS.size(), "")


func _check_path() -> void:
	var steps: Array[Array] = StoryPath.columns(story_tuning)
	var count: int = 0
	var wrong: Array = []
	var where: Dictionary = {}
	for i in steps.size():
		for one: KitStation in steps[i]:
			count += 1
			where[one.id] = i
	for one in story_tuning.stations:
		for before in one.after:
			if where[before] >= where[one.id]:
				wrong.append(one.id)
	_check("Path: every station once, right of all that come before it", count == story_tuning.stations.size() and wrong.is_empty() and steps[0].size() == 1,
			str(steps.map(func(step: Array) -> int: return step.size())))


func _check_hud() -> void:
	await _fresh(&"plague", true)
	var hud: KitHud = run.get_node(^"KitHud")
	await process_frame
	var without: Array = []
	for kit in run.kits:
		run.take_kit(kit)
		await process_frame
		await process_frame
		for button: StringName in hud._slots:
			var slot: Dictionary = hud._slots[button]
			var ability: StringName = button if button in [&"left", &"right"] else kit.ability_on(button)
			if (slot.box as Control).visible and (slot.icon as KitIcon).shown != KitIcons.ability(kit.id, ability):
				without.append([kit.id, button])
		if hud._kits.any(func(cell: Dictionary) -> bool: return (cell.icon as KitIcon).shown == &""):
			without.append(kit.id)
	_check("HUD: each button shows its ability's icon, whatever is in his hand", without.is_empty(), str(without))
	run.take_kit(run.plague())
	await _ticks(4)
	await _tap(&"q")
	await _ticks(4)
	await process_frame
	var spores: Dictionary = hud._slots[&"q"]
	var share: float = (spores.icon as KitIcon).share
	var dim: float = (spores.name as Label).modulate.a
	_check("HUD: used, its icon fills up again from below", share < 0.5 and dim < 1.0, "%.2f" % share)
	run.plague().cooldowns.clear()
	spores.waited = 2.0
	await process_frame
	await process_frame
	_check("HUD: and lights up once when it is ready", (spores.icon as KitIcon).share >= 1.0 and spores.lit > 0.0, "%.2f" % spores.lit)
	for i in 40:
		await process_frame
	_check("HUD: for a moment only", is_zero_approx(spores.lit), "")
	run.plague().auto_on = true
	run.take_kit(run.earth())
	run.earth().step = 2
	await process_frame
	await process_frame
	var cells: Array = hud._kits
	_check("HUD: a kit put away shows whether it goes on or waits, and how much harder it hits",
			(cells[1].state as KitIcon).shown == &"auto" and not (cells[2].state as KitIcon).visible and (cells[2].harder as KitIcon).visible
			and (cells[2].steps as Label).text == "2" and not (cells[1].harder as KitIcon).visible, "")
	hud.card("A", "Short.", Color.WHITE)
	hud._card_left = 0.0
	for i in 3:
		await process_frame
	var short: float = hud._card.size.x
	hud._cards.clear()
	hud._card_left = 0.0
	hud.card("A", KitText.FOES[&"kit_duelist"][1], Color.WHITE, &"", &"kit_duelist")
	for i in 4:
		await process_frame
	var was: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	# The longest thing there is to say about anybody.
	var longest: String = KitText.FOES[&"kit_duelist"][1]
	for words: Array in KitText.FOES.values():
		longest = words[1] if (words[1] as String).length() > longest.length() else longest
	hud._cards.clear()
	hud._card_left = 0.0
	hud.card("A", longest, Color.WHITE, &"", &"kit_duelist")
	await _seconds(KitHud.CARD_COMES + 0.1)
	var wide: Rect2 = hud._card.get_global_rect()
	var window: Vector2 = hud._root.size
	# Not on him: he stands in the middle, and his buttons and his Health are under him.
	var health: Rect2 = (hud._health.back as Control).get_global_rect()
	var map: Rect2 = hud._map.get_global_rect()
	_check("HUD: a long card has several lines and keeps clear of him, his Health and the small map", hud._card_icon.shown == &"kit_duelist" and wide.size.x > short
			and wide.position.x >= health.end.x and wide.position.y >= map.end.y and wide.end.x <= window.x and wide.end.y <= window.y,
			"%.0f and %.0f wide, from %.0f, Health ends at %.0f, the map at %.0f of %s" % [short, wide.size.x, wide.position.x, health.end.x, map.end.y, window])
	root.size = was


func _check_faces() -> void:
	meta.wipe()
	var tuning: KitTalkTuning = KitTalk.TUNING
	var faces: Array = [KitHud.face_of(&"taln")]
	var given: Array[StringName] = KitTalkText.memories()
	meta.memories_given = given.slice(0, tuning.other_given)
	faces.append(KitHud.face_of(&"taln"))
	meta.memories_given = given.slice(0, tuning.far_given)
	faces.append(KitHud.face_of(&"taln"))
	_check("Faces: Taln looks like what he has given up", faces == [&"taln", &"taln_less", &"taln_far"], str(faces))
	_check("Faces: Toa'uma has his own, and so has whoever has his voice", KitHud.face_of(&"toauma") == &"toauma" and KitHud.face_of(&"other") == &"other", "")
	meta.wipe()
	var hud: KitHud = run.get_node(^"KitHud")
	hud._on_spoke(&"taln", "They're slow today.")
	var first: String = hud._before.text
	await process_frame
	hud._on_spoke(&"toauma", "Mud.")
	await process_frame
	await process_frame
	_check("Talk: his face, his line, and the one before it over it", hud._talk.visible and hud._face.shown == &"toauma" and hud._spoken.text == "Mud."
			and hud._before.text.contains("They're slow today.") and first.is_empty(), hud._before.text)
	hud._on_spoke(&"taln", "The long one. This is somewhere in the middle of it. The sixth year, I think, or it could be the one after.")
	hud._line.text = "It's over"
	hud._line_left = 1.0
	for f in 4:
		await process_frame
	_check("Talk: a story stands at the left, clear of the middle (P2-115)", hud._talk.visible and hud._talk.get_global_rect().end.x < 440.0, "%s of %s" % [hud._talk.get_global_rect(), hud._root.size])
	hud._talk_calls = true
	hud._fit_talk()
	for f in 4:
		await process_frame
	var talk: Rect2 = hud._talk.get_global_rect()
	_check("Talk: what he has to hear in the middle", absf(talk.get_center().x - hud._root.size.x * 0.5) < 2.0, str(talk))
	_check("Talk: a line over the middle goes under what they say, however long that is", not talk.intersects(hud._line.get_global_rect())
			and hud._line.get_global_rect().position.y - talk.end.y < 40.0, "%s, %s" % [talk, hud._line.get_global_rect()])


## The panel fits the window, and no row's line is longer than its box.
func _fits(menu: KitMenu) -> String:
	for i in 3:
		await process_frame
	var panel: Control = menu._column.get_parent()
	if panel.size.y > WINDOW_HIGH:
		return "%.0f high" % panel.size.y
	for row in menu._rows:
		if not row.has_meta(&"icon") and not row.has_meta(&"picture"):
			return "no icon: %s" % row.text
		for label: Label in row.find_children("*", "Label", false, false):
			var needs: float = label.get_line_count() * label.get_line_height()
			if label.position.y + needs > row.size.y:
				return "too long: %s" % label.text
			# Its name is over its line, in a row beside a higher one too.
			var box: StyleBox = row.get_theme_stylebox(&"normal")
			if label.text != "%d" % (menu._rows.find(row) + 1) and absf((row.size.y - box.content_margin_bottom) * 0.5 - MenuLook.LINE_DOWN * 0.65) > 3.0:
				return "its name lies on its line: %s" % row.text
	return ""


## What they say between two runs stands at the right, whatever it is, beside
## the rows and in the window; and his way has a name under each picture (P2-107).
func _check_beside(menu: KitMenu) -> void:
	var out: Array[String] = []
	var most: float = 0.0
	var before: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	for topic: StringName in KitTalkText.TOPICS:
		# A whole conversation is never on a screen (KitTalk.tell_a_piece).
		if KitTalk.runs_on(topic):
			continue
		for piece: Array in KitTalkText.pieces(topic):
			menu._talk_beside(piece)
			await process_frame
			await process_frame
			var plate: Rect2 = menu._beside_it.get_global_rect()
			most = maxf(most, plate.end.y)
			if plate.intersects((menu._column.get_parent() as Control).get_global_rect()) or plate.end.x > menu._cover.size.x or plate.end.y > WINDOW_HIGH:
				out.append("%s: %s" % [topic, plate])
	_check("Stations: every piece they can tell there fits beside the rows", out.is_empty() and most > 100.0, "down to %.0f at most, %d don't: %s" % [most, out.size(), out.slice(0, 2)])
	root.size = before
	var path: StoryPath = menu.find_children("*", "StoryPath", true, false)[0]
	var wide: Array = KitText.STATIONS_SHORT.values().filter(func(called: String) -> bool:
		return path.get_theme_default_font().get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1.0, StoryPath.NAME_SIZE).x > StoryPath.APART - 2.0)
	_check("Stations: each has a name under its picture, none as wide as the way to the next", wide.is_empty() and story_tuning.stations.all(func(one: KitStation) -> bool: return KitText.STATIONS_SHORT.has(one.id)), str(wide))
	meta.stations_held.assign([&"shelf"])
	menu._shut()
	menu.ask_story()
	await process_frame
	path = menu.find_children("*", "StoryPath", true, false)[0]
	var first: StringName = path.looked_at
	menu._rows[1].grab_focus()
	_check("Stations: the row he is on shows on his way", first == &"watch" and path.looked_at == &"gates", "%s, %s" % [first, path.looked_at])


## The start screen: two ways in, then the kits, then the map; and the maps by their plans.
func _check_start(menu: KitMenu) -> void:
	meta.wipe()
	meta.mark_station(&"shelf", true)
	menu.ask_start()
	for i in 6:
		await process_frame
	var line: Label = menu._rows[0].find_children("*", "Label", false, false)[0]
	var tiles: Array[Button] = menu._rows.filter(func(row: Button) -> bool: return row.has_meta(&"picture"))
	tiles[2].grab_focus()
	_check("Start: his stations say how many he has Held, the kits stand beside each other, and the one he is on says what it does",
			line.text == KitText.STORY_LINE_HELD % [1, 9] and tiles.size() == 5 and tiles[0].position.y == tiles[4].position.y
			and menu._about.text == KitText.KIT_LINES[&"earth"], "%s / %s" % [line.text, menu._about.text])
	menu._shut()
	menu.ask_map()
	for i in 3:
		await process_frame
	var plans: Array = menu._rows.filter(func(row: Button) -> bool: return row.has_meta(&"picture")).map(func(row: Button) -> KitPlan: return row.get_meta(&"picture"))
	var other: Array = plans.filter(func(plan: KitPlan) -> bool:
		var from: Vector2 = plan._at(plan.layout.well)
		var to: Vector2 = plan._at(plan.layout.breaker)
		var room := Rect2(Vector2.ZERO, plan.size)
		return not room.has_point(from) or not room.has_point(to) or from.y <= to.y or plan.size.x > KitMenu.PLAN.x or plan.size.y > KitMenu.PLAN.y)
	_check("Maps: each has its own plan, the Well at its foot and the Thunderclast at its head", plans.size() == menu.maps().size() and other.is_empty(), "%d plans, %d wrong" % [plans.size(), other.size()])
	menu._held = 0.0
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	menu._unhandled_key_input(escape)
	for i in 6:
		await process_frame
	_check("Maps: Escape goes back to the start screen", menu.asks == &"start", String(menu.asks))
	menu._shut()
	meta.wipe()


func _check_menus() -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	var wrong: Array[String] = []
	menu.ask_start()
	for i in 6:
		await process_frame
	# That run has begun, so it doesn't ask: the start screen comes from a new one.
	run.queue_free()
	paused = false
	await process_frame
	run = (load(KitMapLayout.scene_of(&"two")) as PackedScene).instantiate()
	root.add_child(run)
	menu = run.get_node(^"KitMenu")
	for i in 10:
		await process_frame
	wrong.append(await _fits(menu))
	menu._shut()
	menu.ask_map()
	wrong.append(await _fits(menu))
	menu._shut()
	menu.ask_practice()
	wrong.append(await _fits(menu))
	# The most his screen can have: two stations to pick from, memories gone, and a piece to read.
	meta.wipe()
	meta.memories_given = KitTalkText.memories().slice(0, 6)
	for kit in run.kits:
		meta.knacks[kit.id] = KitKnack.OF[kit.id][0]
	for one in story_tuning.stations:
		meta.mark_station(one.id, true)
		menu._shut()
		menu.ask_story()
		var there: String = await _fits(menu)
		wrong.append("" if there.is_empty() else "%s Held: %s" % [one.id, there])
	await _check_beside(menu)
	menu._shut()
	menu.ask_try()
	wrong.append(await _fits(menu))
	meta.memories_given = []
	meta.memories_due = 1
	for id in KitTalkText.memories():
		meta.talk_told[id] = 99
	menu._shut()
	menu.ask_memory()
	wrong.append(await _fits(menu))
	menu._shut()
	menu.ask_offer([{"kit": run.earth(), "ability": &"tower"}, {"kit": run.summon(), "ability": &"hound"}, {"kit": run.meteor(), "ability": &""}] as Array[Dictionary])
	var icons := func() -> Array: return menu._rows.map(func(row: Button) -> StringName: return (row.get_meta(&"icon") as KitIcon).shown)
	var offered: Array = icons.call()
	wrong.append(await _fits(menu))
	menu._shut()
	run.meteor().knack = KitKnack.TWICE
	menu.ask_offer([{"kit": run.meteor(), "ability": &""}] as Array[Dictionary])
	offered.append_array(icons.call())
	menu._shut()
	for kit in run.kits:
		menu.ask_knack(kit)
		offered.append_array(icons.call())
		wrong.append(await _fits(menu))
		menu._shut()
	meta.knacks_due.assign([&"shelf"])
	menu.ask_knack_for_good()
	wrong.append(await _fits(menu))
	menu._shut()
	var ways: Array = []
	for kit in run.kits:
		ways.append_array(KitKnack.OF[kit.id])
	_check("Menus: every row has its icon and room for its line, and every screen fits 720 lines", wrong.all(func(one: String) -> bool: return one.is_empty()), str(wrong))
	_check("Menus: what he picks from shows what it is", offered == [&"tower", &"hound", &"knack", &"harder"] + ways, str(offered))
	await _check_start(menu)
	run.begin(&"meteor", true)
	await _ticks(4)
	run.pause_menu.open()
	var rows: Dictionary = run.pause_menu._rows
	var before: StringName = (rows[&"talk"].get_meta(&"icon") as KitIcon).shown
	run.pause_menu.press(&"talk")
	_check("Pause: how much they talk is on its row's icon", before == &"talk" and (rows[&"talk"].get_meta(&"icon") as KitIcon).shown == &"calls", "")
	run.pause_menu.close()
