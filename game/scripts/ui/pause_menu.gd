class_name PauseMenu
extends CanvasLayer
## The pause (spec v1.52), on every map: Esc, P or the pad's Start stops the
## game and shows Go on, Report a bug, Settings, Controller, how much they talk
## and what they have said (at a station of his story), Start over and Quit. The same button
## goes on again. Pressed while the game can't stop (the Return, a Welcome or
## Catalyze window, the breaker's fall) it stops as soon as that is over, or
## not at all if pressed again first. Under another paused menu it does
## nothing: the game stands still already. Start over and Quit take two
## presses, since both throw the run away. F1 opens the report from anywhere
## the game stands still or can. The station makes one of these.

signal opened
signal closed

const WIDTH := 360.0
const SHADE := 0.45
## What is different here, beside the rows, at his stations and on Roshar (P2-133).
const HERE_WIDTH := 400.0
## With more than so many things there is only what each takes, or it is too high.
const HERE_LINES := 4
## From so many on they stand in two columns, so that his buttons have room below.
const HERE_TWO := 5
const HERE_APART := 28
const ICONS: Dictionary[StringName, StringName] = {
	&"go_on": &"go_on", &"practice": &"they", &"back_to": &"story", &"report": &"report", &"settings": &"settings", &"controller": &"controller", &"talk": &"talk", &"said": &"said",
	&"start_over": &"again", &"to_start": &"back", &"quit": &"quit",
}
## By MetaState.talk_much.
const TALK_ICONS: Array[StringName] = [&"talk", &"calls", &"silent"]

@export var tuning: ReportTuning = preload("res://data/tuning/report_tuning.tres")

var station: GrayboxStation
var taln: Taln
var catalysis: Catalysis
var report: BugReport
## The Controller page; its row is there on the four-kit run, with one plugged in.
var controller: PadMenu
## The Settings page, on the four-kit run; the start screen opens this one too.
var settings: SettingsMenu

## What they have said, where they talk; the stations screen opens this one too.
var said: SaidMenu

var is_open: bool = false
## Asked for while the game couldn't stop.
var pending: bool = false

var _cover: ColorRect
var _rows: Dictionary[StringName, Button] = {}
var _here: VBoxContainer
## What each of his buttons does, under it.
var _buttons: KitButtons
var _beside: VBoxContainer
## The row that waits for its second press, and for how long yet.
var _armed: StringName = &""
var _armed_left: float = 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_cover.visible = false
	report = BugReport.new()
	report.name = "BugReport"
	report.tuning = tuning
	report.station = station
	add_child(report)
	report.closed.connect(func() -> void:
		if is_open:
			_rows[&"report"].grab_focus())
	controller = PadMenu.new()
	controller.name = "Controller"
	add_child(controller)
	controller.closed.connect(func() -> void:
		if settings.is_open:
			settings.come_back(&"controller")
		elif is_open:
			_rows[&"controller"].grab_focus())
	settings = SettingsMenu.new()
	settings.name = "Settings"
	settings.controller = controller
	settings.picture = PictureMenu.new()
	settings.picture.name = "Picture"
	settings.picture.closed.connect(settings.come_back.bind(&"picture"))
	add_child(settings.picture)
	settings.keys = KeysMenu.new()
	settings.keys.name = "Keys"
	settings.keys.closed.connect(settings.come_back.bind(&"keys"))
	add_child(settings.keys)
	settings.sound = SoundMenu.new()
	settings.sound.name = "Sound"
	settings.sound.closed.connect(settings.come_back.bind(&"sound"))
	add_child(settings.sound)
	add_child(settings)
	settings.closed.connect(func() -> void:
		if is_open:
			_rows[&"settings"].grab_focus())
	if station is KitRun:
		said = SaidMenu.new()
		said.name = "Said"
		said.run = station as KitRun
		add_child(said)
		said.closed.connect(func() -> void:
			if is_open:
				_rows[&"said"].grab_focus())


func _process(delta: float) -> void:
	# A page of its own has the screen to itself: rows half under it only confuse.
	_cover.modulate.a = 0.0 if has_page() else 1.0
	if _armed_left > 0.0:
		_armed_left -= delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
		if _armed_left <= 0.0:
			_disarm()
	if pending and not get_tree().paused and can_open():
		open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		looks_away()


## He has gone to another window in the middle of a run: it stops, as if he had
## pressed Esc, and nobody strikes him in the meantime (P2-127).
func looks_away() -> void:
	var run: KitRun = station as KitRun
	if run and is_inside_tree() and run.hands.by_player and run.hand and not run.over and not is_open and not get_tree().paused and not _has_menu():
		pending = true


