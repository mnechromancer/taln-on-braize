class_name KitMenu
extends CanvasLayer
## The times the four-kit run stops to ask (P2-41, spec v1.54): which kit at the
## start, which one next, and how it went; and which new thing, where he asks
## for them himself (P2-43, spec v1.57); and his story's stations (P2-51, spec
## v1.66). A click, a number, or the arrows and Enter; the game stands still
## meanwhile. Every row has its icon (P2-55, spec v1.70).

const WIDTH := 540.0
## A row where there are two beside each other.
const MAP_WIDTH := 400.0
## The screens on which the music is what he remembers.
const HIS: Array[StringName] = [&"more", &"moments", &"story", &"again", &"also", &"over", &"memory", &"return"]
const SHADE := 0.55
## Presses don't count for this long, so a held button picks nothing.
const HOLD := 0.35
const WAITING := 0.3
## No numbers on these, so no keys either: on the last one he was in a fight a moment ago.
const NO_KEYS: Array[StringName] = [&"tree", &"campaign", &"break"]
## How wide the start screen is and the one with the maps, and how high a tile
## with a kit's icon and one with a map's plan.
const TILES_WIDTH := 690.0
const KIT_HIGH := 104.0
## Settings and Quit, beside the map's row.
const LAST_WIDE := 190.0
const MAP_HIGH := 156.0
## So many lines of a memory beside its row.
const TOLD_MOST := 8
## A card with something he can give up.
const CARD_HIGH := 154.0
const MAPS_BESIDE := 5
## Those he can practise on, and how much room the two lines about one have.
const PRACTICE_BESIDE := 4
## How much lower a picture stands where a few letters are in the corner over it.
const UNDER_NOTE: float = 6.0
const PRACTICE_LINES := 66.0
## The most room a plan has in its tile.
const PLAN := Vector2(84.0, 108.0)
## Frames of the map before the start screen stops the game.
const SHOWN_FIRST := 3
## And it waits for the ground no longer than so many ticks.
const GROUND_MOST := 30
## On the start screen the kits come after the story's row and Roshar's.
const FIRST_KIT := 2
## And on Roshar's screen the five come after the cycle's row.
const FIRST_PAST := 1
const PAST_BESIDE := 3
const PAST_HIGH := 104.0
## Room for what each of them is and his best of it.
const PAST_ABOUT := 92.0
## What they go for on a map, by KitMapLayout.goal.
const GOAL_ICONS: Array[StringName] = [&"well", &"town", &"ferry", &"auntie", &"lake"]
## A line for a best of his that he has beaten (KitNoticed).
const BEST_ICONS: Dictionary[StringName, StringName] = {&"crowd": &"meteor", &"crush": &"earth.right", &"sick": &"burst"}
## How wide each film on the wall is: half of what it was taken at.
const WALL_WIDE := 240.0
## Those of Roshar have longer names, and there are only five.
const PAST_WIDE := 288.0
const WAY_WIDE := 208.0
## Between the film of his best moment and the edge of its plate.
const FILM_EDGE := 12.0
## Screens whose title stands twice as big: the name of the game, and the one question.
const BIG_TITLE: Array[StringName] = [&"start", &"break"]
## Screens whose last row goes back.
const GO_BACK: Array[StringName] = [&"tree", &"free", &"more", &"final", &"moments", &"story", &"map", &"past", &"try", &"again", &"also", &"over", &"march", &"march_over", &"march_try", &"practice", &"cycle", &"cycle_over"]
## Pixels between two rows.
const APART := 10
const TALK_APART := 2
## What they say beside a screen that has no room for it, at the right edge.
const BESIDE_WIDE := 480.0

## After which run a piece was told between runs, and that piece.
static var _told_at: int = 0
static var _told: Array = []

@export var run: KitRun

## &"start", &"practice", &"story", &"again", &"also", &"over", &"try", &"past", &"map", &"next", &"offer",
## &"knack", &"end", &"memory", &"return", &"march", &"march_over", &"march_try", &"without", or empty while it is shut.
var asks: StringName = &""
## The two ways he picks from, row by row, while it asks for that.
var knacks: Array[StringName] = []

## The screens of the cycle of Desolations.
var cycle: KitCycleScreens
## The three ways to play, and the campaign with its trees (P2-176).
var campaign: KitCampaignScreens
## The Final Desolation.
var final: KitFinalScreens

var _column: VBoxContainer
var _cover: ColorRect
## What they say beside the column, or null.
var _beside_it: MarginContainer
## Where the next row goes.
var _into: Container
## How wide a row there is.
var _half: float = MAP_WIDTH
## What the tile he is on is about, under all of them. null where there are none.
var _about: Label
## What a run he begins now is like, over the kits.
var _long: Label
## The kit he goes again with in free play, and whether with everything; for the next scene.
static var _same: Array = []
var _rows: Array[Button] = []
var _answers: Array[Callable] = []
var _held: float = 0.0


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_column = MenuLook.panel(self, SHADE)
	_cover = MenuLook.cover_of(_column)
	_cover.visible = false
	cycle = KitCycleScreens.new(self)
	campaign = KitCampaignScreens.new(self)
	final = KitFinalScreens.new(self)


## Once the run has everything it asks about.
func set_up() -> void:
	run.progress.pick_due.connect(ask_next)
	run.progress.offer_due.connect(ask_offer)
	run.progress.knack_due.connect(ask_knack)
	run.progress.point_due.connect(ask_tree)
	run.ended.connect(_on_ended)
	ask_start.call_deferred()


func _process(delta: float) -> void:
	if asks != &"":
		_held -= KitClock.real_delta(delta)


