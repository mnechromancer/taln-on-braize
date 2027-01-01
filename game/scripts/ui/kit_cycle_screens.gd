class_name KitCycleScreens
extends RefCounted
## The screens of the cycle of Desolations (P2-173, spec v2.84): what he teaches,
## who lives and what they forget, what he has learned, how many years it was. They
## stand in KitMenu's column with KitMenu's rows; what a pick does is KitCycle's.

const BESIDE := 4
const TILE_HIGH := 104.0
const CARD_HIGH := 190.0
const WIDE := KitMenu.TILES_WIDTH
const NEXT_HIGH := 156.0
## Cards with something to read on them have more room than the rest.
const CARDS_WIDE := 840.0
## What is harder at a place, and what he gets for it.
const TWIST_ICONS: Dictionary[StringName, StringName] = {&"many": &"they", &"stone": &"fortress", &"early": &"days", &"fused": &"fused_skater", &"tough": &"harder"}
const GAIN_ICONS: Dictionary[StringName, StringName] = {&"usual": &"roshar", &"many": &"knack", &"stone": &"days", &"early": &"star", &"fused": &"knack", &"tough": &"people"}

var menu: KitMenu
## The level the next Desolation run is at.
var level: int = 0
## Which screen has counted its people already.
var _counted: String = ""


func _init(of: KitMenu) -> void:
	menu = of


static func thousands(many: int) -> String:
	return KitText.grouped(many)


static func place_name(of: KitCycle.State) -> String:
	return KitText.station(of.place()).name if of.place() != &"" else KitText.RUN_NOWHERE


# --- before it --------------------------------------------------------------------

## Where he goes on.
static func where(now: KitCycle.State) -> String:
	if now.part in [KitCycle.Part.KIT, KitCycle.Part.NEXT] or (now.part == KitCycle.Part.GETS and now.then == KitCycle.Part.NEXT):
		return KitText.RUN_PICKS
	return KitText.CYCLE_TO_HOLD if now.part in [KitCycle.Part.HOLD, KitCycle.Part.WAY, KitCycle.Part.AFTER, KitCycle.Part.GETS] else place_name(now)


## What waits for him there: how long it is until they come, and how many people there are.
static func waits(now: KitCycle.State) -> String:
	var people: String = KitText.CYCLE_PEOPLE % thousands(now.people)
	match now.part:
		KitCycle.Part.TEACH:
			return "%s, %s" % [KitText.counted(KitText.CYCLE_DAYS % now.days), people]
		KitCycle.Part.FIGHT:
			return "%s, %s" % [KitText.CYCLE_TODAY, people]
	return people


## On with the one he is in, or a new one. on: the row he comes back to.
func ask(on: int = 0) -> void:
	var meta: Meta = Meta.state()
	var now: KitCycle.State = KitCycle.kept()
	if now and now.is_finished():
		_done(now)
		return
	level = mini(level, KitRogue.level_most())
	menu._open(&"cycle", KitText.RUN_ROW if KitRogue.on else KitText.CYCLE_ROW, "")
	_words(KitText.RUN_ABOUT if KitRogue.on else KitText.CYCLE_ABOUT)
	menu._column.add_child(CyclePath.new(now if now else _fresh(), WIDE, now != null))
	if meta.cycle_times > 0:
		var facts: HBoxContainer = _facts()
		facts.add_child(MenuLook.fact(&"people", KitText.CYCLE_BEST % thousands(meta.cycle_best)))
		facts.add_child(MenuLook.fact(&"tally", KitText.CYCLE_TIMES[1] if meta.cycle_times == 1 else KitText.CYCLE_TIMES[2] % meta.cycle_times))
	if now:
		menu._row(KitText.CYCLE_ON % where(now), waits(now), MenuLook.HONOR, go_on.bind(now), &"go_on")
		menu._row(KitText.CYCLE_OVER if level == 0 or not KitRogue.on else KitText.RUN_OVER % level, KitText.CYCLE_OVER_LINE, MenuLook.DIM, _begin_anew, &"again")
	else:
		menu._row(KitText.CYCLE_BEGIN, "", MenuLook.HONOR, _begin_anew, &"go_on")
	var row: int = menu._rows.size()
	menu._row("%s: %s" % [UiText.SETTINGS_HARD, UiText.HARD[PlaySettings.hard]], KitText.CYCLE_HARD, MenuLook.TEXT, func() -> void:
		PlaySettings.hard = (PlaySettings.hard + 1) % PlaySettings.HARD
		PlaySettings.save()
		ask(row), &"they")
	if KitRogue.on and KitRogue.level_most() > 0:
		menu._row(KitText.RUN_LEVEL % [level, KitRogue.level_most()], KitText.RUN_LEVEL_LINE, MenuLook.TEXT, func() -> void:
			level = (level + 1) % (KitRogue.level_most() + 1)
			ask(row + 1), &"harder")
	menu._row(KitText.BACK, "", MenuLook.DIM, menu.ask_start if KitTree.tuning.on else menu.ask_past, &"back")
	menu._rows[on].grab_focus()


