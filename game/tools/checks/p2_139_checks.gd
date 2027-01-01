extends "res://tools/checks/p2_41_base.gd"
## P2-139 (spec v2.53): the best moment of a run is filmed while it happens and goes on
## beside the end screen: which one that is, what of the picture it takes, how its
## pictures lie on the sheet, that a better one takes its place, that it stands still in
## the pause. And the wall with the best one of each station: what is kept, where, and
## when a new one goes there. A headless run draws nothing, so the pictures here are made up.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_139_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var menu: KitMenu


func _run() -> void:
	meta = Meta.state()
	root.size = Vector2i(1280, 720)
	_clean()
	_check_piece()
	await _check_best()
	await _check_screen()
	await _check_kept()
	await _check_wall()
	await _check_way()
	await _check_off()
	_clean()
	print("\nMANUAL  Whether he likes to see it again, and whether taking it costs the picture anything.")


func _clean() -> void:
	var folder: String = KitMoment.file_of(&"x").get_base_dir()
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)


# --- which piece, and where it goes ----------------------------------------------

func _check_piece() -> void:
	var cell: Vector2i = KitMoment.tuning.cell
	var at: Vector2 = Vector2(0.5, 0.58)
	var small: Rect2 = KitMoment.piece_of(Vector2i(1280, 720), at)
	var big: Rect2 = KitMoment.piece_of(Vector2i(1920, 1080), at)
	_check("Piece: one pixel for one in a small window, two by two in a big one", small.size == Vector2(cell) and big.size == Vector2(cell) * 2.0, "%s %s" % [small, big])
	_check("Piece: around him", small.get_center().distance_to(at * Vector2(1280, 720)) < 2.0, "%s" % small.get_center())
	var edges: bool = true
	for picture: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3840, 2160), Vector2i(640, 360), Vector2i(320, 180)]:
		for middle: Vector2 in [Vector2.ZERO, Vector2.ONE, Vector2(0.5, 0.5), Vector2(0.02, 0.97)]:
			edges = edges and Rect2(Vector2.ZERO, picture).encloses(KitMoment.piece_of(picture, middle))
	_check("Piece: never over the picture's edge, in any window", edges, "")
	var film := KitMoment.Film.new()
	film.cell = Vector2i(10, 5)
	film.in_a_row = 4
	film.holds = 8
	film.first = 6
	_check("Sheet: beside each other, row for row, and round again", film.piece(0) == Rect2(20, 5, 10, 5) and film.piece(1) == Rect2(30, 5, 10, 5) and film.piece(2) == Rect2(0, 0, 10, 5), "")
	_check("Sheet: all of them have their place", KitMoment.tuning.frames % KitMoment.tuning.in_a_row == 0 and KitMoment.tuning.cell.x * KitMoment.tuning.in_a_row <= 4096, "")


# --- the best one ----------------------------------------------------------------