func _open(what: StringName, title: String, line: String) -> void:
	asks = what
	_held = HOLD
	run.music.is_his = what in HIS
	run.music.suppose()
	UiSounds.hush()
	for old: Node in _column.get_children():
		_column.remove_child(old)
		old.queue_free()
	_clear_beside()
	_column.add_theme_constant_override(&"separation", APART)
	_rows.clear()
	_answers.clear()
	_into = _column
	_about = null
	_column.add_child(MenuLook.title(title, 4 if what in BIG_TITLE else 2, MenuLook.HONOR))
	if not line.is_empty():
		_column.add_child(MenuLook.label(line, 16, MenuLook.TEXT))
	_cover.visible = true
	var days: bool = run.cycle != null and run.cycle.days != null
	_stand(days or (run.landmark() != null and run.camera().lifted_share >= 1.0 and not run.story.is_quiet()))
	# In the days before they come people go about behind it (KitDays).
	get_tree().paused = not days
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## At the left edge, with nothing over the picture, where the camera shows what
## stands behind the map beside it (KitLandView). Anywhere else in the middle.
func _stand(at_side: bool) -> void:
	_cover.color.a = 0.0 if at_side else SHADE
	(_column.get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if at_side else Control.SIZE_SHRINK_CENTER


func _row(text: String, line: String, color: Color, answer: Callable, icon: StringName) -> void:
	var button: Button = MenuLook.button(_numbered(_rows.size() + 1, text), WIDTH if _into == _column else _half, icon, line)
	button.add_theme_color_override(&"font_color", color)
	_add_row(button, answer)


## Only the first nine have a key.
static func _numbered(number: int, text: String) -> String:
	return "%d   %s" % [number, text] if number <= 9 else text


func _add_row(button: Button, answer: Callable) -> void:
	var index: int = _rows.size()
	button.pressed.connect(func() -> void: press(index))
	_into.add_child(button)
	_rows.append(button)
	_answers.append(answer)


## Rows from here on stand two and two, each this wide.
func _two_columns(wide: float) -> void:
	var two := GridContainer.new()
	two.columns = 2
	two.add_theme_constant_override(&"h_separation", APART)
	two.add_theme_constant_override(&"v_separation", APART)
	_column.add_child(two)
	_into = two
	_half = wide


## All of the rows from here on in one line; _half says how wide each is.
func _beside() -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", APART)
	_column.add_child(line)
	_into = line


## Tiles from here on, so many beside each other, and under them a line about
## the one he is on.
func _tiles(beside: int) -> void:
	var grid := GridContainer.new()
	grid.columns = beside
	grid.add_theme_constant_override(&"h_separation", APART)
	grid.add_theme_constant_override(&"v_separation", APART)
	_column.add_child(grid)
	_into = grid
	_half = floorf((TILES_WIDTH - APART * (beside - 1)) / beside)
	_about = MenuLook.label("", 16, MenuLook.TEXT)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(_about)


func _tile(text: String, line: String, color: Color, answer: Callable, picture: Control, high: float) -> void:
	# No key picks one after the ninth.
	var number: int = _rows.size() + 1 if _rows.size() < 9 else 0
	var button: Button = MenuLook.tile(text, number, Vector2(_half, high), picture)
	button.add_theme_color_override(&"font_color", color)
	var index: int = _rows.size()
	var about: Label = _about
	button.pressed.connect(func() -> void: press(index))
	button.focus_entered.connect(func() -> void: about.text = line)
	button.mouse_entered.connect(func() -> void: about.text = line)
	_into.add_child(button)
	_rows.append(button)
	_answers.append(answer)


## Answers with a row, as a click on it does.
func press(index: int) -> void:
	if asks == &"" or _held > 0.0 or index < 0 or index >= _answers.size() or _rows[index].disabled:
		return
	var answer: Callable = _answers[index]
	UiSounds.press(_rows[index])
	# These lie over this screen, and it is there again after them.
	if answer != _settings and answer != _said and answer != _how_long:
		_shut()
	answer.call()


func _shut() -> void:
	run.music.is_his = false
	run.music.suppose()
	asks = &""
	_cover.visible = false
	get_tree().paused = false
	# The next screen may be there at once, and then the cursor stays where it is.
	_take_mouse.call_deferred()


func _take_mouse() -> void:
	if asks == &"" and is_inside_tree() and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Nothing on this screen counts for so long, and it shows that.
func wait_for_him(seconds: float) -> void:
	_held = seconds
	for row in _rows:
		row.modulate.a = WAITING
		create_tween().tween_property(row, "modulate:a", 1.0, 0.25).set_delay(seconds - 0.25)


func ask_start() -> void:
	if run.landmark():
		KitLandView.show_title(run, run.landmark())
	else:
		run.camera().show_all()
	# The map gets drawn behind the menu before the game stands still.
	for i in SHOWN_FIRST:
		await get_tree().process_frame
	# And so is the ground measured, a fifth of a second of it: at a standstill it
	# would wait, and hold up his first steps instead.
	for i in GROUND_MOST:
		if run.has_ground():
			break
		await get_tree().physics_frame
	KitCurtain.lift()
	if run.hand or Cycle.director().station == run:
		return
	if KitPractice.chosen != &"":
		var id: StringName = KitPractice.chosen
		KitPractice.chosen = &""
		_practise(id)
		return
	if KitCycle.chosen:
		var one: KitCycle.State = KitCycle.chosen
		KitCycle.chosen = null
		if KitCycle.map_of(one) == run.layout.id:
			cycle.go_on(one)
			return
	if KitFinal.chosen:
		var last: KitFinal.State = KitFinal.chosen
		KitFinal.chosen = null
		if KitFinal.place(last).map == run.layout.id:
			final.begin(last)
			return
	if KitMarch.chosen:
		var way: KitMarch.State = KitMarch.chosen
		KitMarch.chosen = null
		if run.story.tuning.stations[way.at].map == run.layout.id:
			_begin_march(way)
			return
	if KitStory.chosen != &"":
		var station: KitStation = run.story.tuning.station(KitStory.chosen)
		var also: KitStation = run.story.tuning.station(KitStory.chosen_also)
		var only_try: bool = KitStory.chosen_to_try
		KitStory.chosen = &""
		KitStory.chosen_also = &""
		KitStory.chosen_to_try = false
		if station and station.map == run.layout.id:
			_begin_station(station, only_try, also)
			return
	if not _same.is_empty():
		var same: Array = _same
		_same = []
		_begin(same[0], same[1])
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	KitPractice.back_to = &""
	if KitTree.tuning.on:
		campaign.start()
		if KitTreeScreen.comes_back:
			KitTreeScreen.comes_back = false
			campaign.tree.open(campaign.ask)
		return
	_open(&"start", KitText.START_TITLE, KitText.DAMAGED.get(Meta.state().damaged, KitText.START_LINE))
	_two_columns((TILES_WIDTH - APART) * 0.5)
	var stations: Array[KitStation] = run.story.tuning.stations
	var held: int = stations.filter(func(one: KitStation) -> bool: return run.story.is_held(one.id)).size()
	_row(KitText.STORY, KitText.STORY_LINE if held == 0 else KitText.STORY_LINE_HELD % [held, stations.size()], MenuLook.HONOR, ask_story, &"story")
	if run.story.tuning.past_on:
		var now: KitCycle.State = KitCycle.kept() if KitCycle.TUNING.on else null
		if now:
			_row(KitText.PAST_ROW, "%s: %s\n%s" % [KitText.CYCLE_ROW, KitCycleScreens.where(now), KitCycleScreens.waits(now)], KitLook.elite_gold(), ask_past, &"roshar")
		else:
			_row(KitText.PAST_ROW, KitText.PAST_LINE, KitLook.PALETTE.color(&"day_low"), ask_past, &"roshar")
	_column.add_child(MenuLook.label(KitText.FREE_TITLE, 20, MenuLook.HONOR))
	_free_rows()
	var last: int = 2 + int(KitPractice.tuning.on)
	_half = floorf((TILES_WIDTH - APART * (last - 1)) / last)
	_beside()
	if KitPractice.tuning.on:
		_row(KitText.PRACTICE_ROW, "", MenuLook.TEXT, ask_practice, &"they")
	_row(UiText.SETTINGS_TITLE, "", MenuLook.TEXT, _settings, &"settings")
	_row(KitText.QUIT, "", MenuLook.DIM, func() -> void: get_tree().quit(), &"quit")
	_rows[0].grab_focus()


## One run on a map with the kit he picks, or with all four: a screen of its own beside the
## three ways to play.
func ask_free() -> void:
	_open(&"free", KitText.FREE_ROW, "")
	_free_rows()
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, ask_start, &"back")
	_rows[0].grab_focus()


## His kits, all four of them, the map and how long it goes on.
func _free_rows() -> void:
	_long = MenuLook.label(KitText.START_LINES[run.progress.kits_in_a_run()], 16, MenuLook.TEXT)
	_column.add_child(_long)
	var all: bool = run.layout.kits_most == 0
	_tiles(run.kits.size() + int(all))
	for kit in run.kits:
		_tile(KitText.NAMES[kit.id], KitText.KIT_LINES[kit.id], kit.color(), _begin.bind(kit.id, false), KitIcons.image(kit.id, 3), KIT_HIGH)
	if all:
		_tile(KitText.ALL_NAME, KitText.ALL_LINE, MenuLook.HONOR, _begin.bind(&"meteor", true), KitIcons.image(&"all_four", 3), KIT_HIGH)
	# Those two are about the run he picks above, the ones under them aren't.
	_two_columns((TILES_WIDTH - APART) * 0.5)
	_row(KitText.MAP_ROW % KitText.MAPS[run.layout.id][0], "", MenuLook.TEXT, ask_map, &"map")
	if KitOnward.tuning.on:
		_row("", "", MenuLook.TEXT, _how_long, &"thunderclast")
		_say_how_long()


## His kits and what he can put into them: in the middle of a run, when he has a point for
## them or wants to look.
func ask_tree() -> void:
	campaign.tree.open(func() -> void: pass)


## Whom he practises on: from the start screen, or in the middle of it from the pause.
func ask_practice() -> void:
	var all: bool = run.story.tuning.try_on
	_open(&"practice", KitText.PRACTICE_ROW, KitText.PRACTICE_LINE)
	_tiles(PRACTICE_BESIDE)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(TILES_WIDTH, PRACTICE_LINES)
	var here: int = 0
	for id in KitPractice.ALL:
		if id == run.practice.what:
			here = _rows.size()
		var met: bool = KitPractice.is_met(id, all)
		var best: float = Meta.state().practice_best.get(id, 0.0)
		_tile(KitText.practice_name(id) if met else "?", KitText.practice_line(id, best) if met else KitText.PRACTICE_NOT_MET,
				MenuLook.TEXT, _practise.bind(id), KitIcons.image(KitPractice.icon(id), 3), KIT_HIGH)
		var many: int = Meta.state().downed.get(id, 0)
		if many > 0 and met:
			_note(_rows[-1], KitText.PRACTICE_DOWN % many)
		_rows[-1].disabled = not met
		var picture: Control = _rows[-1].get_meta(&"picture")
		picture.modulate = Color.WHITE if met else Color(0.0, 0.0, 0.0, 0.6)
		picture.position.y += UNDER_NOTE
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, _back_from_practice, &"back")
	_rows[here].grab_focus()


## A few letters in a tile's upper right corner.
func _note(tile: Button, text: String) -> void:
	var note: Label = MenuLook.label(text, MenuLook.LINE_SIZE, MenuLook.DIM)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wide: float = note.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.LINE_SIZE).x
	note.position = Vector2(roundf(tile.custom_minimum_size.x - wide - 8.0), 4.0)
	tile.add_child(note)


## In the middle of it, back is to whom he had there.
func _back_from_practice() -> void:
	if not run.practice.on:
		ask_start()


func _practise(id: StringName) -> void:
	var map: StringName = KitPractice.map_for(id, run.layout, maps())
	if map == run.layout.id:
		run.practice.begin(id)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	KitPractice.chosen = id
	Cycle.director().scene_override = KitMapLayout.scene_of(map)
	_start_over()