static func _fresh(at_level: int = 0) -> KitCycle.State:
	var one: KitCycle.State = KitCycle.fresh()
	if KitRogue.on:
		KitRogue.begin(one, at_level)
	return one


func _begin_anew() -> void:
	var one: KitCycle.State = _fresh(level)
	# They know it now, and only in this one.
	Meta.state().keep_lesson(&"")
	KitCycle.keep(one)
	go_on(one)


## Whatever comes next.
func go_on(of: KitCycle.State) -> void:
	match of.part:
		KitCycle.Part.TEACH:
			if KitCycle.wants_kit(of):
				_ask_kit(of)
			elif is_there(of):
				_ask_lesson(of)
			else:
				_go(of)
		KitCycle.Part.FIGHT:
			if is_there(of):
				_ask_lesson(of)
			else:
				_go(of)
		KitCycle.Part.AFTER:
			_ask_after(of)
		KitCycle.Part.WAY:
			_ask_way(of)
		KitCycle.Part.HOLD:
			_go(of)
		KitCycle.Part.YEARS:
			_ask_years(of)
		KitCycle.Part.DONE, KitCycle.Part.OVER:
			_done(of)
		KitCycle.Part.KIT:
			_ask_first(of)
		KitCycle.Part.GETS:
			_ask_gets(of)
		KitCycle.Part.NEXT:
			_ask_next(of)


## Whether this is the place, and the days before it (KitDays).
func is_there(of: KitCycle.State) -> bool:
	var here: KitCycle = menu.run.cycle
	return here != null and here.days != null and here.state == of


# --- a run of it ------------------------------------------------------------------

func _go(of: KitCycle.State) -> void:
	if is_there(of):
		menu.run.cycle.days.end()
		return
	if KitCycle.map_of(of) == menu.run.layout.id and not menu.run.over and menu.run.hand == null:
		begin(of)
		return
	KitCycle.chosen = of
	Cycle.director().scene_override = KitMapLayout.scene_of(KitCycle.map_of(of))
	menu._start_over()


func begin(of: KitCycle.State) -> void:
	var run: KitRun = menu.run
	var here := KitCycle.new(run, of)
	run.cycle = here
	run.add_child(here)
	if of.part == KitCycle.Part.HOLD:
		run.begin(here.first(), true)
	else:
		run.story.begin(run.story.tuning.station(of.place()))
	run.show_place()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if here.days:
		here.days.begin()
		_ask_lesson(of)


# --- a kit, and what he teaches ---------------------------------------------------

func _ask_kit(of: KitCycle.State) -> void:
	menu._open(&"cycle_kit", KitText.CYCLE_KIT if of.kits.is_empty() else KitText.CYCLE_KIT_MORE, "")
	menu._column.add_child(CyclePath.new(of, WIDE))
	_words(KitText.CYCLE_KIT_LINE)
	var left: Array[StringName] = KitCycle.KITS.filter(func(kit: StringName) -> bool: return not of.kits.has(kit))
	menu._tiles(left.size())
	for id in left:
		menu._tile(KitText.NAMES[id], KitText.KIT_LINES[id], menu.run.kit(id).color(), func() -> void:
			KitCycle.take_kit(of, id)
			go_on(of), KitIcons.image(id, 3), KitMenu.KIT_HIGH)
	menu._into = menu._column
	menu._rows[0].grab_focus()