func _check_best() -> void:
	await _fresh()
	var moment: KitMoment = run.moment
	_check("Best: nothing yet", moment.film == null, "")
	await _seconds(1.5)
	run.landed_hard.emit(taln.global_position, 20.0, 3)
	await _seconds(1.0)
	_check("Best: three in one landing is nothing to show", moment.film == null, "")
	run.landed_hard.emit(taln.global_position, 20.0, 10)
	await _seconds(0.3)
	_check("Best: it goes on for a moment after the blow", moment.film == null, "")
	await _seconds(0.7)
	var one: KitMoment.Film = moment.film
	_check("Best: ten in one landing, with what came before it", one != null and one.kind == KitMoment.CROWD and one.many == 10 and one.frames == KitMoment.tuning.frames, "")
	if one == null:
		return
	var after: int = one.frames - 1 - one.at_blow
	_check("Best: the blow is in it, near its end", absf(after - KitMoment.tuning.after * KitMoment.tuning.taken) <= 1.0, "%d after it" % after)
	await _seconds(1.5)
	run.landed_hard.emit(taln.global_position, 20.0, 8)
	await _seconds(1.0)
	_check("Best: eight don't take its place", moment.film == one, "")
	run.wall_crushed.emit(14)
	await _seconds(1.0)
	var two: KitMoment.Film = moment.film
	_check("Best: fourteen under a wall do, on the other sheet", two != one and two.kind == KitMoment.CRUSH and two.many == 14 and two.sheet != one.sheet, "")
	run.outpost_fell.emit(run.outposts[0])
	await _seconds(1.0)
	_check("Best: a Fortress is worth less than that", moment.film == two, "")
	run.threw_for_him.emit(taln.global_position, 14)
	await _seconds(1.0)
	_check("Best: as many under the Thunderclast's own stone are worth more", moment.film.kind == KitMoment.THEIRS and moment.film.many == 14, "%s" % moment.film.kind)
	# One after the other, each a bit more: the last one counts, and it is one film.
	for chain in range(1, 31):
		run.plague().went_off.emit(chain)
		await _ticks(1)
	await _seconds(1.0)
	_check("Best: of a chain, all of it", moment.film.kind == KitMoment.SICK and moment.film.many == 30, "%d" % moment.film.many)
	var has: int = moment._next
	paused = true
	for i in 30:
		await process_frame
	paused = false
	_check("Best: it takes nothing while the game stands still", moment._next == has, "")
	await _seconds(1.0)
	run.landed_hard.emit(taln.global_position, 20.0, 60)
	await _ticks(6)
	run._end(Cycle.Outcome.HELD)
	_check("Best: a blow that ends the run is kept as it is by then", moment.film.many == 60, "%d" % moment.film.many)
	await _fresh()
	run.outpost_fell.emit(run.outposts[0])
	await _seconds(0.3)
	_check("Best: a new run begins with none", run.moment.film == null, "")
	await _seconds(1.0)
	run.outpost_fell.emit(run.outposts[0])
	await _seconds(KitMoment.tuning.after_fort + 0.2)
	_check("Best: no Fortress that fell far away from him", run.moment.film == null, "")
	var fort: KitFoeStone = run.outposts[0]
	await _before(fort, PI)
	run.outpost_fell.emit(fort)
	await _seconds(KitMoment.tuning.after_fort + 0.2)
	_check("Best: none he has his back to", run.moment.film == null, "")
	await _before(fort, 0.0)
	run.outpost_fell.emit(fort)
	await _seconds(KitMoment.tuning.after_fort * 0.6)
	var it: Vector2 = run.moment._place_of(run.moment._about)
	var him: Vector2 = run.moment._place_of(taln.global_position + Vector3.UP)
	_check("Best: the piece has him and the Fortress in it", run.moment._middle.distance_to((it + him) * 0.5) < 0.05, "%s of %s and %s" % [run.moment._middle, it, him])
	await _seconds(KitMoment.tuning.after_fort)
	_check("Best: a Fortress where there is nothing else", run.moment.film != null and run.moment.film.kind == KitMoment.FORT, "")
	var goes_on: int = run.moment.film.frames - 1 - run.moment.film.at_blow
	_check("Best: that one goes on until it is down", absf(goes_on - KitMoment.tuning.after_fort * KitMoment.tuning.taken) <= 1.0, "%d after it" % goes_on)


## He stands before that Fortress on its lane's side and looks at it, or turned from it by so much.
func _before(fort: KitFoeStone, turned: float) -> void:
	taln.global_position = fort.global_position + Vector3(3.0, 0.2, 14.0)
	taln.reset_physics_interpolation()
	run.camera().yaw = turned
	await _seconds(0.8)


# --- beside the end screen -------------------------------------------------------

func _check_screen() -> void:
	await _at(&"shelf", [])
	await _strike(12)
	await _ends()
	var view: KitMomentView = _view()
	_check("Screen: the film goes on beside it", view != null and view.film == run.moment.film, "")
	if view == null:
		return
	_check("Screen: with what it shows", _texts(menu._beside_it).contains(KitText.END_MOST[&"crowd"] % 12), _texts(menu._beside_it))
	for i in 4:
		await process_frame
	var column: Rect2 = (menu._column.get_parent() as Control).get_global_rect()
	var plate: Rect2 = (menu._beside_it.get_child(0) as Control).get_global_rect()
	_check("Screen: nothing lies on anything, all of it in the window", not column.intersects(plate) and Rect2(0, 0, 1280, 720).encloses(plate) and Rect2(0, 0, 1280, 720).encloses(column), "%s %s" % [column, plate])
	var first: int = view.number()
	for i in 20:
		await process_frame
	_check("Screen: it goes on while the game stands still", paused and view.number() > first, "%d, then %d" % [first, view.number()])
	for i in 220:
		await process_frame
	_check("Screen: and begins again", view.number() < view.film.frames, "")
	# Nobody counts there.
	await _at(&"count", _all())
	await _strike(12)
	await _ends()
	_check("Screen: no number where nobody counts", _texts(menu._beside_it).contains(KitText.MOMENT_UNCOUNTED[&"crowd"]) and not _texts(menu._beside_it).contains("12"), _texts(menu._beside_it))
	await _at(&"shelf", [])
	await _ends()
	_check("Screen: no plate where there was nothing", menu._beside_it == null, "")
	var said: bool = true
	for kind: StringName in [KitMoment.CROWD, KitMoment.CRUSH, KitMoment.SICK, KitMoment.THEIRS, KitMoment.FORT]:
		said = said and not KitMenu.words_for(kind, 7, false).is_empty() and not KitMenu.words_for(kind, 7, true).contains("7") and KitIcons.has(KitMoment.ICONS[kind])
	_check("Screen: words and a picture for each kind", said, "")