func _unhandled_input(event: InputEvent) -> void:
	if has_page() or settings.is_behind():
		return
	if is_open and KitPad.is_back(event):
		close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if is_open:
			close()
		elif get_tree().paused or _has_menu():
			return
		elif can_open():
			open()
		else:
			# Left for whatever is running: any press may cut it short.
			pending = not pending
			return
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("report_bug") and (get_tree().paused or can_open()):
		report.open()
		get_viewport().set_input_as_handled()


## A screen of KitMenu's stands there while the world goes on behind it (KitDays).
func _has_menu() -> bool:
	var run: KitRun = station as KitRun
	return run != null and run.cycle != null and run.cycle.days != null


## One of the pages its rows lead to lies over it.
func has_page() -> bool:
	return report.is_open or settings.is_open or controller.is_open or (said != null and said.is_open)


## False while something runs that doesn't stop with the game.
func can_open() -> bool:
	return not get_tree().paused and not _has_menu() and not taln.frozen and catalysis.state == Catalysis.State.IDLE \
			and Cycle.director().outcome == Cycle.Outcome.NONE


func open() -> void:
	pending = false
	is_open = true
	_disarm()
	_rows[&"settings"].visible = station is KitRun
	_rows[&"practice"].visible = station is KitRun and (station as KitRun).practice.on
	_show_practice()
	_rows[&"to_start"].visible = station is KitRun and not _rows[&"practice"].visible
	_rows[&"controller"].visible = station is KitRun and KitPad.is_there()
	_rows[&"talk"].visible = station is KitRun and (station as KitRun).story.is_on()
	_rows[&"said"].visible = _rows[&"talk"].visible and said.has_any()
	_show_talk()
	_show_here()
	if station is KitRun:
		_buttons.show_now(station as KitRun)
	_beside.visible = _here.visible or _buttons.visible
	UiSounds.play(&"ui_press", self)
	_cover.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rows[&"go_on"].grab_focus()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_disarm()
	UiSounds.play(&"ui_back", self)
	_cover.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## Nothing ends there that he would miss: one press goes to the start screen, or to the
## station he came from (P2-151).
func _show_practice() -> void:
	var on: bool = _rows[&"practice"].visible
	var from: StringName = KitPractice.back_to if on else &""
	_rows[&"back_to"].visible = from != &""
	if from != &"":
		_rows[&"back_to"].text = UiText.PAUSE_ROWS[&"back_to"] % KitText.STATIONS[from].name
		MenuLook.set_icon(_rows[&"back_to"], KitText.STATIONS[from].icon)
	_rows[&"start_over"].text = _called(&"start_over")
	_rows[&"start_over"].visible = on or not _goes_on_from_it()
	MenuLook.set_icon(_rows[&"start_over"], &"back" if on else ICONS[&"start_over"])


## One fight of many, and what comes of it counts: nobody begins it again until it suits him.
func _goes_on_from_it() -> bool:
	var run := station as KitRun
	return run != null and (run.story.final != null or (run.cycle != null and run.cycle.state.rogue))


func _called(id: StringName) -> String:
	return KitText.TO_START if id == &"start_over" and _rows[&"practice"].visible else UiText.PAUSE_ROWS[id]


## Presses a row: go_on, practice, back_to, report, settings, controller, talk, said, start_over, to_start or quit.
func press(id: StringName) -> void:
	match id:
		&"go_on":
			close()
		&"practice":
			close()
			(station.get_node(^"KitMenu") as KitMenu).ask_practice()
		&"back_to":
			close()
			(station.get_node(^"KitMenu") as KitMenu).back_to_station()
		&"report":
			_disarm()
			report.open()
		&"settings":
			_disarm()
			settings.open()
		&"controller":
			_disarm()
			controller.open()
		&"said":
			_disarm()
			said.open()
		&"talk":
			_disarm()
			Meta.state().set_talk_much((Meta.state().talk_much + 1) % KitText.TALK_ROWS.size())
			_show_talk()
		_:
			if _armed != id and not (id == &"start_over" and _rows[&"practice"].visible):
				_disarm()
				_armed = id
				_armed_left = tuning.arm_seconds
				_rows[id].text = UiText.PAUSE_AGAIN % UiText.PAUSE_ROWS[id]
			elif id == &"quit":
				get_tree().quit()
			else:
				_leave(id == &"start_over" and not _rows[&"practice"].visible)


## Ends this run. again: with the same one from its beginning, or to the start screen.
func _leave(again: bool) -> void:
	close()
	if not station is KitRun:
		Cycle.director().begin_next_cycle(0, true)
	elif again:
		(station.get_node(^"KitMenu") as KitMenu).go_again()
	else:
		(station as KitRun).leave()


func _show_talk() -> void:
	_rows[&"talk"].text = KitText.TALK_ROWS[Meta.state().talk_much]
	MenuLook.set_icon(_rows[&"talk"], TALK_ICONS[Meta.state().talk_much])