## Straight from a Well that closed to whoever did it. The pause there has the way back.
func _practise_after(id: StringName) -> void:
	KitPractice.chosen = id
	KitPractice.back_to = run.story.station.id if run.story.is_on() else &""
	KitPractice.back_also = run.story.also.id if run.story.also else &""
	KitPractice.back_to_try = run.story.is_trying
	Cycle.director().scene_override = KitMapLayout.scene_of(KitPractice.map_for(id, run.layout, maps()))
	_start_over()


## From there to the station he came from, as he played it.
func back_to_station() -> void:
	var stations: KitStoryTuning = run.story.tuning
	_load_station(stations.station(KitPractice.back_to), KitPractice.back_to_try, stations.station(KitPractice.back_also))


## One Thunderclast, or on until the Well closes (P2-144). It stays as he sets it.
func _how_long() -> void:
	Meta.state().set_goes_on(not Meta.state().goes_on)
	_say_how_long()


## The row says how it is now, the line over the kits what that means.
func _say_how_long() -> void:
	var on: bool = Meta.state().goes_on
	var index: int = _answers.find(_how_long)
	_rows[index].text = _numbered(index + 1, KitText.LONG_ROW[int(on)])
	MenuLook.set_icon(_rows[index], &"well" if on else &"thunderclast")
	var best: String = KitText.longest(Meta.state().longest.get(run.layout.id, {}))
	_long.text = KitText.START_LINES[run.progress.kits_in_a_run()] if not on else KitText.LONG_LINE + ("" if best.is_empty() else "\n" + best)


func _settings() -> void:
	_page(run.pause_menu.settings, _rows[_answers.find(_settings)])


func _said() -> void:
	_page(run.pause_menu.said, _rows[_answers.find(_said)])


## The pause's own page, over this one. What he picks here goes on from there.
func _page(page: SettingsPage, from: Button) -> void:
	page.open()
	page.closed.connect(func() -> void:
		if is_instance_valid(from) and from.is_inside_tree():
			from.grab_focus(), CONNECT_ONE_SHOT)


## Which station of his story, of those that are open.
func ask_story() -> void:
	if KitTree.tuning.on:
		campaign.ask()
		return
	var story: KitStory = run.story
	var open: Array[KitStation] = story.open_stations()
	_open(&"story", KitText.STORY, "")
	# Somebody new has neither a note nor a mark yet, and can't know what they are.
	if run.music.remembered().slice(0, KitText.STATIONS.size()).has(true):
		_stones(true)
	if Meta.state().station_marks > 0:
		_column.add_child(MenuLook.fact(&"tally", KitText.marks(Meta.state().station_marks)))
		if Meta.state().pot_stones > 0:
			_column.add_child(MenuLook.fact(&"bet", KitText.stones(Meta.state().pot_stones)))
	else:
		_column.add_child(MenuLook.label(KitText.STORY_FIRST, 16, MenuLook.TEXT))
	var path := StoryPath.new(story, WIDTH)
	_column.add_child(path)
	_memories()
	_ways()
	_talk_beside(_piece_between())
	var back: bool = can_go_back()
	if open.is_empty() and not back:
		_column.add_child(MenuLook.label(KitText.STORY_ALL, 16, MenuLook.TEXT))
	if open.is_empty() and KitMarch.TUNING.on:
		_row(KitText.MARCH_ROW, KitText.MARCH_LINE, MenuLook.HONOR, ask_march, &"march")
	for station in open:
		var words: Dictionary = KitText.station(station.id)
		_row(words.name, "%s\n%s" % [words.kit, words.rule], station_color(station), _go_to_station.bind(station), words.icon)
		if station.kit != &"":
			MenuLook.tag(_rows[-1], KitText.NAMES[station.kit], KitIcons.image(station.kit, 1), station_color(station))
		path.follow(_rows[-1], station.id)
	if back and open.is_empty() and not KitMarch.TUNING.on:
		_row(KitText.AGAIN_ROW, KitText.AGAIN_LINE, MenuLook.TEXT, ask_again, &"tally")
	var films: bool = has_moments(story.tuning.stations)
	if back or open.is_empty() or story.tuning.try_on or films or run.pause_menu.said.has_any():
		_two_columns((WIDTH - APART) * 0.5)
	if open.is_empty():
		_row(KitText.STORY_AGAIN, KitText.STORY_AGAIN_ROW, MenuLook.DIM, ask_over, &"again")
	if back and (KitMarch.TUNING.on or not open.is_empty()):
		_row(KitText.AGAIN_ROW, "", MenuLook.TEXT, ask_again, &"tally")
	if story.tuning.try_on:
		_row(KitText.TRY_ROW, "", MenuLook.DIM, ask_try, &"story")
	if run.pause_menu.said.has_any():
		_row(KitText.SAID_TITLE, "", MenuLook.TEXT, _said, &"said")
	if films:
		_row(KitText.MOMENTS, "", MenuLook.TEXT, ask_moments.bind(story.tuning.stations, WALL_WIDE, ask_story), &"moments")
	_row(KitText.BACK, "", MenuLook.DIM, _go_back, &"back")
	_rows[0].grab_focus()


## The best moment of each of these, on one wall. from: the screen it goes back to.
func ask_moments(of: Array[KitStation], wide: float, from: Callable) -> void:
	_open(&"moments", KitText.MOMENTS, "")
	_column.add_child(KitMomentWall.new(_places_of(of), 3 if of.size() <= 9 else 5, wide, true))
	_row(KitText.BACK, "", MenuLook.DIM, from, &"back")
	_rows[0].grab_focus()


func _places_of(of: Array[KitStation], on_the_way: bool = false) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in of.size():
		var words: Dictionary = KitText.station(of[i].id)
		all.append({"id": KitMoment.way_name(i) if on_the_way else of[i].id, "name": KitText.STATIONS_SHORT.get(of[i].id, words.name), "icon": words.icon})
	return all


## What a film shows.
static func words_for(kind: StringName, many: int, uncounted: bool) -> String:
	if kind == KitMoment.FORT:
		return KitText.MOMENT_FORT
	return KitText.MOMENT_UNCOUNTED[kind] if uncounted else KitText.END_MOST[kind] % many


## Whether there is a film of one of these.
static func has_moments(of: Array[KitStation]) -> bool:
	return of.any(func(one: KitStation) -> bool: return Meta.state().moments.has(one.id))


## All of it from the beginning? What he has goes with it, so it asks.
func ask_over() -> void:
	_open(&"over", KitText.STORY_AGAIN, KitText.STORY_AGAIN_LINE)
	_row(KitText.STORY_AGAIN, "", MenuLook.TEXT, func() -> void:
		Meta.state().begin_story_again()
		ask_story(), &"again")
	_row(KitText.STORY_KEEP, "", MenuLook.HONOR, ask_story, &"hand")
	# Kept is what a hasty press does, and Escape.
	_rows[-1].grab_focus()


## The ten notes of the music as stones: at the right of the title, or under it.
func _stones(beside: bool) -> void:
	var stones := MemoryStones.new(run.music)
	var words: Label = MenuLook.label(KitText.STONES, 14, MenuLook.DIM)
	stones.add_child(words)
	if not beside:
		stones.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_column.add_child(stones)
		words.position = Vector2(stones.custom_minimum_size.x + 12.0, stones.custom_minimum_size.y - words.get_combined_minimum_size().y)
		return
	_column.get_child(0).add_child(stones)
	stones.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	# Over them there: a row of its own would push the way down.
	words.position = Vector2(stones.custom_minimum_size.x - words.get_combined_minimum_size().x, -words.get_combined_minimum_size().y + 4.0)


## The music is as it would be while he looks at a row.
func _hear_with(id: StringName, knows: bool) -> void:
	_rows[-1].focus_entered.connect(run.music.suppose.bind(id, knows))


## His memories by name: what he has given up, and what came back.
func _memories() -> void:
	var parts: PackedStringArray = []
	for one: Array in [[KitText.GIVEN, Meta.state().forgotten()], [KitText.CAME_BACK, Meta.state().memories_back]]:
		if not (one[1] as Array).is_empty():
			parts.append(one[0] % ", ".join((one[1] as Array).map(func(id: StringName) -> String: return KitTalkText.TOPICS[id].memory)))
	if parts.is_empty():
		return
	var line: Label = MenuLook.label(".  ".join(parts), 16, MenuLook.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = WIDTH
	_column.add_child(line)


## Which way each kit does something at his stations.
func _ways() -> void:
	var knacks: Dictionary[StringName, StringName] = Meta.state().knacks
	if knacks.is_empty() or not KitKnack.tuning.on:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	row.add_child(MenuLook.label(KitText.YOUR_WAYS, 15, MenuLook.DIM))
	for kit in run.kits:
		if knacks.has(kit.id):
			row.add_child(MenuLook.fact(knacks[kit.id], KitText.KNACKS[knacks[kit.id]][0]))
	_column.add_child(row)


func can_go_back() -> bool:
	return run.story.tuning.again_on and not run.story.stations_again().is_empty()


## Which of the stations he has Held he goes back to (P2-76).
func ask_again() -> void:
	_open(&"again", KitText.AGAIN_TITLE, KitText.AGAIN_NOTE_PLAIN if Meta.state().forgotten().is_empty() else KitText.AGAIN_NOTE)
	var path := StoryPath.new(run.story, MAP_WIDTH * 2.0 + APART)
	_column.add_child(path)
	_two_columns(MAP_WIDTH)
	for station in run.story.stations_again():
		var words: Dictionary = KitText.station(station.id)
		var done: Array = Meta.state().stations_again.get(station.id, [])
		var called: String = words.name if done.is_empty() else KitText.AGAIN_DONE % [words.name, done.size(), run.story.things_for(station).size()]
		_row(called, KitText.TAKES[station.id], station_color(station), ask_also.bind(station), words.icon)
		path.follow(_rows[-1], station.id)
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, ask_story, &"back")
	_rows[0].grab_focus()