## The days before they come, and once they are over, the way there.
func _ask_lesson(of: KitCycle.State, last: StringName = &"") -> void:
	var due: bool = of.part == KitCycle.Part.TEACH
	menu._open(&"cycle_teach", "%s: %s" % [KitText.CYCLE_BACK[of.at], place_name(of)], "")
	menu._column.add_child(CyclePath.new(of, WIDE))
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(&"people", KitText.CYCLE_PEOPLE % thousands(of.people)))
	facts.add_child(MenuLook.fact(&"days", KitText.counted(KitText.CYCLE_DAYS % of.days) if due else KitText.CYCLE_TODAY, MenuLook.TEXT if due else KitLook.elite_gold()))
	for kind: StringName in KitCycle.KINDS_AT[of.at]:
		facts.add_child(MenuLook.fact(kind, KitText.FUSED[kind][0]))
	if of.rogue and of.twist != KitRogue.USUAL:
		facts.add_child(MenuLook.fact(TWIST_ICONS[of.twist], KitText.TWISTS[of.twist][0], KitLook.elite_gold()))
	menu._column.add_child(MenuLook.label(KitText.CYCLE_TEACH if due else KitText.CYCLE_TAUGHT, 20, MenuLook.HONOR))
	_lesson_tiles(of, func(lesson: StringName) -> void:
		KitCycle.teach(of, lesson)
		if is_there(of):
			menu.run.cycle.days.taught(lesson)
		_ask_lesson(of, lesson), func(lesson: StringName) -> bool: return KitCycle.can_teach(of, lesson) and due, true)
	menu._into = menu._column
	if not due:
		menu._row(KitText.CYCLE_GO, "", MenuLook.HONOR, _go.bind(of), &"fortress")
	_stop_row()
	var at: int = KitCycle.LESSONS.find(last)
	if not due:
		at = KitCycle.LESSONS.size()
	elif at < 0 or not KitCycle.can_teach(of, last):
		at = maxi(0, KitCycle.LESSONS.find_custom(func(one: StringName) -> bool: return KitCycle.can_teach(of, one)))
	menu._rows[at].grab_focus()


## All of the lessons, each with how well they know it. Those that can't be picked are dim.
func _lesson_tiles(of: KitCycle.State, does: Callable, can: Callable, next: bool, all: Array[StringName] = KitCycle.LESSONS) -> void:
	menu._tiles(BESIDE)
	for lesson in all:
		var level: int = of.knows(lesson)
		var words: Array = KitText.LESSONS[lesson]
		var about: String = words[mini(level + int(next), KitCycle.WELL)] if not (next and level >= KitCycle.WELL) else KitText.LESSON_MOST
		menu._tile(words[0], about, MenuLook.HONOR if level > 0 else MenuLook.TEXT, does.bind(lesson), KitIcons.image(lesson, 3), TILE_HIGH)
		var tile: Button = menu._rows[-1]
		tile.add_child(LessonPips.new(level, tile.custom_minimum_size))
		if not can.call(lesson):
			tile.disabled = true
			(tile.get_meta(&"picture") as Control).modulate = Color.WHITE if level > 0 else Color(0.45, 0.45, 0.45)


# --- after it ---------------------------------------------------------------------

## Who lives, and what they forget.
func _ask_after(of: KitCycle.State) -> void:
	menu._open(&"cycle_after", KitText.CYCLE_LIVED % [thousands(of.people), thousands(of.before)], "")
	menu._column.add_child(CyclePath.new(of, WIDE))
	_people(of, func(people: int) -> String: return KitText.CYCLE_LIVED % [thousands(people), thousands(of.before)])
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(KitText.station(of.place()).icon, KitText.CYCLE_STOOD % roundi(of.stood * 100.0)))
	for kind in of.downed:
		facts.add_child(MenuLook.fact(kind, KitText.CYCLE_DOWNED % KitText.FUSED[kind][0], KitLook.elite_gold()))
	var known: Array[StringName] = KitCycle.LESSONS.filter(func(one: StringName) -> bool: return of.knows(one) > 0)
	if of.forgets > 0:
		menu._column.add_child(MenuLook.label(KitText.CYCLE_FORGET[1] if of.forgets == 1 else KitText.CYCLE_FORGET[2] % of.forgets, 20, KitLook.elite_gold()))
		_lesson_tiles(of, func(lesson: StringName) -> void:
			KitCycle.let_go(of, lesson)
			_ask_after(of), func(_lesson: StringName) -> bool: return true, false, known)
		menu._into = menu._column
	else:
		if KitCycle.forgets(of) == 0 and not known.is_empty():
			_words(KitText.CYCLE_KEEPS)
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 22)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(MenuLook.label(KitText.CYCLE_KNOW if not known.is_empty() else KitText.CYCLE_NOTHING, 16, MenuLook.DIM))
		for lesson in known:
			line.add_child(MenuLook.fact(lesson, "%s%s" % [KitText.LESSONS[lesson][0], " II" if of.knows(lesson) > 1 else ""]))
		menu._column.add_child(line)
		menu._row(KitText.CYCLE_GO_ON, "", MenuLook.HONOR, func() -> void:
			KitCycle.after(of)
			if of.part == KitCycle.Part.WAY:
				_ask_way(of)
			else:
				_on_to_braize(of), &"go_on")
	_stop_row()
	menu._rows[0].grab_focus()


