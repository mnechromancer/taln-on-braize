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
const ICONS: Dictionary[StringName, StringName] = {
	&"go_on": &"go_on", &"report": &"report", &"settings": &"settings", &"controller": &"controller", &"talk": &"talk", &"said": &"said",
	&"start_over": &"again", &"quit": &"quit",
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
	if run and is_inside_tree() and run.hands.by_player and run.hand and not run.over and not is_open and not get_tree().paused:
		pending = true


func _unhandled_input(event: InputEvent) -> void:
	if report.is_open or settings.is_open or settings.is_behind() or (said and said.is_open):
		return
	if is_open and KitPad.is_back(event):
		close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if is_open:
			close()
		elif get_tree().paused:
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


## False while something runs that doesn't stop with the game.
func can_open() -> bool:
	return not get_tree().paused and not taln.frozen and catalysis.state == Catalysis.State.IDLE \
			and Cycle.director().outcome == Cycle.Outcome.NONE


func open() -> void:
	pending = false
	is_open = true
	_disarm()
	_rows[&"settings"].visible = station is KitRun
	_rows[&"controller"].visible = station is KitRun and KitPad.is_there()
	_rows[&"talk"].visible = station is KitRun and (station as KitRun).story.is_on()
	_rows[&"said"].visible = _rows[&"talk"].visible and said.has_any()
	_show_talk()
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


## Presses a row: go_on, report, settings, controller, talk, said, start_over or quit.
func press(id: StringName) -> void:
	match id:
		&"go_on":
			close()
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
			if _armed != id:
				_disarm()
				_armed = id
				_armed_left = tuning.arm_seconds
				_rows[id].text = UiText.PAUSE_AGAIN % UiText.PAUSE_ROWS[id]
			elif id == &"start_over":
				close()
				Cycle.director().begin_next_cycle(0, true)
			else:
				get_tree().quit()


func _show_talk() -> void:
	_rows[&"talk"].text = KitText.TALK_ROWS[Meta.state().talk_much]
	MenuLook.set_icon(_rows[&"talk"], TALK_ICONS[Meta.state().talk_much])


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
	column.add_child(MenuLook.title(UiText.PAUSE_TITLE, 2, MenuLook.HONOR))
	for id: StringName in UiText.PAUSE_ROWS:
		var row: Button = MenuLook.button(UiText.PAUSE_ROWS[id], WIDTH, ICONS[id])
		row.pressed.connect(press.bind(id))
		column.add_child(row)
		_rows[id] = row
	_rows[&"settings"].visible = false
	_rows[&"controller"].visible = false
	_rows[&"talk"].visible = false
	_rows[&"said"].visible = false
	column.add_child(MenuLook.label(UiText.PAUSE_HINT, 13, MenuLook.TEXT))