# --- what is kept ----------------------------------------------------------------

func _made_up(shade: float) -> Image:
	var t: KitMomentTuning = KitMoment.tuning
	var image := Image.create(t.cell.x * t.in_a_row, t.cell.y * ceili(float(t.frames) / t.in_a_row), false, Image.FORMAT_RGBA8)
	image.fill(Color(shade, 0.0, 0.0))
	return image


## Keeps this run's film with a made-up picture, if keep() would.
func _keep(shade: float) -> bool:
	var moment: KitMoment = run.moment
	var id: StringName = moment.kept_as()
	if id == &"" or not moment.is_better_than_kept():
		return false
	moment.write(id, moment.film, moment.best, _made_up(shade))
	moment.wait()
	return true


func _check_kept() -> void:
	await _at(&"shelf", [])
	await _strike(12)
	_check("Kept: under its station's name", run.moment.kept_as() == &"shelf" and _keep(1.0) and FileAccess.file_exists(KitMoment.file_of(&"shelf")), "%s" % run.moment.kept_as())
	var back: KitMoment.Film = KitMoment.read(&"shelf")
	_check("Kept: the same film, half as wide", back != null and back.many == 12 and back.kind == KitMoment.CROWD and back.cell == KitMoment.tuning.cell / 2 and back.frames == run.moment.film.frames and back.first == run.moment.film.first, "")
	await _at(&"shelf", [])
	await _strike(9)
	_check("Kept: one that isn't better doesn't go there", not _keep(0.5) and KitMoment.read(&"shelf").many == 12, "")
	await _at(&"shelf", [])
	await _strike(20)
	_check("Kept: a better one does", _keep(0.5) and KitMoment.read(&"shelf").many == 20, "")
	meta.load_state()
	var again: KitMoment.Film = KitMoment.read(&"shelf")
	_check("Kept: in the file too", again != null and again.many == 20 and again.kind == KitMoment.CROWD, "")
	await _at(&"shelf", [], true)
	await _strike(30)
	_check("Kept: nothing of a try", run.moment.kept_as() == &"", "")
	await _fresh()
	_check("Kept: nothing of free play", run.moment.kept_as() == &"", "")
	DirAccess.remove_absolute(KitMoment.file_of(&"shelf"))
	_check("Kept: without its file there is none, and no error", KitMoment.read(&"shelf") == null, "")
	meta.begin_story_again()
	_check("Kept: beginning the story again leaves them", meta.moments.has(&"shelf"), "")


# --- the wall --------------------------------------------------------------------

func _check_wall() -> void:
	meta.wipe()
	await _at(&"shelf", [])
	menu.ask_story()
	_check("Wall: no row for it before there is one", not menu.option_texts().any(func(text: String) -> bool: return text.contains(KitText.MOMENTS)), "")
	menu._shut()
	await _strike(12)
	_keep(1.0)
	menu.ask_story()
	var row: int = menu.option_texts().find_custom(func(text: String) -> bool: return text.contains(KitText.MOMENTS))
	_check("Wall: a row on the stations screen then", row >= 0, "")
	if row < 0:
		return
	for i in 30:
		await process_frame
	menu.press(row)
	await process_frame
	var wall: KitMomentWall = menu.find_children("*", "KitMomentWall", true, false)[0]
	for i in 14:
		await process_frame
	_check("Wall: a place for each of the nine", menu.asks == &"moments" and wall.get_child_count() == tuning.stations.size(), "%d" % wall.get_child_count())
	_check("Wall: the one he has goes on there, the others are dark", wall.films[0] != null and wall.films.filter(func(one: KitMoment.Film) -> bool: return one != null).size() == 1 and wall.find_children("*", "KitMomentView", true, false).size() == 1, "")
	_check("Wall: its place's name and what it shows", _texts(wall).contains(KitText.STATIONS_SHORT[&"shelf"]) and _texts(wall).contains(KitText.END_MOST[&"crowd"] % 12) and _texts(wall).count(KitText.MOMENT_NONE) == 8, _texts(wall))
	_check("Wall: every place as wide as its film", range(9).all(func(i: int) -> bool: return is_equal_approx((wall.get_child(i) as Control).size.x, KitMenu.WALL_WIDE)), "")
	var panel: Rect2 = (menu._column.get_parent() as Control).get_global_rect()
	_check("Wall: all of it in the window", Rect2(0, 0, 1280, 720).encloses(panel), "%s" % panel)
	# Whatever it shows, its words fit under it.
	var had: Dictionary = meta.moments.duplicate(true)
	for of: Array in [[tuning.stations, KitMenu.WALL_WIDE], [tuning.past, KitMenu.PAST_WIDE]]:
		for kind: StringName in [KitMoment.CROWD, KitMoment.CRUSH, KitMoment.SICK, KitMoment.THEIRS, KitMoment.FORT]:
			for uncounted: bool in [false, true]:
				for station: KitStation in of[0]:
					meta.moments[station.id] = {"kind": String(kind), "many": 188, "worth": 1.0, "uncounted": uncounted}
				var one := KitMomentWall.new(menu._places_of(of[0]), 3, of[1], true)
				root.add_child(one)
				await process_frame
				var wide: float = one.get_children().reduce(func(most: float, column: Control) -> float: return maxf(most, column.get_combined_minimum_size().x), 0.0)
				if wide > of[1]:
					_check("Wall: words that fit under it", false, "%s %s %.0f of %.0f" % [kind, uncounted, wide, of[1]])
				one.free()
	meta.moments.assign(had)
	for i in 30:
		await process_frame
	menu.press(0)
	_check("Wall: back to the stations", menu.asks == &"story", "%s" % menu.asks)
	# The runs on Roshar have their own.
	menu.ask_past()
	_check("Wall: none of Roshar yet", not menu.option_texts().any(func(text: String) -> bool: return text.contains(KitText.MOMENTS)), "")
	meta.keep_moment(tuning.past[0].id, {"kind": "fort", "many": 1, "worth": 9.0})
	menu.ask_past()
	_check("Wall: one for Roshar", menu.option_texts().any(func(text: String) -> bool: return text.contains(KitText.MOMENTS)), "")


