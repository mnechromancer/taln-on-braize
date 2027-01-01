class_name KitCampaignScreens
extends RefCounted
## The first screen with its three ways to play, and the campaign's own (P2-176, spec
## v2.87): the map of its chapters and what each of them is. They stand in KitMenu's
## column with KitMenu's rows. A kit's tree is KitTreeScreen's, the Desolation run
## KitCycleScreens', the Final Desolation KitFinalScreens'.

const WIDE := 900.0
const MODE_HIGH := 236.0
const ABOUT_HIGH := 118.0
const TWICE_WIDE := 290.0

var menu: KitMenu
var tree: KitTreeScreen

var _about: VBoxContainer
## Which chapter that is, and where the row for twice as many is.
var _told: StringName = &""
var _twice_row: int = 0


func _init(of: KitMenu) -> void:
	menu = of
	tree = KitTreeScreen.new(of)


# --- the first one ------------------------------------------------------------------

func start() -> void:
	menu._open(&"start", KitText.START_TITLE, KitText.DAMAGED.get(Meta.state().damaged, KitText.START_LINE))
	menu._beside()
	menu._half = floorf((WIDE - KitMenu.APART * 2.0) / 3.0)
	var far: int = KitTree.chapters().filter(CampaignMap.is_done).size()
	_mode(KitText.CAMPAIGN, KitText.CAMPAIGN_LINE, "" if KitTree.points_all() == 0 else KitText.counted(KitText.CAMPAIGN_FAR % [far, KitTree.chapters().size(), KitTree.points_all()]),
			&"campaign", MenuLook.HONOR, ask)
	var now: KitCycle.State = KitCycle.kept()
	if now and now.is_finished():
		now = null
	var best: int = Meta.state().cycle_best
	# One that waits says so, and not once more what a run is: all of it would go past the edge.
	_mode(KitText.RUN_ROW, KitCycleScreens.waits(now) if now else KitText.RUN_LINE,
			KitText.CYCLE_ON % KitCycleScreens.where(now) if now else KitText.CYCLE_BEST % KitCycleScreens.thousands(best) if best > 0 else "",
			&"people", KitLook.PALETTE.color(&"day_low"), menu.cycle.ask)
	menu.final.mode_card(self)
	menu._half = floorf((WIDE - KitMenu.APART * 3.0) / 4.0)
	menu._beside()
	menu._row(KitText.FREE_ROW, "", MenuLook.TEXT, menu.ask_free, &"map")
	menu._row(KitText.PRACTICE_ROW, "", MenuLook.TEXT, menu.ask_practice, &"they")
	menu._row(UiText.SETTINGS_TITLE, "", MenuLook.TEXT, menu._settings, &"settings")
	menu._row(KitText.QUIT, "", MenuLook.DIM, func() -> void: menu.get_tree().quit(), &"quit")
	menu._rows[0].grab_focus()


## One of the three: its picture over its name, what it is, and how far he has come in it.
func _mode(text: String, line: String, far: String, icon: StringName, color: Color, answer: Callable, shut: bool = false) -> void:
	var size := Vector2(menu._half, MODE_HIGH)
	var made: Button = MenuLook.button("", size.x)
	made.custom_minimum_size = size
	for state: StringName in [&"normal", &"pressed", &"disabled", &"hover"]:
		var style: StyleBoxFlat = MenuLook._flat(MenuLook.ROW_UNDER_MOUSE if state == &"hover" else MenuLook.ROW, 0.0)
		style.border_color = color if not shut else MenuLook.WAITS
		style.border_width_top = 3
		made.add_theme_stylebox_override(state, style)
	var all := VBoxContainer.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_theme_constant_override(&"separation", 6)
	made.add_child(all)
	all.position = Vector2(14.0, 16.0)
	all.custom_minimum_size = Vector2(size.x - 28.0, size.y - 28.0)
	var picture: KitIcon = KitIcons.image(icon, 4)
	picture.modulate = Color.WHITE if not shut else Color(0.4, 0.4, 0.4)
	all.add_child(picture)
	var called: Label = MenuLook.title(text, 2, color if not shut else MenuLook.DIM)
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(called)
	var about: Label = _wrapped(line, MenuLook.LINE_SIZE, MenuLook.TEXT, size.x - 28.0)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(about)
	var so_far: Label = _wrapped(far, MenuLook.LINE_SIZE, MenuLook.HONOR, size.x - 28.0)
	so_far.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	so_far.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	so_far.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(so_far)
	menu._add_row(made, answer)
	made.disabled = shut