## What he has learned from the Fused he brought down.
func _ask_way(of: KitCycle.State) -> void:
	menu._open(&"cycle_way", KitText.CYCLE_WAY, KitText.CYCLE_WAY_LINE)
	if of.rogue:
		_who_is_left(of)
	menu._beside()
	menu._half = floorf((WIDE - KitMenu.APART * (of.offer.size() - 1)) / of.offer.size())
	for i in of.offer.size():
		var way: StringName = of.offer[i]
		var kit: Kit = menu.run.kit(KitKnack.kit_of(way))
		var words: Array = KitText.KNACKS[way]
		var from: Array = KitCycle.WAYS_FROM.keys().filter(func(kind: StringName) -> bool: return KitCycle.WAYS_FROM[kind].has(way) and of.downed.has(kind))
		menu._add_row(MenuLook.card(words[0], i + 1, Vector2(menu._half, CARD_HIGH), way, KitText.with_buttons(words[1]),
				KitText.NAMES[kit.id] if from.is_empty() else KitText.CYCLE_WAY_FROM % KitText.FUSED[from[0]][0], kit.id, kit.color()), func() -> void:
			KitCycle.learn(of, way)
			if of.part == KitCycle.Part.WAY:
				_ask_way(of)
			else:
				_on_to_braize(of))
	menu._into = menu._column
	_stop_row()
	menu._rows[0].grab_focus()


## In a Desolation run he gets something first.
func _on_to_braize(of: KitCycle.State) -> void:
	if of.part == KitCycle.Part.GETS:
		_ask_gets(of)
	else:
		_ask_hold(of)


# --- a Desolation run ---------------------------------------------------------------

## The kit he begins with.
func _ask_first(of: KitCycle.State) -> void:
	menu._open(&"cycle_kit", KitText.CYCLE_KIT, "")
	_words(KitText.RUN_KIT_LINE)
	var kits: Array[StringName] = KitRogue.first_kits(of)
	menu._tiles(kits.size())
	for id in kits:
		var first: StringName = KitTree.ROWS[id][0][0]
		menu._tile(KitText.NAMES[id], KitText.RUN_FIRST % [KitText.KIT_LINES[id], KitText.of(id, first)[0]], menu.run.kit(id).color(), func() -> void:
			KitRogue.take_first(of, id)
			go_on(of), KitIcons.image(id, 3), KitMenu.KIT_HIGH)
	menu._into = menu._column
	menu._rows[0].grab_focus()


## One of three, as often as he may.
func _ask_gets(of: KitCycle.State) -> void:
	menu._open(&"cycle_gets", KitText.FINAL_GETS, KitText.RUN_MORE % (of.owed - 1) if of.owed > 1 else "")
	_who_is_left(of)
	_build(of)
	menu._beside()
	menu._half = floorf((CARDS_WIDE - KitMenu.APART * (of.gets.size() - 1)) / of.gets.size())
	for i in of.gets.size():
		var what: StringName = of.gets[i]
		menu.campaign.node_card(i, what, Vector2(menu._half, CARD_HIGH), _goes_with(what), func() -> void:
			KitRogue.take(of, what)
			if of.part == KitCycle.Part.HOLD:
				_ask_hold(of)
			else:
				go_on(of))
	menu._into = menu._column
	if KitRogue.can_see_others(of):
		menu._row(KitText.RUN_OTHERS, KitText.RUN_OTHERS_ONCE if of.others == 1 else KitText.RUN_OTHERS_LINE % of.others, MenuLook.TEXT, func() -> void:
			KitRogue.see_others(of)
			_ask_gets(of), &"again")
	_stop_row()
	menu._rows[0].grab_focus()


## What a card says under it: what of his it needs, that it doesn't come often.
func _goes_with(what: StringName) -> String:
	var kit: StringName = StringName(String(what).get_slice(".", 0))
	var node: StringName = StringName(String(what).get_slice(".", 1))
	if node == KitRogue.NEW or KitPair.is_one(what):
		return ""
	var says: String = KitText.RUN_WITH % KitTree.words(kit, KitTree.NEEDS[node])[0] if KitTree.NEEDS.has(node) else KitText.NAMES[kit]
	return KitText.RUN_RARE % says if KitRogue.is_rare(what) else says