# --- the whole way ---------------------------------------------------------------

func _check_way() -> void:
	meta.wipe()
	await _at(&"shelf", _all())
	for i in tuning.stations.size():
		meta.keep_moment(KitMoment.way_name(i), {"kind": "crowd", "many": 10 + i, "worth": 10.0})
	run.story.begin(tuning.stations[8], false, null, KitMarch.fresh(tuning, 8))
	_check("Way: each place has its own name", run.moment.kept_as() == &"way.8", "%s" % run.moment.kept_as())
	run.moment.film = null
	run.moment.keep()
	_check("Way: a place with nothing to show takes the last way's away", not meta.moments.has(&"way.8") and meta.moments.has(&"way.7"), "")
	menu._march_ended(true)
	for i in 4:
		await process_frame
	var walls: Array[Node] = menu.find_children("*", "KitMomentWall", true, false)
	_check("Way: all nine of them at its end", walls.size() == 1 and (walls[0] as KitMomentWall).ids.size() == 9 and (walls[0] as KitMomentWall).ids[3] == &"way.3", "")
	var panel: Rect2 = (menu._column.get_parent() as Control).get_global_rect()
	_check("Way: and it fits", Rect2(0, 0, 1280, 720).encloses(panel), "%s" % panel)
	menu._march_ended(false)
	_check("Way: the path where he didn't get there", menu.find_children("*", "KitMomentWall", true, false).is_empty(), "")


func _check_off() -> void:
	KitMoment.tuning.on = false
	await _at(&"shelf", [])
	await _strike(12)
	_check("Off: nothing is filmed", run.moment.film == null and run.moment._sheets.is_empty(), "")
	await _ends()
	_check("Off: and nothing stands beside the end screen", menu._beside_it == null, "")
	KitMoment.tuning.on = true


# --- a run at a station ----------------------------------------------------------

func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	for one in tuning.stations:
		out.append(one.id)
	return out


func _at(id: StringName, held: Array[StringName], only_try: bool = false) -> void:
	meta.stations_held.assign(held)
	var station: KitStation = load(STATIONS % id)
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	menu = run.get_node(^"KitMenu")
	Cycle.director().next_seed = 139
	await process_frame
	menu._shut()
	run.story.begin(station, only_try)
	await _ticks(4)
	_quiet(taln.home)


func _strike(many: int) -> void:
	await _seconds(1.7)
	run.landed_hard.emit(taln.global_position, 20.0, many)
	await _seconds(1.0)


func _ends() -> void:
	run._end(Cycle.Outcome.HELD)
	for i in 720:
		await physics_frame
		if menu.asks == &"end":
			break
	await process_frame


func _view() -> KitMomentView:
	var all: Array[Node] = menu.find_children("*", "KitMomentView", true, false)
	return all[0] as KitMomentView if not all.is_empty() else null


func _texts(under: Node) -> String:
	if under == null:
		return ""
	var out: Array[String] = []
	for label: Label in under.find_children("*", "Label", true, false):
		out.append(label.text)
	return " | ".join(out)