## And what he does without there, on top of what it takes from him anyway.
func ask_also(station: KitStation, only_try: bool = false) -> void:
	var words: Dictionary = KitText.station(station.id)
	_open(&"also", KitText.ALSO_TITLE % words.name, (words.rule if only_try else (KitText.ALSO_NOTE if Meta.state().forgotten().is_empty() else KitText.ALSO_NOTE_BACK) % words.rule + left_line(station.map)))
	_two_columns(MAP_WIDTH)
	var done: Array = Meta.state().stations_again.get(station.id, []) if not only_try else []
	var first: int = -1
	if only_try:
		_row(KitText.ALSO_NOTHING, KitText.ALSO_NOTHING_LINE, station_color(station), _go_to_station.bind(station, true), words.icon)
	elif KitTree.tuning.on and Meta.state().twice:
		# For the point he gets with twice as many of them (P2-184) he may have it as it was.
		var has: bool = KitTree.bits_of(station.id) & KitTree.Point.TWICE > 0
		_row(KitText.ALSO_NOTHING, KitText.ALSO_TWICE, MenuLook.DIM if has else KitLook.foe_light(), _go_to_station.bind(station), &"they")
		first = -1 if has else 0
	for also in run.story.things_for(station, only_try):
		var about: Array = KitText.ALSO[also.id]
		_row(KitText.ALSO_HELD % about[0] if done.has(also.id) else about[0], about[1], MenuLook.DIM if done.has(also.id) else MenuLook.TEXT,
				_go_to_station.bind(station, only_try, also), KitText.STATIONS[also.id].icon)
		if not only_try and first < 0 and not done.has(also.id):
			first = _rows.size() - 1
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, ask_try if only_try else ask_story if KitTree.tuning.on else ask_again, &"back")
	# On the first thing he hasn't done without yet.
	_rows[maxi(first, 0)].grab_focus()


## Any of the nine, for whoever tests the game.
func ask_try() -> void:
	_open(&"try", KitText.TRY_ROW, KitText.TRY_NOTE)
	_two_columns(MAP_WIDTH)
	for station in run.story.tuning.stations:
		var words: Dictionary = KitText.station(station.id)
		_row(words.name, words.rule, station_color(station),
				ask_also.bind(station, true) if run.story.tuning.again_on and not run.story.things_for(station, true).is_empty() else _go_to_station.bind(station, true), words.icon)
	if KitMarch.TUNING.on:
		_row(KitText.MARCH_ROW, KitText.MARCH_LINE, MenuLook.HONOR, ask_march_try, &"march")
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, ask_story, &"back")
	_rows[0].grab_focus()


# --- the whole way (P2-81) -------------------------------------------------------

func _called(place: int) -> String:
	return KitText.station(run.story.tuning.stations[place].id).name


## On with the way he is on, again from its last third, or a new one.
func ask_march() -> void:
	var meta: Meta = Meta.state()
	var now: KitMarch.State = KitMarch.kept()
	_open(&"march", KitText.MARCH_ROW, "")
	var about: Label = MenuLook.label(KitText.MARCH_ABOUT, 16, MenuLook.TEXT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = TILES_WIDTH
	_column.add_child(about)
	_column.add_child(MarchPath.new(now if now else KitMarch.State.new(), run.story.tuning, TILES_WIDTH))
	if meta.march_times > 0:
		var best: Array = [int(meta.march_best) / 60, int(meta.march_best) % 60]
		_column.add_child(MenuLook.fact(&"tally", KitText.MARCH_TIMES[mini(meta.march_times, 2)] % (best if meta.march_times == 1 else [meta.march_times] + best)))
	elif meta.march_far > 0:
		_column.add_child(MenuLook.fact(&"tally", KitText.MARCH_FAR % meta.march_far))
	_two_columns((TILES_WIDTH - APART) * 0.5)
	if now:
		_row(KitText.MARCH_ON % _called(now.at), KitText.MARCH_WELL % roundi(now.well * 100.0) if not now.without.has(&"count") else "", MenuLook.HONOR, _march_on.bind(now), KitText.station(run.story.tuning.stations[now.at].id).icon)
	_third_row(now)
	_row(KitText.MARCH_BEGIN % _called(0), "" if now == null else KitText.MARCH_OVER_LINE, MenuLook.HONOR if now == null else MenuLook.DIM,
			_go_to_march.bind(KitMarch.fresh(run.story.tuning)) if now == null else ask_march_over, KitText.station(run.story.tuning.stations[0].id).icon)
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, ask_story, &"back")
	_rows[0].grab_focus()


## Again from where he began the last third, unless he is there anyway.
func _third_row(now: KitMarch.State) -> void:
	var third: KitMarch.State = KitMarch.kept_third()
	if third and (now == null or now.at != third.at):
		_row(KitText.MARCH_ANEW % _called(third.at), KitText.MARCH_ANEW_LINE, MenuLook.TEXT, _go_to_march.bind(third), KitText.station(run.story.tuning.stations[third.at].id).icon)


## A new way ends the one he is on, so it asks.
func ask_march_over() -> void:
	_open(&"march_over", KitText.MARCH_BEGIN % _called(0), KitText.MARCH_OVER_LINE)
	_row(KitText.MARCH_BEGIN % _called(0), "", MenuLook.TEXT, func() -> void:
		Meta.state().keep_march({}, {})
		_go_to_march(KitMarch.fresh(run.story.tuning)), &"march")
	_row(KitText.BACK, "", MenuLook.HONOR, ask_march, &"back")
	_rows[-1].grab_focus()


## For whoever tests the game: from any of its thirds, or its last place.
func ask_march_try() -> void:
	_open(&"march_try", KitText.MARCH_ROW, KitText.TRY_NOTE)
	for place: int in [0, 3, 6, 8]:
		var one: KitStation = run.story.tuning.stations[place]
		_row(KitText.MARCH_TRY % _called(place), "", station_color(one), func() -> void:
			_go_to_march(KitMarch.fresh(run.story.tuning, place, true)), KitText.station(one.id).icon)
	_row(KitText.BACK, "", MenuLook.DIM, ask_try, &"back")
	_rows[0].grab_focus()


func _march_on(way: KitMarch.State) -> void:
	if way.offer.is_empty():
		_go_to_march(way)
	else:
		ask_without(way, false)


## One place is behind him: how he stands, and what he goes on without.
func ask_without(way: KitMarch.State, just_now: bool) -> void:
	_open(&"without", KitText.MARCH_THROUGH % _called(way.at - 1), "")
	_column.add_child(MarchPath.new(way, run.story.tuning, TILES_WIDTH))
	if just_now:
		_talk(run.story.talk.last_words(true))
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 26)
	if not way.without.has(&"count"):
		facts.add_child(MenuLook.fact(&"well", KitText.MARCH_WELL % roundi(way.well * 100.0)))
	facts.add_child(MenuLook.fact(&"time", KitText.END_TIME % [int(way.seconds) / 60, int(way.seconds) % 60]))
	facts.add_child(MenuLook.fact(&"down", KitText.downs(way.downs)))
	_column.add_child(facts)
	var next: Dictionary = KitText.station(run.story.tuning.stations[way.at].id)
	var ahead: Label = MenuLook.label(KitText.MARCH_NEXT % [next.name, next.rule], 16, MenuLook.TEXT)
	ahead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ahead.custom_minimum_size.x = TILES_WIDTH
	_column.add_child(ahead)
	_column.add_child(MenuLook.label(KitText.MARCH_ASK if way.offer.size() > 1 else KitText.MARCH_ASK_ONE, 20, MenuLook.HONOR))
	_beside()
	_half = floorf((TILES_WIDTH - APART * (way.offer.size() - 1)) / way.offer.size())
	for i in way.offer.size():
		var thing: Array = KitText.ALSO[way.offer[i][0]]
		var kit: Kit = run.kit(way.offer[i][1])
		_add_row(MenuLook.card(thing[0], i + 1, Vector2(_half, CARD_HIGH), KitText.STATIONS[way.offer[i][0]].icon, thing[1],
				KitText.MARCH_THING % KitText.NAMES[kit.id], kit.id, kit.color()), _give_up.bind(way, i))
	_into = _column
	if not way.only_try:
		_row(KitText.MARCH_STOP, KitText.MARCH_STOP_LINE % next.name, MenuLook.DIM, _start_over, &"back")
	_rows[0].grab_focus()