static func _wrapped(text: String, size: int, color: Color, wide: float) -> Label:
	var made: Label = MenuLook.label(text, size, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size.x = wide
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


# --- the campaign --------------------------------------------------------------------

func ask(on: StringName = &"") -> void:
	var run: KitRun = menu.run
	var story: KitStory = run.story
	menu._open(&"story", KitText.CAMPAIGN, "")
	if run.music.remembered().slice(0, KitText.STATIONS.size()).has(true):
		menu._stones(true)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 26)
	if KitTree.points_all() == 0:
		facts.add_child(MenuLook.label(KitText.CAMPAIGN_FIRST, 16, MenuLook.TEXT))
	else:
		facts.add_child(MenuLook.fact(&"points", KitText.counted(KitText.TREE_IN % KitTree.points_all()), MenuLook.HONOR))
		if Meta.state().station_marks > 0:
			facts.add_child(MenuLook.fact(&"tally", KitText.marks(Meta.state().station_marks)))
		if Meta.state().pot_stones > 0:
			facts.add_child(MenuLook.fact(&"bet", KitText.stones(Meta.state().pot_stones)))
	# How many of them come stands over the whole map, at the right.
	var over := HBoxContainer.new()
	over.add_child(facts)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu._column.add_child(over)
	var map := CampaignMap.new(story, WIDE)
	menu._column.add_child(map)
	var first: int = 0
	for id in KitTree.chapters():
		var index: int = menu._rows.size()
		var square: Button = map.squares[id]
		square.pressed.connect(func() -> void: menu.press(index))
		menu._rows.append(square)
		menu._answers.append(_go.bind(id))
		square.disabled = not CampaignMap.is_open(story, id)
		for looks: Signal in [square.focus_entered, square.mouse_entered]:
			looks.connect(_tell.bind(id))
		if id == on or (on == &"" and first == 0 and not square.disabled and not CampaignMap.is_done(id)):
			first = index
	# Nobody is asked before his first station.
	if KitTree.tuning.twice > 1.0 and not Meta.state().stations_held.is_empty():
		var twice: bool = Meta.state().twice
		_twice_row = menu._rows.size()
		menu._into = over
		menu._half = TWICE_WIDE
		menu._row(KitText.TWICE_ROW[int(twice)], "", KitLook.foe_light() if twice else MenuLook.TEXT, _turn_twice, &"they")
		for looks: Signal in [menu._rows[-1].focus_entered, menu._rows[-1].mouse_entered]:
			looks.connect(_tell_twice)
	_about = VBoxContainer.new()
	_about.add_theme_constant_override(&"separation", 4)
	_about.custom_minimum_size = Vector2(WIDE, ABOUT_HIGH)
	menu._column.add_child(_about)
	menu._talk_beside([])
	menu._beside()
	menu._half = floorf((WIDE - KitMenu.APART * 2.0) / 3.0)
	var left: int = KitTree.points_left()
	menu._row(KitText.counted(KitText.TREE_ROW % left) if left > 0 else KitText.TREE_ROW_NONE, "", MenuLook.HONOR if left > 0 else MenuLook.TEXT, tree.open.bind(ask), &"tree")
	menu._row(KitText.CAMPAIGN_MORE, "", MenuLook.TEXT, ask_more, &"said")
	menu._row(KitText.BACK, "", MenuLook.DIM, menu._go_back, &"back")
	# Points he hasn't spent come first: he goes there with what he has earned.
	menu._rows[first].grab_focus()
	_tell(KitTree.chapters()[first])


## Twice as many of them, or as many as usual again. He stays on that row, and on the
## chapter he was looking at.
func _turn_twice() -> void:
	var at: StringName = _told
	Meta.state().set_twice(not Meta.state().twice)
	ask(at)
	menu._rows[_twice_row].grab_focus()


func _tell_twice() -> void:
	if not _clear_about():
		return
	_about.add_child(MenuLook.title(KitText.TWICE_TITLE, 2, KitLook.foe_light()))
	_about.add_child(_wrapped(KitText.TWICE_LINE, 16, MenuLook.SAID, WIDE))


## False before the screen has the room for it.
func _clear_about() -> bool:
	if _about == null or not is_instance_valid(_about):
		return false
	for old in _about.get_children():
		_about.remove_child(old)
		old.queue_free()
	return true


## What he sees about a chapter while he is on it.
func _tell(id: StringName) -> void:
	if not _clear_about():
		return
	_told = id
	var story: KitStory = menu.run.story
	var words: Dictionary = KitText.station(id)
	var open: bool = CampaignMap.is_open(story, id)
	var station: KitStation = story.tuning.station(id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 18)
	head.add_child(MenuLook.title(words.name, 2, MenuLook.HONOR if open else MenuLook.DIM))
	_about.add_child(head)
	if not open:
		var after: Array[StringName] = CampaignMap.roshar_after(id) if KitChapter.is_roshar(id) else station.after
		_about.add_child(MenuLook.label(KitText.CHAPTER_SHUT % KitText.CHAPTER_AND.join(after.map(func(one: StringName) -> String: return KitText.STATIONS[one].name)), 16, MenuLook.DIM))
		return
	if station.kit != &"" and not story.kits_held().has(station.kit):
		head.add_child(MenuLook.fact(station.kit, KitText.CHAPTER_KIT % KitText.NAMES[station.kit], menu.run.kit(station.kit).color()))
	elif CampaignMap.is_done(id):
		head.add_child(MenuLook.fact(&"held", KitText.CHAPTER_BEEN, MenuLook.DIM))
	_about.add_child(_wrapped(words.rule, 16, MenuLook.SAID, WIDE))
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	var bits: int = KitTree.bits_of(id)
	line.add_child(MenuLook.label(KitText.CHAPTER_HERE, 16, MenuLook.DIM))
	for bit in KitTree.bits_in(id):
		var has: bool = bits & bit > 0
		# The one he has just set it for stands out.
		var now: bool = bit == KitTree.Point.TWICE and Meta.state().twice
		line.add_child(MenuLook.fact(&"held" if has else &"points", KitText.CHAPTER_POINTS[bit], MenuLook.DIM if has else KitLook.foe_light() if now else MenuLook.TEXT))
	_about.add_child(line)
	var best: float = Meta.state().past_best.get(id, 0.0)
	if best > 0.0:
		_about.add_child(MenuLook.label(KitText.PAST_SO_FAR % KitText.past_best(id, best), 15, MenuLook.DIM))