## How many people he has, and with how few it is over.
func _who_is_left(of: KitCycle.State, days: int = 0) -> void:
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(&"people", KitText.CYCLE_PEOPLE % thousands(of.people), MenuLook.HONOR))
	facts.add_child(MenuLook.label(KitText.RUN_LEAST % KitCycle.TUNING.run_people_least, 16, MenuLook.DIM))
	if days > 0:
		facts.add_child(MenuLook.fact(&"days", KitText.counted(KitText.RUN_DAYS % days)))


## Where he goes next: each place with what is harder there and what he gets for it.
func _ask_next(of: KitCycle.State) -> void:
	menu._open(&"cycle_next", "%s: %s" % [KitText.CYCLE_BACK[of.at], KitText.RUN_NEXT], "")
	menu._column.add_child(CyclePath.new(of, WIDE))
	_who_is_left(of, of.days_there())
	_build(of)
	menu._beside()
	menu._half = floorf((CARDS_WIDE - KitMenu.APART * (of.next.size() - 1)) / of.next.size())
	for i in of.next.size():
		var where: StringName = of.next[i]
		var place: Dictionary = KitText.station(StringName(String(where).get_slice(".", 0)))
		var twist: StringName = StringName(String(where).get_slice(".", 1))
		var words: Array = KitText.TWISTS[twist]
		menu._add_row(MenuLook.card(place.name, i + 1, Vector2(menu._half, NEXT_HIGH), place.icon, KitText.RUN_PLACES[StringName(String(where).get_slice(".", 0))], words[1], GAIN_ICONS[twist], KitLook.elite_gold() if twist != KitRogue.USUAL else MenuLook.DIM), func() -> void:
			KitRogue.go_to(of, where)
			go_on(of))
		if twist != KitRogue.USUAL:
			var harder: HBoxContainer = MenuLook.fact(TWIST_ICONS[twist], words[0], KitLook.foe_light())
			(harder.get_child(1) as Label).add_theme_font_size_override(&"font_size", MenuLook.LINE_SIZE)
			harder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			harder.position = Vector2(MenuLook.MARGIN, NEXT_HIGH - MenuLook.CARD_FOOT - 24.0)
			menu._rows[-1].add_child(harder)
	menu._into = menu._column
	_stop_row()
	menu._rows[0].grab_focus()


## What he has so far.
func _build(of: KitCycle.State) -> void:
	menu._column.add_child(KitBuild.new(of.kits, of.gains, of.ways))


## One lesson somebody writes down, for the next run.
func _ask_keeps(of: KitCycle.State) -> void:
	menu._open(&"cycle_keeps", KitText.RUN_KEEPS, KitText.RUN_KEEPS_LINE)
	_lesson_tiles(of, func(lesson: StringName) -> void:
		Meta.state().keep_lesson(lesson)
		of.lessons.clear()
		KitCycle.keep(of)
		_done(of), func(_lesson: StringName) -> bool: return true, false, KitCycle.LESSONS.filter(func(one: StringName) -> bool: return of.knows(one) > 0))
	menu._into = menu._column
	menu._rows[0].grab_focus()


## Before he is on Braize again.
func _ask_hold(of: KitCycle.State) -> void:
	menu._open(&"cycle_hold", KitText.CYCLE_TO_HOLD, "")
	menu._column.add_child(CyclePath.new(of, WIDE))
	_words(KitText.CYCLE_TO_HOLD_LINE)
	menu._row(KitText.CYCLE_GO_ON, "", MenuLook.HONOR, _go.bind(of), &"well")
	_stop_row()
	menu._rows[0].grab_focus()


func _ask_years(of: KitCycle.State) -> void:
	menu._open(&"cycle_years", KitText.counted(KitText.CYCLE_YEARS % of.years[-1]), "")
	menu._column.add_child(CyclePath.new(of, WIDE))
	_people(of, func(people: int) -> String:
		var gone: float = 1.0 if of.people == of.before else float(people - of.before) / (of.people - of.before)
		return KitText.counted(KitText.CYCLE_YEARS % roundi(of.years[-1] * gone)))
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(&"time", KitText.CYCLE_HELD % [of.held[-1] / 60, of.held[-1] % 60]))
	facts.add_child(MenuLook.fact(&"people", KitText.CYCLE_GROWN % [thousands(of.before), thousands(of.people)]))
	menu._row(KitText.CYCLE_NEXT, "", MenuLook.HONOR, func() -> void:
		KitCycle.next_return(of)
		go_on(of), &"roshar")
	_stop_row()
	menu._rows[0].grab_focus()