func _give_up(way: KitMarch.State, which: int) -> void:
	KitMarch.give_up(way, which)
	_go_to_march(way)


func _go_to_march(way: KitMarch.State) -> void:
	var station: KitStation = run.story.tuning.stations[way.at]
	if station.map == run.layout.id and not run.over:
		_begin_march(way)
		return
	KitMarch.chosen = way
	Cycle.director().scene_override = KitMapLayout.scene_of(station.map)
	_start_over()


func _begin_march(way: KitMarch.State) -> void:
	run.story.begin(run.story.tuning.stations[way.at], way.only_try, null, way)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The way is over: he has been to all nine, or the Well is dark.
func _march_ended(held: bool) -> void:
	var way: KitMarch.State = run.story.march.state
	_open(&"end", KitText.MARCH_DONE if held else KitText.CLOSED, "" if held else ("%s\n%s" % [KitText.MARCH_LEFT % _called(way.at), why_closed()]).strip_edges())
	# All nine of them, each as it was.
	var wall: bool = held and not way.only_try and KitMoment.tuning.on and Meta.state().moments.has(KitMoment.way_name(0))
	if wall:
		_column.add_child(KitMomentWall.new(_places_of(run.story.tuning.stations, true), 3, WAY_WIDE))
	else:
		_column.add_child(MarchPath.new(way, run.story.tuning, TILES_WIDTH))
	if not held:
		_talk(run.story.talk.last_words(false))
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 26)
	facts.add_child(MenuLook.fact(&"tally", KitText.marks(Meta.state().station_marks)))
	facts.add_child(MenuLook.fact(&"time", KitText.END_TIME % [int(way.seconds) / 60, int(way.seconds) % 60]))
	facts.add_child(MenuLook.fact(&"fell", KitText.END_KILLS % KitText.grouped(way.kills)))
	facts.add_child(MenuLook.fact(&"down", KitText.downs(way.downs)))
	_column.add_child(facts)
	if held and not way.only_try:
		_column.add_child(MenuLook.label(KitText.MARCH_MORE, 17, MenuLook.TEXT))
	elif way.only_try:
		_row(KitText.MARCH_ROW, "", MenuLook.TEXT, ask_march_try, &"march")
	else:
		_third_row(null)
		_row(KitText.MARCH_BEGIN % _called(0), KitText.MARCH_AGAIN_LINE, MenuLook.TEXT, _go_to_march.bind(KitMarch.fresh(run.story.tuning)), &"march")
	_row(KitText.TO_START, "", MenuLook.TEXT, _start_over, &"back")
	_row(KitText.QUIT, "", MenuLook.TEXT, func() -> void: get_tree().quit(), &"quit")
	_rows[0].grab_focus()


## Which Desolation before Braize. All of them are open.
func ask_past() -> void:
	_open(&"past", KitText.PAST_ROW, KitText.PAST_NOTE)
	if KitCycle.TUNING.on:
		var now: KitCycle.State = KitCycle.kept()
		if now:
			_row(KitText.CYCLE_ON % KitCycleScreens.where(now), KitCycleScreens.waits(now), KitLook.elite_gold(), cycle.go_on.bind(now), &"go_on")
		_row(KitText.CYCLE_ROW, "" if now else KitText.CYCLE_LINE, MenuLook.HONOR, cycle.ask, &"march")
	_tiles(PAST_BESIDE)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(TILES_WIDTH, PAST_ABOUT)
	for station in run.story.tuning.past:
		var words: Dictionary = KitText.station(station.id)
		var best: float = Meta.state().past_best.get(station.id, 0.0)
		var line: String = "%s\n%s" % [words.kit, words.rule] + ("" if best <= 0.0 else "\n" + KitText.PAST_SO_FAR % KitText.past_best(station.id, best))
		_tile(words.name, line, KitLook.PALETTE.color(&"day_low"), _go_to_station.bind(station), KitIcons.image(words.icon, 3), PAST_HIGH)
	_into = _column
	if has_moments(run.story.tuning.past):
		_row(KitText.MOMENTS, "", MenuLook.TEXT, ask_moments.bind(run.story.tuning.past, PAST_WIDE, ask_past), &"moments")
	_row(KitText.BACK, "", MenuLook.DIM, _go_back, &"back")
	_rows[0].grab_focus()


## The kit's he comes to there, or everybody's.
func station_color(station: KitStation) -> Color:
	return run.kit(station.kit).color() if station.kit != &"" else MenuLook.HONOR


## Before a run there is time for a piece of what they are telling: one after
## each run, and the same one if he looks again.
func _piece_between() -> Array:
	var marks: int = Meta.state().station_marks
	if marks == 0:
		return []
	if _told_at != marks:
		_told_at = marks
		_told = run.story.talk.tell_a_piece()
	return _told


func _go_back() -> void:
	if run.over:
		_start_over()
	else:
		ask_start()


func _go_to_station(station: KitStation, only_try: bool = false, also: KitStation = null) -> void:
	if station.map == run.layout.id and not run.over:
		_begin_station(station, only_try, also)
		return
	_load_station(station, only_try, also)


func _load_station(station: KitStation, only_try: bool, also: KitStation) -> void:
	KitStory.chosen = station.id
	KitStory.chosen_also = also.id if also else &""
	KitStory.chosen_to_try = only_try
	Cycle.director().scene_override = KitMapLayout.scene_of(station.map)
	_start_over()


func _begin_station(station: KitStation, only_try: bool = false, also: KitStation = null) -> void:
	run.story.begin(station, only_try, also)
	run.show_place()
	if also == null and station.kit != &"" and not run.story.kits_held().has(station.kit):
		run.progress.took.emit(run.kit(station.kit))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The same run once more, and at once: his station with the same things he does
## without, his place on the way, or the kit he began with on the same map (P2-154).
func go_again() -> void:
	var story: KitStory = run.story
	if run.cycle:
		KitCycle.chosen = KitCycle.kept()
	elif story.final:
		KitFinal.chosen = story.final.state if story.final.state.only_try else KitFinal.kept()
	elif story.march:
		var now: KitMarch.State = story.march.state
		KitMarch.chosen = KitMarch.fresh(story.tuning, now.at, true) if now.only_try else KitMarch.kept()
	elif story.is_on():
		_load_station(story.station, story.is_trying, story.also)
		return
	else:
		_same = [run.began_with, run.has_everything()]
	Cycle.director().scene_override = KitMapLayout.scene_of(run.layout.id)
	_start_over()


## The scene once more; what it begins with is KitStory.chosen's to say.
func _start_over() -> void:
	run.clock.reset()
	run.leave()


## Another map to play on.
func ask_map() -> void:
	_open(&"map", KitText.MAP_TITLE, "")
	var key := KitPlanKey.new()
	_column.get_child(0).add_child(key)
	key.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE, Control.PRESET_MODE_MINSIZE)
	_tiles(MAPS_BESIDE)
	var here: int = 0
	for map in maps():
		if map == run.layout.id:
			here = _rows.size()
		var plan := KitPlan.new(KitMapLayout.of(map), PLAN)
		_tile(KitText.MAPS[map][0], KitText.MAPS[map][1], MenuLook.HONOR if map == run.layout.id else MenuLook.TEXT, _go_to.bind(map), plan, MAP_HIGH)
	_yours_there(maps())
	_into = _column
	_row(KitText.BACK, "", MenuLook.DIM, ask_start, &"back")
	_rows[here].grab_focus()


## His stations' own maps come with the stations he has Held. Those of the
## Desolations before are played as they were, or not at all.
func maps() -> Array[StringName]:
	var out: Array[StringName] = []
	for map: StringName in KitText.MAPS:
		var whose: Array[KitStation] = run.story.tuning.stations.filter(func(one: KitStation) -> bool: return one.map == map and one.id == map)
		if run.story.tuning.past.any(func(one: KitStation) -> bool: return one.map == map):
			continue
		if whose.is_empty() or map == run.layout.id or run.story.is_held(map) or map == &"gates":
			out.append(map)
	return out


func _go_to(map: StringName) -> void:
	if map == run.layout.id:
		ask_start()
		return
	Cycle.director().scene_override = KitMapLayout.scene_of(map)
	KitCurtain.cover(get_tree())
	await get_tree().process_frame
	get_tree().change_scene_to_file(KitMapLayout.scene_of(map))


func _begin(first: StringName, everything: bool) -> void:
	run.begin(first, everything)
	run.show_place()
	if not everything:
		run.progress.took.emit(run.kit(first))


func ask_next(from: Array[Kit]) -> void:
	if run.hand:
		run.hand.let_go()
	_open(&"next", KitText.NEXT_TITLE, KitText.NEXT_LINE)
	for kit in from:
		_row(KitText.NAMES[kit.id], KitText.KIT_LINES[kit.id], kit.color(), run.progress.take.bind(kit), kit.id)
	_rows[0].grab_focus()