## There, or back there with one thing less, where he has Held it.
func _go(id: StringName) -> void:
	var story: KitStory = menu.run.story
	var station: KitStation = story.tuning.station(id)
	if not KitChapter.is_roshar(id) and story.is_held(id) and not story.things_for(station).is_empty() and story.tuning.again_on:
		menu.ask_also(station)
		return
	menu._go_to_station(station)


## Everything about it that is no way on.
func ask_more() -> void:
	var run: KitRun = menu.run
	var story: KitStory = run.story
	menu._open(&"more", KitText.CAMPAIGN_MORE, "")
	menu._memories()
	menu._talk_beside(menu._piece_between())
	if story.has_been_everywhere() and KitMarch.TUNING.on:
		menu._row(KitText.MARCH_ROW, KitText.MARCH_LINE, MenuLook.HONOR, menu.ask_march, &"march")
	if run.pause_menu.said.has_any():
		menu._row(KitText.SAID_TITLE, "", MenuLook.TEXT, menu._said, &"said")
	var all: Array[KitStation] = story.tuning.stations + story.tuning.past
	if KitMenu.has_moments(all):
		menu._row(KitText.MOMENTS, "", MenuLook.TEXT, menu.ask_moments.bind(all, KitMenu.WALL_WIDE, ask_more), &"moments")
	if story.tuning.try_on:
		menu._row(KitText.TRY_ROW, "", MenuLook.DIM, menu.ask_try, &"story")
	if KitTree.points_all() > 0:
		menu._row(KitText.STORY_AGAIN, KitText.STORY_AGAIN_ROW, MenuLook.DIM, menu.ask_over, &"again")
	menu._row(KitText.BACK, "", MenuLook.DIM, ask, &"back")
	menu._rows[0].grab_focus()


## Which three did most, with its title (KitWorth).
func did(title: String, worth: Dictionary[StringName, int]) -> void:
	var all: Array[Array] = KitWorth.facts(worth, menu.run)
	if all.is_empty():
		return
	menu._column.add_child(MenuLook.label(title, 15, MenuLook.DIM))
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 26)
	menu._column.add_child(line)
	for one in all:
		line.add_child(MenuLook.fact(one[0], one[1], one[2]))


## A card with one node of a kit's tree on it, or a whole new kit: "kit.node". foot: what
## stands under it instead of the kit's name.
func node_card(which: int, id: StringName, size: Vector2, foot: String, answer: Callable) -> void:
	var kit: StringName = StringName(String(id).get_slice(".", 0))
	var node: StringName = StringName(String(id).get_slice(".", 1))
	var color: Color = KitPair.color_of(id, menu.run)
	if KitPair.is_one(id):
		var pair: Array = KitText.PAIRS[id]
		menu._add_row(MenuLook.card(pair[0], which + 1, size, id, KitText.with_buttons(pair[1]), KitPair.kits_text(id), KitPair.OF[id][0], color), answer)
	elif node == KitRogue.NEW:
		menu._add_row(MenuLook.card(KitText.NAMES[kit], which + 1, size, kit, KitText.RUN_FIRST % [KitText.KIT_LINES[kit], KitText.of(kit, KitTree.ROWS[kit][0][0])[0]], KitText.RUN_NEW_KIT, kit, color), answer)
	else:
		var words: Array = KitTree.words(kit, node)
		menu._add_row(MenuLook.card(words[0], which + 1, size, KitTree.icon(kit, node), KitText.with_buttons(words[1]), foot if foot != "" else KitText.NAMES[kit], kit, color), answer)
	if node == KitRogue.NEW or KitRogue.is_rare(id):
		for state: StringName in [&"normal", &"hover"]:
			var style: StyleBoxFlat = menu._rows[-1].get_theme_stylebox(state).duplicate()
			style.border_color = KitLook.elite_gold()
			style.border_width_top = 3
			menu._rows[-1].add_theme_stylebox_override(state, style)