## All five are behind him.
func _done(of: KitCycle.State) -> void:
	var years: int = of.years.reduce(func(sum: int, one: int) -> int: return sum + one, 0)
	var through: bool = of.part == KitCycle.Part.DONE
	menu._open(&"cycle_done", KitText.CYCLE_DONE % thousands(of.people), (KitText.CYCLE_DONE_LINE if through else KitText.RUN_TOO_FEW) % thousands(years))
	menu._column.add_child(CyclePath.new(of, WIDE))
	if through and of.people >= Meta.state().cycle_best and Meta.state().cycle_times > 1:
		menu._column.add_child(MenuLook.label(KitText.CYCLE_DONE_BEST, 18, KitLook.elite_gold()))
	elif Meta.state().cycle_best > 0:
		menu._column.add_child(MenuLook.label(KitText.CYCLE_BEST % thousands(Meta.state().cycle_best), 16, MenuLook.DIM))
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(&"time", KitText.END_TIME % [int(of.seconds) / 60, int(of.seconds) % 60]))
	facts.add_child(MenuLook.fact(&"fell", KitText.END_KILLS % KitText.grouped(of.kills)))
	facts.add_child(MenuLook.fact(&"down", KitText.downs(of.downs)))
	if not of.ever.is_empty():
		facts = _facts()
	for kind in of.ever:
		facts.add_child(MenuLook.fact(kind, KitText.FUSED[kind][0]))
	if of.rogue:
		_build(of)
		menu.campaign.did(KitText.WORTH_PICKS, of.worth)
		level = mini(of.level + int(through), KitRogue.level_most())
		if level > of.level:
			menu._column.add_child(MenuLook.label(KitText.RUN_LEVEL_OPEN % level, 18, KitLook.elite_gold()))
		if not of.lessons.is_empty():
			menu._row(KitText.RUN_KEEPS, KitText.RUN_KEEPS_LINE, MenuLook.HONOR, _ask_keeps.bind(of), &"letters")
	menu._row(KitText.CYCLE_BEGIN, "", MenuLook.HONOR, _begin_anew, &"again")
	if not KitTree.tuning.on:
		menu._row(KitText.PAST_ROW, "", MenuLook.TEXT, menu.ask_past, &"roshar")
	menu._row(KitText.TO_START, "", MenuLook.TEXT, func() -> void:
		Meta.state().keep_cycle({})
		menu._start_over(), &"back")
	menu._rows[0].grab_focus()


# --- pieces of them ---------------------------------------------------------------

## Who there is now, as a row of them, and the title goes along with it. Once for each time
## he comes to that screen: after a lesson he picks there it stands as it is.
func _people(of: KitCycle.State, says: Callable) -> void:
	var here: String = "%d %d" % [of.at, of.part]
	var row := PeopleLeft.new(of.before, of.people, here == _counted)
	_counted = here
	var title := menu._column.get_child(0) as Label
	row.counted.connect(func(people: int) -> void: title.text = says.call(people))
	menu._column.add_child(row)


func _stop_row() -> void:
	menu._row(KitText.CYCLE_STOP, KitText.FINAL_STOP_LINE if KitTree.tuning.on else KitText.CYCLE_STOP_LINE, MenuLook.DIM, menu._start_over, &"back")


func _words(text: String) -> void:
	var words: Label = MenuLook.label(text, 16, MenuLook.TEXT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = WIDE
	menu._column.add_child(words)


func _facts() -> HBoxContainer:
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 26)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	menu._column.add_child(facts)
	return facts


## Two small lights in a tile's corner: known, and known well.
class LessonPips extends Control:
	var level: int

	func _init(of: int, tile: Vector2) -> void:
		level = of
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(tile.x - 30.0, 8.0)
		custom_minimum_size = Vector2(22.0, 10.0)

	func _draw() -> void:
		for i in KitCycle.WELL:
			var at := Rect2(i * 12.0, 0.0, 8.0, 8.0)
			draw_rect(at, MenuLook.HONOR if i < level else MenuLook.WAITS, i < level, -1.0 if i < level else 2.0)