## Where he is, and everything he goes without there: on the whole way that is a lot
## to keep in mind, and the HUD has only small pictures of it.
func _show_here() -> void:
	for old: Node in _here.get_children():
		_here.remove_child(old)
		old.queue_free()
	var story: KitStory = (station as KitRun).story if station is KitRun else null
	var cycle: KitCycle = (station as KitRun).cycle if station is KitRun else null
	_here.visible = story != null and (story.is_on() or cycle != null)
	if not _here.visible:
		return
	if cycle and cycle.is_hold():
		_here.add_child(MenuLook.title(KitText.CYCLE_TO_HOLD, 2, MenuLook.HONOR))
		_here.add_child(_thing(&"well", KitText.HOLD_CARD[0], KitText.HOLD_CARD[1]))
		return
	var about: Dictionary = KitText.station(story.station.id)
	var place := HBoxContainer.new()
	place.add_theme_constant_override(&"separation", 14)
	place.add_child(MenuLook.title(about.name, 2, MenuLook.HONOR))
	if story.march:
		place.add_child(MenuLook.label(KitText.HERE_WAY % (story.march.state.at + 1), 15, MenuLook.TEXT))
	_here.add_child(place)
	_here.add_child(_thing(about.icon, "" if story.is_past() else KitText.TAKES[story.station.id], about.rule))
	if story.chapter and story.chapter.twice:
		_here.add_child(_thing(&"they", KitText.TWICE_TITLE, KitText.TWICE_HERE if story.chapter.before & KitTree.Point.TWICE == 0 else ""))
	var more: Array[KitStation] = story.without.filter(func(one: KitStation) -> bool: return one != story.station)
	var known: Array[StringName] = KitCycle.LESSONS.filter(func(one: StringName) -> bool: return cycle != null and cycle.level(one) > 0)
	var into: Container = _here
	if maxi(more.size(), known.size()) >= HERE_TWO:
		into = GridContainer.new()
		(into as GridContainer).columns = 2
		into.add_theme_constant_override(&"h_separation", 18)
		into.add_theme_constant_override(&"v_separation", 5)
		_here.add_child(into)
	var thief: String = (station as KitRun).thief.told()
	if not thief.is_empty():
		_here.add_child(_thing(&"plate", "", thief))
	for one in known:
		into.add_child(_thing(one, KitText.LESSONS[one][0], KitText.LESSONS[one][cycle.level(one)] if known.size() < HERE_LINES else ""))
	for one in more:
		into.add_child(_thing(KitText.STATIONS[one.id].icon, KitText.TAKES[one.id], KitText.ALSO[one.id][1] if more.size() < HERE_LINES else ""))


func _thing(icon: StringName, called: String, line: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var picture: KitIcon = KitIcons.image(icon, 2)
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	if not called.is_empty():
		words.add_child(MenuLook.label(called, 16, MenuLook.SAID))
	if line.is_empty():
		row.add_child(words)
		return row
	var about: Label = MenuLook.label(line, 14, MenuLook.TEXT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = HERE_WIDTH - picture.custom_minimum_size.x - 12.0
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(about)
	row.add_child(words)
	return row


## What the rows say, in order (for checks).
func row_texts() -> Array[String]:
	var texts: Array[String] = []
	for id in _rows:
		if _rows[id].visible:
			texts.append(_rows[id].text)
	return texts


func _disarm() -> void:
	if _armed != &"":
		_rows[_armed].text = UiText.PAUSE_ROWS[_armed]
	_armed = &""
	_armed_left = 0.0


func _build() -> void:
	var column: VBoxContainer = MenuLook.panel(self, SHADE)
	_cover = MenuLook.cover_of(column)
	var both := HBoxContainer.new()
	both.add_theme_constant_override(&"separation", HERE_APART)
	column.add_child(both)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 12)
	both.add_child(rows)
	rows.add_child(MenuLook.title(UiText.PAUSE_TITLE, 2, MenuLook.HONOR))
	_here = VBoxContainer.new()
	_here.add_theme_constant_override(&"separation", 9)
	_beside = VBoxContainer.new()
	_beside.add_theme_constant_override(&"separation", 16)
	both.add_child(_beside)
	_beside.add_child(_here)
	_buttons = KitButtons.new()
	_beside.add_child(_buttons)
	for id: StringName in UiText.PAUSE_ROWS:
		var row: Button = MenuLook.button(UiText.PAUSE_ROWS[id], WIDTH, ICONS[id])
		row.pressed.connect(press.bind(id))
		rows.add_child(row)
		_rows[id] = row
	_rows[&"settings"].visible = false
	_rows[&"practice"].visible = false
	_rows[&"back_to"].visible = false
	_rows[&"to_start"].visible = false
	_rows[&"controller"].visible = false
	_rows[&"talk"].visible = false
	_rows[&"said"].visible = false
	_here.visible = false
	_buttons.visible = false
	_beside.visible = false
	column.add_child(MenuLook.label(UiText.PAUSE_HINT, 13, MenuLook.TEXT))