## He asked for something new: one of these.
func ask_offer(from: Array[Dictionary]) -> void:
	if run.hand:
		run.hand.let_go()
	_open(&"offer", KitText.OFFER_TITLE, "")
	for one in from:
		var kit: Kit = one.kit
		if one.ability == &"" and run.progress.takes_knack(kit):
			_row(KitText.KNACK_OFFER % KitText.NAMES[kit.id], KitText.KNACK_OFFER_LINE, kit.color(), run.progress.choose.bind(one), &"knack")
		elif one.ability == &"":
			_row(KitText.STEP % KitText.NAMES[kit.id], KitText.STEP_LINE, kit.color(), run.progress.choose.bind(one), &"harder")
		else:
			var words: Array = KitText.of(kit.id, one.ability)
			_row(words[0], words[1], kit.color(), run.progress.choose.bind(one), KitIcons.ability(kit.id, one.ability))
	_rows[0].grab_focus()


## One of a kit's two ways to do something (KitKnack), for this run.
func ask_knack(kit: Kit) -> void:
	knacks.assign(KitKnack.OF[kit.id])
	if run.hand:
		run.hand.let_go()
	_open(&"knack", KitText.KNACK_TITLE % KitText.NAMES[kit.id], KitText.KNACK_LINE)
	for knack: StringName in KitKnack.OF[kit.id]:
		_row(KitText.KNACKS[knack][0], KitText.KNACKS[knack][1], kit.color(), run.progress.take_knack.bind(kit, knack), knack)
	_rows[0].grab_focus()


## The same for good, for a station he went back to and Held.
func ask_knack_for_good() -> void:
	var kit: Kit = run.story.knack_kit(Meta.state().knacks_due[0])
	var has: StringName = Meta.state().knacks.get(kit.id, &"")
	_open(&"knack", KitText.KNACK_TITLE % KitText.NAMES[kit.id], KitText.KNACK_FOR_GOOD if has == &"" else KitText.KNACK_SWAP)
	for knack: StringName in KitKnack.OF[kit.id]:
		_row(KitText.KNACK_KEPT % KitText.KNACKS[knack][0] if knack == has else KitText.KNACKS[knack][0], KitText.KNACKS[knack][1], kit.color(), func() -> void:
			Meta.state().take_knack(kit.id, knack)
			_go_on(), knack)
	# What he has stays with a hasty press.
	_rows[maxi(0, KitKnack.OF[kit.id].find(has))].grab_focus()


func _on_ended(outcome: Cycle.Outcome) -> void:
	var title: String = run.story.past.title() if run.story.past else ""
	# What the run had to say is said: the screen is this one's.
	(run.get_node(^"KitHud") as KitHud).visible = false
	if run.cycle:
		cycle.go_on(run.cycle.state)
		return
	if run.story.final:
		final.ended(outcome == Cycle.Outcome.HELD)
		return
	run.moment.keep()
	if run.story.march:
		var on_he_goes: bool = outcome == Cycle.Outcome.HELD and not run.story.march.is_done()
		if on_he_goes:
			ask_without(run.story.march.state, true)
		else:
			_march_ended(outcome == Cycle.Outcome.HELD)
		return
	var held: bool = outcome == Cycle.Outcome.HELD
	if title == "" and run.layout.goal == KitMapLayout.Goal.TOWN:
		title = KitText.TOWN_HELD if held else KitText.TOWN_CLOSED
	_open(&"end", title if title != "" else KitText.HELD if held else KitText.CLOSED, "" if held else why_closed())
	if run.story.is_on():
		_talk(run.story.talk.last_words(held))
	var big := HBoxContainer.new()
	big.add_theme_constant_override(&"separation", APART)
	_column.add_child(big)
	var facts := HFlowContainer.new()
	facts.custom_minimum_size.x = WIDTH
	facts.add_theme_constant_override(&"h_separation", 26)
	facts.add_theme_constant_override(&"v_separation", 8)
	_line_of(KitText.GAIN_TITLE, end_gains(), MenuLook.HONOR)
	if run.story.chapter:
		_line_of(KitText.WORTH_POINTS, KitWorth.facts(run.worth.many, run), MenuLook.TEXT)
	_line_of(KitText.END_BEST, end_best(), MenuLook.TEXT)
	_column.add_child(facts)
	for one in end_facts():
		if one.size() > 2:
			big.add_child(MenuLook.big_fact(one[0], one[2], one[3], (WIDTH - APART * 2.0) / 3.0))
		else:
			facts.add_child(MenuLook.fact(one[0], one[1]))
	big.visible = big.get_child_count() > 0
	for line in next_lines(outcome):
		_column.add_child(MenuLook.label(line, 17, MenuLook.TEXT))
	_stays()
	# What most of them want is alone in its row, the ways out share one.
	var stations: bool = false
	# What he has just earned, and where it goes (P2-181).
	var spends: bool = run.story.chapter != null and KitTree.can_buy_any(run.story.kits_held())
	if run.story.is_past() and run.story.chapter == null:
		_row(KitText.AGAIN, "", MenuLook.TEXT, _go_to_station.bind(run.story.station), &"again")
		_row(KitText.PAST_ROW, "", MenuLook.TEXT, ask_past, &"roshar")
	elif run.story.is_trying:
		_row(KitText.AGAIN, "", MenuLook.TEXT, _go_to_station.bind(run.story.station, true, run.story.also), &"again")
		_row(KitText.TRY_ROW, "", MenuLook.TEXT, ask_try, &"story")
	elif run.story.is_on() and held:
		_row(KitText.GO_ON if run.story.chapter == null else KitText.GO_ON_MAP, KitText.counted(KitText.TREE_LEFT % KitTree.points_left()) if spends else "", MenuLook.HONOR, _go_on, &"go_on")
	elif run.story.is_on():
		_row(KitText.AGAIN, "", MenuLook.TEXT, _go_to_station.bind(run.story.station, false, run.story.also), &"again")
		stations = true
	else:
		_row(KitText.AGAIN, "", MenuLook.TEXT, go_again, &"again")
	_two_columns((WIDTH - APART) * 0.5)
	if spends and not held:
		_row(KitText.counted(KitText.TREE_ROW % KitTree.points_left()), "", MenuLook.HONOR, campaign.tree.open.bind(ask_story), &"tree")
	var due: StringName = run.practice.due()
	if due != &"":
		_row(KitText.PRACTICE_DUE % KitText.practice_name(due), "", MenuLook.TEXT, _practise_after.bind(due), KitPractice.icon(due))
	if stations and run.story.chapter and run.story.chapter.twice:
		_row(KitText.AGAIN_USUAL, "", MenuLook.TEXT, func() -> void:
			Meta.state().set_twice(false)
			_go_to_station(run.story.station, false, run.story.also), &"they")
	if stations:
		_row(KitText.STORY if run.story.chapter == null else KitText.CAMPAIGN, "", MenuLook.TEXT, ask_story, &"story" if run.story.chapter == null else &"campaign")
	_row(KitText.TO_START, "", MenuLook.TEXT, _start_over, &"back")
	_row(KitText.QUIT, "", MenuLook.TEXT, func() -> void: get_tree().quit(), &"quit")
	_fit(facts)
	_play_moment()
	_rows[0].grab_focus()


## His best moment in this run goes on over and over at the right, the column goes to the
## left edge for it (P2-139).
func _play_moment() -> void:
	var film: KitMoment.Film = run.moment.film
	if film == null:
		return
	var all := VBoxContainer.new()
	all.add_theme_constant_override(&"separation", APART)
	all.add_child(KitMomentView.new(film, film.cell.x))
	all.add_child(MenuLook.fact(KitMoment.ICONS[film.kind], moment_text(film)))
	_put_beside(all, Control.SIZE_SHRINK_END, FILM_EDGE)


func moment_text(film: KitMoment.Film) -> String:
	return words_for(film.kind, film.many, run.story.has_rule(KitStation.Rule.COUNT))


## What would push the rows off the screen goes, the least of it first.
func _fit(facts: Container) -> void:
	var panel := _column.get_parent() as Control
	for i in facts.get_child_count():
		for k in 2:
			# He may have gone on already.
			if not is_inside_tree():
				return
			await get_tree().process_frame
		if not is_instance_valid(facts) or not facts.is_inside_tree() or panel.size.y <= get_viewport().get_visible_rect().size.y or facts.get_child_count() <= 2:
			return
		facts.get_child(-1).free()


## A few things under one small title, as many beside each other as there is room for.
func _line_of(title: String, all: Array[Array], color: Color) -> void:
	if all.is_empty():
		return
	_column.add_child(MenuLook.label(title, 15, MenuLook.DIM))
	var there := HFlowContainer.new()
	there.custom_minimum_size.x = WIDTH
	there.add_theme_constant_override(&"h_separation", 26)
	there.add_theme_constant_override(&"v_separation", 8)
	_column.add_child(there)
	for one in all:
		there.add_child(MenuLook.fact(one[0], one[1], one[2] if one.size() > 2 and one[2] is Color else color))


