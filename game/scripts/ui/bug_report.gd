class_name BugReport
extends CanvasLayer
## The bug report (spec v1.52): a box for the player's words, what goes with
## them (ReportFacts) shown before it is sent, and Send. The address in
## ReportTuning files it as an issue only the maker can see, and the form says so.
## It opens over the pause menu or over any other paused menu, and gives the
## game, the mouse and the focus back as they were. What was written stays
## until it has been sent, through closing the form and starting over.

signal opened
signal closed
## The answer to a send: the HTTP code, or 0 where none came.
signal answered(code: int)

enum State { WRITING, SENDING, SENT }

const WIDTH := 620.0
const GAP := 12
const SHADE := 0.75
const HTTP_OK := 200
const HTTP_TOO_MANY := 429

static var draft: String = ""

var tuning: ReportTuning
var station: GrayboxStation

var is_open: bool = false
var state: State = State.WRITING
## What will be sent with the words, gathered as the form opens.
var facts: Dictionary[String, Variant] = {}

var _paused_before: bool = false
var _mouse_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _focus_before: Control
var _cover: ColorRect
var _text: TextEdit
var _facts: Label
var _said: Label
var _send: Button
var _back: Button
var _http: HTTPRequest


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = tuning.timeout
	_http.request_completed.connect(_on_answer)
	add_child(_http)
	_build()
	_cover.visible = false


## Keys the text box didn't take: Esc goes back, Ctrl+Enter sends, and no
## other reaches the menu underneath.
func _shortcut_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel") or KitPad.is_back(event):
		close()
	get_viewport().set_input_as_handled()


func open() -> void:
	if is_open:
		return
	is_open = true
	if state == State.SENT:
		state = State.WRITING
	facts = ReportFacts.gather(station)
	_facts.text = UiText.report_facts(facts)
	_paused_before = get_tree().paused
	_mouse_before = Input.mouse_mode
	_focus_before = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_cover.visible = true
	_text.text = draft
	_said.text = ""
	_refresh()
	_text.grab_focus()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_cover.visible = false
	get_tree().paused = _paused_before
	Input.mouse_mode = _mouse_before
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	closed.emit()


## True while there is something to send and nothing on its way.
func can_send() -> bool:
	return state == State.WRITING and not draft.strip_edges().is_empty() and draft.length() <= tuning.max_letters


func send() -> bool:
	if not can_send():
		return false
	var body: String = JSON.stringify({"game": tuning.game, "text": draft.strip_edges(), "facts": facts})
	if _http.request(tuning.url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body) != OK:
		_on_answer(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])
		return false
	state = State.SENDING
	_said.text = UiText.REPORT_SENDING
	_refresh()
	return true


## What the form says about the last send.
func said() -> String:
	return _said.text


func _on_answer(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var answer: int = code if result == HTTPRequest.RESULT_SUCCESS else 0
	if answer == HTTP_OK:
		state = State.SENT
		draft = ""
		_text.text = ""
		_said.text = UiText.REPORT_SENT
	else:
		state = State.WRITING
		_said.text = UiText.REPORT_TOO_MANY if answer == HTTP_TOO_MANY else UiText.REPORT_NOT_SENT
	_refresh()
	if is_open and state == State.SENT:
		_back.grab_focus()
	answered.emit(answer)


func _on_typed() -> void:
	draft = _text.text
	if state == State.SENT:
		state = State.WRITING
	var over: int = draft.length() - tuning.max_letters
	_said.text = UiText.REPORT_TOO_LONG % over if over > 0 else ""
	_refresh()


func _refresh() -> void:
	_text.editable = state != State.SENDING
	_send.disabled = not can_send()


func _on_text_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.is_command_or_control_pressed() \
			and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_text.accept_event()
		send()
	elif event.is_action_pressed("ui_focus_next", false, true):
		# Tab goes on to Send; a report has no use for tabs.
		_text.accept_event()
		(_back if _send.disabled else _send).grab_focus()


func _build() -> void:
	var column: VBoxContainer = MenuLook.panel(self, SHADE)
	_cover = MenuLook.cover_of(column)
	column.add_child(MenuLook.label(UiText.REPORT_TITLE, 30, MenuLook.HONOR))
	column.add_child(MenuLook.label(UiText.REPORT_WHERE, 16, MenuLook.TEXT))
	_text = TextEdit.new()
	_text.placeholder_text = UiText.REPORT_PLACEHOLDER
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.custom_minimum_size = Vector2(WIDTH, 170.0)
	_text.add_theme_font_size_override(&"font_size", 18)
	_text.add_theme_stylebox_override(&"focus", MenuLook.lit())
	_text.text_changed.connect(_on_typed)
	_text.gui_input.connect(_on_text_input)
	column.add_child(_text)
	column.add_child(MenuLook.label(UiText.REPORT_FACTS, 13, MenuLook.TEXT))
	_facts = MenuLook.label("", 13, MenuLook.DIM)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.custom_minimum_size.x = WIDTH
	column.add_child(_facts)
	_said = MenuLook.label("", 16, MenuLook.HONOR)
	_said.custom_minimum_size = Vector2(WIDTH, 24.0)
	column.add_child(_said)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", GAP)
	column.add_child(row)
	_send = MenuLook.button(UiText.REPORT_SEND, (WIDTH - GAP) * 0.5)
	_send.pressed.connect(send)
	row.add_child(_send)
	_back = MenuLook.button(UiText.REPORT_BACK, (WIDTH - GAP) * 0.5)
	_back.pressed.connect(close)
	row.add_child(_back)
	# The focus stays in the form: the menu underneath has rows of its own.
	for pair: Array in [[_text, _send, _back], [_send, _back, _text], [_back, _text, _send]]:
		var control: Control = pair[0]
		control.focus_next = control.get_path_to(pair[1])
		control.focus_previous = control.get_path_to(pair[2])
	for button: Button in [_send, _back]:
		button.focus_neighbor_top = button.get_path_to(_text)
		button.focus_neighbor_bottom = NodePath(".")
	_send.focus_neighbor_left = NodePath(".")
	_send.focus_neighbor_right = _send.get_path_to(_back)
	_back.focus_neighbor_left = _back.get_path_to(_send)
	_back.focus_neighbor_right = NodePath(".")