## What he is asked once he goes on, and where he can go now.
func end_gains() -> Array[Array]:
	var out: Array[Array] = []
	var story: KitStory = run.story
	if story.chapter:
		if story.chapter.many() > 0:
			out.append([&"points", KitText.counted(KitText.GAIN_POINTS % story.chapter.many())])
		if story.chapter.fresh & KitTree.Point.TWICE:
			out.append([&"they", KitText.TWICE_HELD])
		for id in story.opened_past:
			out.append([KitText.station(id).icon, KitText.GAIN_OPEN % KitText.station(id).name, KitLook.PALETTE.color(&"day_low")])
	if not story.is_on() or story.is_past() or story.is_trying or story.march or run.well_health <= 0.0:
		return out
	if not story.talk.memories_to_come_back().is_empty():
		out.append([&"said", KitText.GAIN_BACK])
	if KitKnack.tuning.on and not KitTree.tuning.on and not Meta.state().knacks_due.is_empty():
		out.append([&"twice", KitText.GAIN_KNACK])
	if not story.talk.memories_to_give().is_empty():
		out.append([&"given", KitText.GAIN_GIVE])
	for station in story.opened:
		var called: String = KitText.STATIONS[station.id].name
		if station.kit != &"" and not story.kits_held().has(station.kit):
			out.append([station.kit, KitText.GAIN_OPEN_KIT % [called, KitText.NAMES[station.kit]], run.kit(station.kit).color()])
		else:
			out.append([KitText.STATIONS[station.id].icon, KitText.GAIN_OPEN % called])
	if story.opened_way and KitMarch.TUNING.on:
		out.append([&"march", KitText.GAIN_WAY])
	return out


## What he leaves on this map for the next time (P2-94).
func _stays() -> void:
	_line_of(KitText.STAYS, stays_facts(), MenuLook.TEXT)


## Under the maps, a row for the one he looks at: what of his is there. No row
## where he has left nothing anywhere.
func _yours_there(on: Array[StringName]) -> void:
	if on.all(func(map: StringName) -> bool: return there_on(map).is_empty()):
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 14)
	# As high with nothing in it, or the rows under it would jump.
	row.custom_minimum_size.y = 26.0
	_column.add_child(row)
	for i in on.size():
		var show_it := func() -> void:
			for old in row.get_children():
				row.remove_child(old)
				old.queue_free()
			var what: Array[Array] = there_on(on[i])
			if not what.is_empty():
				row.add_child(MenuLook.label(KitText.YOURS, 15, MenuLook.DIM))
			for one in what:
				row.add_child(MenuLook.fact(one[0], one[2]))
		_rows[i].focus_entered.connect(show_it)
		_rows[i].mouse_entered.connect(show_it)


## And how far he has come there, where a run goes on.
static func there_on(map: StringName) -> Array[Array]:
	var out: Array[Array] = left_on(map)
	if KitOnward.tuning.on and Meta.state().longest.has(map):
		var far: Dictionary = Meta.state().longest[map]
		out.append([&"time", "", KitText.longest_short(far)])
	return out


## The same in a line. Empty where there is nothing.
static func left_line(map: StringName) -> String:
	var what: Array[Array] = left_on(map)
	return "" if what.is_empty() else "\n%s %s" % [KitText.YOURS, ", ".join(what.map(func(one: Array) -> String: return one[2]))]


## At the end of a run, the same. Nothing after a run that leaves nothing.
func stays_facts() -> Array[Array]:
	var out: Array[Array] = []
	if not run.remains.is_here() or run.story.is_trying:
		return out
	return left_on(run.layout.id)


## What of his is on this map: [icon, words, fewer words] for each kind.
static func left_on(map: StringName) -> Array[Array]:
	var out: Array[Array] = []
	if not KitRemains.tuning.on:
		return out
	var there: Dictionary = Meta.state().left_there.get(map, {})
	var clast: StringName = (there.heaps as Array)[-1].clast if there.has("heaps") else &""
	for one: Array in [[KitRemains.WALL, &"earth.right", there.get("walls", [])], [KitRemains.CAIRN, &"cairn", [1] if there.has("cairn") else []],
			[KitRemains.SOLDIER, &"summon", there.get("soldiers", [])], [KitRemains.BUSH, &"plague", [1] if there.has("bush") else []],
			[KitRemains.HEAP, KitFoeStone.ICONS[clast], there.get("heaps", [])]]:
		var many: int = (one[2] as Array).size()
		if many > 0:
			var words: Array = KitText.STAYS_WHAT[one[0]]
			var few: Array = KitText.STAYS_SHORT[one[0]]
			out.append([one[1], words[0] if many == 1 else words[1] % many, few[0] if many == 1 else few[1] % many])
	return out


## After a station he Held for the first time he may give something up, and after
## one he went back to something may come back.
func _go_on() -> void:
	if not run.story.talk.memories_to_come_back().is_empty():
		ask_return()
	elif KitKnack.tuning.on and not KitTree.tuning.on and not Meta.state().knacks_due.is_empty():
		ask_knack_for_good()
	elif not run.story.talk.memories_to_give().is_empty():
		ask_memory()
	elif KitTree.tuning.on and KitTree.can_buy_any(run.story.kits_held()):
		campaign.tree.open(ask_story)
	else:
		ask_story()


func ask_memory() -> void:
	_open(&"memory", KitText.GIVE_TITLE, KitText.GIVE_LINE + (KitText.GIVE_LINE_BACK if run.story.tuning.again_on else ""))
	_stones(false)
	for id in run.story.talk.memories_to_give():
		var about: Dictionary = KitTalkText.TOPICS[id]
		var all: bool = about.kit == &"all"
		_row(about.memory, (KitText.GIVE_ALL if all else KitText.GIVE_ROW % KitText.NAMES[about.kit]) + ("" if KitTalk.is_told(id) else KitText.GIVE_NOT_ALL),
				MenuLook.HONOR if all else run.kit(about.kit).color(), _give.bind(id), id)
		_hear_with(id, false)
		_tell_beside(id)
	# To look at them once more first.
	_row(KitText.SAID_TITLE, "", MenuLook.TEXT, _said, &"said")
	_hear_with(&"", true)
	_tell_beside(&"")
	_row(KitText.GIVE_NONE, KitText.GIVE_NONE_LINE, MenuLook.TEXT, _give.bind(&""), &"hand")
	_hear_with(&"", true)
	_tell_beside(&"")
	# Kept is what a hasty press does.
	_rows[-1].grab_focus()


## Which of what he has given up he knows again (P2-76).
func ask_return() -> void:
	_open(&"return", KitText.RETURN_TITLE, KitText.RETURN_LINE)
	_stones(false)
	for id in run.story.talk.memories_to_come_back():
		_row(KitTalkText.TOPICS[id].memory, KitText.RETURN_ROW, MenuLook.HONOR, func() -> void:
			Meta.state().take_memory_back(id)
			_go_on(), id)
		_hear_with(id, true)
		_tell_beside(id)
	_rows[0].grab_focus()


## While he looks at a memory's row it stands beside it how he told it, or he
## doesn't know what he gives away (P2-131). Nothing for a row about none.
func _tell_beside(id: StringName) -> void:
	for looks: Signal in [_rows[-1].focus_entered, _rows[-1].mouse_entered]:
		looks.connect(func() -> void: _talk_beside(beginning_of(id)))


## The first lines of what he has told of it, whole pieces.
static func beginning_of(id: StringName) -> Array:
	var out: Array = []
	if id == &"":
		return out
	for piece: Array in KitTalk.told_of(id):
		if not out.is_empty() and out.size() + piece.size() > TOLD_MOST:
			break
		out.append_array(piece)
	return out


func _give(id: StringName) -> void:
	Meta.state().give_memory(id)
	_go_on()


## What they say on a screen, one line under the other.
func _talk(piece: Array) -> void:
	_column.add_child(_said_lines(piece, WIDTH))


## The same on a plate of its own at the right, over what stands behind the map.
## The column goes to the left edge for it.
func _talk_beside(piece: Array) -> void:
	_clear_beside()
	if not piece.is_empty():
		_put_beside(_said_lines(piece, BESIDE_WIDE), Control.SIZE_SHRINK_BEGIN)


## On a plate at the right, at the top or at the bottom of the screen.
func _put_beside(what: Control, high: Control.SizeFlags, edge: float = -1.0) -> void:
	_clear_beside()
	(_column.get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_beside_it = MarginContainer.new()
	_beside_it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beside_it.add_theme_constant_override(&"margin_top", MenuLook.SIDE)
	_beside_it.add_theme_constant_override(&"margin_bottom", MenuLook.SIDE)
	_beside_it.size_flags_horizontal = Control.SIZE_SHRINK_END
	_beside_it.size_flags_vertical = high
	var plate := PanelContainer.new()
	var look := _column.get_parent().get_theme_stylebox(&"panel") as StyleBoxFlat
	if edge >= 0.0:
		look = look.duplicate()
		look.set_content_margin_all(edge)
	plate.add_theme_stylebox_override(&"panel", look)
	plate.add_child(what)
	_beside_it.add_child(plate)
	_column.get_parent().get_parent().add_child(_beside_it)


func _clear_beside() -> void:
	if _beside_it:
		_beside_it.get_parent().remove_child(_beside_it)
		_beside_it.queue_free()
		_beside_it = null


func _said_lines(piece: Array, wide: float) -> VBoxContainer:
	var before: StringName = &""
	var all := VBoxContainer.new()
	all.add_theme_constant_override(&"separation", TALK_APART)
	for line: Array in piece:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 14)
		# His face once, for as long as he goes on.
		var face: Control
		if line[0] != before:
			face = KitIcons.image(KitHud.face_of(line[0]), 2)
		else:
			face = Control.new()
			face.custom_minimum_size.x = KitIcons.texture(&"taln").region.size.x * 2.0
		before = line[0]
		row.add_child(face)
		var said: Label = MenuLook.label(line[1], 17, MenuLook.SAID if line[0] == KitTalkText.TALN else MenuLook.HONOR)
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(said)
		row.custom_minimum_size.x = wide
		all.add_child(row)
	return all


## How the run went: [icon, words].
## [icon, words], and for the three that come big over the others the number and
## the words under it as well.
func end_facts() -> Array[Array]:
	var seconds: int = int(Cycle.director().play_time)
	var facts: Array[Array] = []
	var dark: bool = run.well_health <= 0.0
	if run.story.past:
		facts.append_array(run.story.past.facts())
	elif dark and run.stone_got_in:
		facts.append([run.breaker.icon(), KitText.END_NAMELESS_IN if run.story.has_rule(KitStation.Rule.NAMES) else KitText.END_STONE_IN])
	elif dark and not run.story.has_rule(KitStation.Rule.COUNT):
		facts.append([&"they", KitText.END_GOT_IN % run.got_in])
	if run.story.is_on() and not run.story.past:
		if run.story.also and not dark:
			facts.append([KitText.STATIONS[run.story.also.id].icon, KitText.END_WITHOUT % KitText.ALSO[run.story.also.id][0]])
		var marks: int = Meta.state().station_marks
		facts.append([&"tally", KitText.END_MARKS[2] % marks if marks > 1 else KitText.END_MARKS[marks]])
	var turned: int = _turned(dark)
	if turned != 0:
		facts.append([&"they", KitText.END_MORE if turned > 0 else KitText.END_FEWER])
	if run.onward.on:
		var fell: int = run.onward.fell
		var one: int = int(fell != 1)
		facts.append([&"thunderclast", KitText.END_FELL[one] % fell, str(fell), KitText.BIG_FELL[one]])
	var time: String = KitText.END_TIME % [seconds / 60, seconds % 60]
	facts.append([&"time", time] if run.story.past else [&"time", time, time, KitText.BIG_TIME])
	# How many of them there are is all that counts then, not how fast he was.
	if run.story.past and run.story.past_before > 0.0 and end_best().is_empty():
		facts.append([&"tally", KitText.PAST_SO_FAR % KitText.past_best(run.story.station.id, run.story.past_before)])
	if run.story.past and dark:
		return facts
	facts.append([&"fell", KitText.END_KILLS % KitText.grouped(run.kills)] if run.story.past else [&"fell", KitText.END_KILLS % KitText.thousands(run.kills), str(run.kills), KitText.BIG_KILLS])
	if not run.story.has_rule(KitStation.Rule.COUNT) and not dark:
		var left: int = roundi(run.well_health / run.tuning.well_health * 100.0)
		var line: String = KitText.END_WELL.replace(KitText.WELL, KitText.well_of(run.layout)) % left
		facts.append([GOAL_ICONS[run.layout.goal], line] if run.story.past else [GOAL_ICONS[run.layout.goal], line, "%d%%" % left, KitText.BIG_WELL])
	facts.append([&"down", KitText.downs(run.taln().downs)])
	if run.thief.got_away and run.thief.keeps():
		facts.append([&"plate", KitText.END_THIEF % run.thief.who()])
	elif run.thief.has_given:
		facts.append([&"plate", KitText.END_PLATE % (run.thief.who() if run.thief.who() != KitText.THIEF else "it")])
	if run.bets.done > 0:
		facts.append([&"bet", KitText.END_BET_DONE])
	if run.bets.stones > 0:
		facts.append([&"bet", KitText.more_stones(run.bets.stones, run.bets.pot())])
	if run.onward.lights > 0:
		facts.append([&"land_light", KitText.lights_line(run.onward.lights, Meta.state().lights_out.get(run.layout.id, 0))])
	if run.light_turned != 0:
		facts.append([&"land_light", KitText.light_line(run.light_turned > 0, Meta.state().lights_out.get(run.layout.id, 0))])
	# At his stations only one that beats the others: there is enough to read.
	if run.meteor().owned and roundi(run.meteor().fastest) > 0 and not run.beat_fastest and not run.story.is_on():
		facts.append([&"fast", KitText.END_FASTEST % roundi(run.meteor().fastest)])
	if run.combos.size() > 0:
		facts.append([&"combo", KitText.END_COMBOS % run.combos.size()])
	return facts


## 1: more of them come the next time than now, -1: fewer. By how this run went
## (KitAnswer), and at a station whose Well closed again fewer there anyway.
func _turned(dark: bool) -> int:
	var closed: float = 1.0
	if dark and run.story.is_on() and not (run.story.march or run.story.is_trying or run.story.is_past()):
		closed = run.story.eases(run.story.station.id) / run.story.eased
	return run.answer.turned(closed)


## Where he was when most of them got in and what would have helped, or how near he was to
## bringing the Thunderclast down (P2-157). Nothing where nobody counts, and nothing if they
## got in past him: he has seen that himself.
func why_closed() -> String:
	if run.story.is_past() or run.story.has_rule(KitStation.Rule.COUNT) or run.well_health > 0.0:
		return ""
	if run.stone_got_in:
		return KitText.WHY_STONE % maxi(1, roundi(run.breaker.share() * 100.0))
	if run.got_in_down * 2 > run.got_in:
		return KitText.WHY_DOWN % [run.got_in_down, run.got_in]
	if run.got_in_far * 2 <= run.got_in:
		return ""
	var guard: String = ""
	for id: StringName in KitText.GUARDS:
		if run.kit(id).owned:
			guard = " " + KitText.GUARDS[id]
			break
	return KitText.with_buttons(KitText.WHY_FAR % [run.got_in_far, run.got_in] + guard)


## What he did better than ever before.
func end_best() -> Array[Array]:
	var out: Array[Array] = []
	if run.story.is_past():
		var id: StringName = run.story.station.id
		var best: float = Meta.state().past_best.get(id, 0.0)
		if run.story.past_before > 0.0 and best != run.story.past_before:
			out.append([KitText.PAST[id].icon, KitText.past_best(id, best)])
		return out
	if run.onward.beaten:
		out.append([&"time", KitText.longest_beaten(run.onward.before, run.onward.fell)])
	if run.meteor().owned and run.beat_fastest:
		out.append([&"fast", KitText.END_FASTEST_YET % roundi(run.meteor().fastest)])
	for what in run.noticed.beaten:
		out.append([BEST_ICONS[what], KitText.END_MOST[what] % run.noticed.beaten[what]])
	return out


## What comes with the next run.
func next_lines(outcome: Cycle.Outcome) -> Array[String]:
	if not run.progress.counts:
		return []
	var next: int = run.progress.kits_first + 1
	return [KitText.NEXT_RUN[next] if run.is_as_held(outcome) else KitText.HOLD_FOR[next]]


## All of the end screen's words, a line for each.
func end_lines(outcome: Cycle.Outcome) -> Array[String]:
	var lines: Array[String] = []
	for one in end_facts() + end_best():
		lines.append(one[1])
	return lines + next_lines(outcome)


func option_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows:
		texts.append(row.text)
	return texts


## The controller's B goes back, where there is a way back, as Escape does.
func _unhandled_input(event: InputEvent) -> void:
	if asks in GO_BACK and KitPad.is_back(event):
		# Before the row: some take this menu out of the tree, and then there is no viewport.
		get_viewport().set_input_as_handled()
		press(_rows.size() - 1)


func _unhandled_key_input(event: InputEvent) -> void:
	if asks == &"":
		return
	var key: InputEventKey = event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and asks in GO_BACK:
		get_viewport().set_input_as_handled()
		press(_rows.size() - 1)
	elif key and key.pressed and key.physical_keycode == KEY_SPACE and asks == &"break":
		get_viewport().set_input_as_handled()
	elif key and key.pressed and not key.echo and asks not in NO_KEYS and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_9:
		get_viewport().set_input_as_handled()
		press(key.physical_keycode - KEY_1)
