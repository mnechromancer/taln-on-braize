class_name SaidMenu
extends SettingsPage
## What Taln and Toa'uma have said (P2-79, spec v1.93): what he heard in this
## run, and every talk as far as they have told it, to go over again. A picture
## for each, a shadow where they haven't begun. Once he has given a memory up
## his own lines are gone from it, and they are back when it comes back.
## From the pause and from the stations screen.

const RUN := &"run"
const BESIDE := 5
const TILE := Vector2(66.0, 60.0)
const APART := 6
const PANE := Vector2(600.0, 520.0)
const BAR_HIGH := 4.0
const LINE_SIZE := 17
const GONE_LINE := ". . ."
## How far a press goes down, of what is seen, and the right stick in a second.
const A_PRESS := 0.8
const STICK_SPEED := 900.0
const STICK_FROM := 0.25

var run: KitRun

## What is shown on the right.
var shown: StringName = &""

var _title_of: Label
var _under: Label
var _scroll: ScrollContainer
var _text: VBoxContainer
var _heading: Label
var _bars: Dictionary[StringName, ColorRect] = {}
## The press that gave a tile the focus only shows it.
var _came_by_mouse: bool = false


func _title() -> String:
	return KitText.SAID_TITLE


func _hint() -> String:
	return KitText.SAID_HINT


## Whether there is anything to go over.
func has_any() -> bool:
	return run.story.tuning != null and (not run.story.talk.heard.is_empty() or KitTalkText.TOPICS.keys().any(func(id: StringName) -> bool: return not KitTalk.told_of(id).is_empty()))


func _build(column: VBoxContainer) -> void:
	var two := HBoxContainer.new()
	two.add_theme_constant_override(&"separation", 24)
	column.add_child(two)
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", APART)
	two.add_child(left)
	var wide: float = TILE.x * BESIDE + APART * (BESIDE - 1)
	_add(left, RUN, KitText.SAID_RUN, &"talk", wide)
	_tiles(left, KitTalkText.TOPICS.keys().filter(func(id: StringName) -> bool: return not KitTalkText.TOPICS[id].get("past", false)))
	_heading = MenuLook.label(KitText.PAST_ROW, 15, MenuLook.DIM)
	left.add_child(_heading)
	_tiles(left, KitTalkText.TOPICS.keys().filter(func(id: StringName) -> bool: return KitTalkText.TOPICS[id].get("past", false)))
	_add(left, BACK, UiText.SETTINGS_BACK, &"back", wide)
	for id in _rows:
		_rows[id].focus_entered.connect(_on_focus.bind(id))
	var pane := VBoxContainer.new()
	pane.custom_minimum_size = PANE
	pane.add_theme_constant_override(&"separation", 4)
	two.add_child(pane)
	_title_of = MenuLook.label("", 22, MenuLook.HONOR)
	pane.add_child(_title_of)
	_under = MenuLook.label("", 15, MenuLook.DIM)
	pane.add_child(_under)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6.0
	pane.add_child(gap)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.focus_mode = Control.FOCUS_NONE
	pane.add_child(_scroll)
	_text = VBoxContainer.new()
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_theme_constant_override(&"separation", 5)
	_scroll.add_child(_text)


func _tiles(into: Container, ids: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = BESIDE
	grid.add_theme_constant_override(&"h_separation", APART)
	grid.add_theme_constant_override(&"v_separation", APART)
	into.add_child(grid)
	for id: StringName in ids:
		var tile: Button = MenuLook.button("", TILE.x, KitText.talk_icon(id))
		tile.custom_minimum_size = TILE
		var icon: KitIcon = tile.get_meta(&"icon")
		icon.position.x = roundf((TILE.x - icon.custom_minimum_size.x) * 0.5)
		tile.pressed.connect(func() -> void: change(id, 1))
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.position = Vector2(0.0, TILE.y - BAR_HIGH)
		bar.size = Vector2(0.0, BAR_HIGH)
		tile.add_child(bar)
		grid.add_child(tile)
		_rows[id] = tile
		_names[id] = KitText.talk_name(id)
		_bars[id] = bar


func _is_there(id: StringName) -> bool:
	if id == RUN:
		return not run.story.talk.heard.is_empty()
	return not KitTalkText.TOPICS[id].get("past", false) or run.story.tuning.past_on


func open() -> void:
	shown = &""
	super.open()
	# What they were at last, where nothing was said in this run.
	if not _rows[RUN].visible:
		var at: StringName = Meta.state().talk_topic
		_rows[at if _rows.has(at) else KitTalkText.TOPICS.keys()[0]].grab_focus()


func _write() -> void:
	super._write()
	_heading.visible = run.story.tuning.past_on
	for id in _bars:
		var told: int = Meta.state().talk_told.get(id, 0)
		var icon: KitIcon = _rows[id].get_meta(&"icon")
		var gone: bool = Meta.state().forgotten().has(id)
		icon.modulate = Color(0.0, 0.0, 0.0, 0.55) if KitTalk.told_of(id).is_empty() else Color(1.0, 1.0, 1.0, 0.35 if gone else 1.0)
		_bars[id].size.x = roundf(TILE.x * told / KitTalkText.pieces(id).size())
		_bars[id].color = MenuLook.WAITS if gone else MenuLook.HONOR


func _on_focus(id: StringName) -> void:
	if id == BACK:
		return
	_came_by_mouse = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	show_one(id)


## A press on what is shown goes further down, and from the end to the top.
func change(id: StringName, by: int) -> void:
	if id == BACK:
		close()
	elif shown != id:
		show_one(id)
	elif _came_by_mouse:
		_came_by_mouse = false
	else:
		further(by)


func further(by: int) -> void:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	var last: float = bar.max_value - bar.page
	if by > 0 and _scroll.scroll_vertical >= last - 1.0:
		_scroll.scroll_vertical = 0
	else:
		_scroll.scroll_vertical = int(clampf(_scroll.scroll_vertical + by * bar.page * A_PRESS, 0.0, last))


func show_one(id: StringName) -> void:
	shown = id
	for old: Node in _text.get_children():
		_text.remove_child(old)
		old.queue_free()
	var said: Array = run.story.talk.heard if id == RUN else KitTalk.told_of(id)
	var gone: bool = id != RUN and Meta.state().forgotten().has(id)
	_title_of.text = KitText.SAID_NOT_YET if said.is_empty() else _names[id]
	_under.text = ""
	if gone:
		_under.text = KitText.SAID_GONE
	elif id != RUN and not said.is_empty():
		_under.text = KitText.SAID_ALL if KitTalk.is_told(id) else KitText.SAID_MORE
	for i in said.size():
		if i > 0:
			var gap := Control.new()
			gap.custom_minimum_size.y = 14.0
			_text.add_child(gap)
		_piece(said[i], gone)
	_scroll.scroll_vertical = 0
	if id == RUN:
		# The last they said is what he wants to see again.
		await get_tree().process_frame
		await get_tree().process_frame
		if shown == RUN:
			_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _piece(piece: Array, gone: bool) -> void:
	var before: StringName = &""
	for line: Array in piece:
		var his: bool = line[0] == KitTalkText.TALN
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var face: Control = Control.new()
		if line[0] != before:
			face = KitIcons.image(&"taln_far" if his and gone else KitHud.face_of(line[0]), 1)
		face.custom_minimum_size.x = KitIcons.texture(&"taln").region.size.x
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		before = line[0]
		row.add_child(face)
		var words: Label = MenuLook.label(GONE_LINE if his and gone else line[1], LINE_SIZE, MenuLook.DIM if his and gone else (MenuLook.SAID if his else MenuLook.HONOR))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		_text.add_child(row)


## The words on the right, for checks.
func texts() -> Array[String]:
	var out: Array[String] = []
	for row: Node in _text.get_children():
		if row is HBoxContainer:
			out.append((row.get_child(1) as Label).text)
	return out


func _process(delta: float) -> void:
	if not is_open:
		return
	for pad in Input.get_connected_joypads():
		var by: float = Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y)
		if absf(by) > STICK_FROM:
			_scroll.scroll_vertical += int(by * STICK_SPEED * KitClock.real_delta(delta))


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		# From one picture to the next, as the arrows go.
		return
	if event.is_action_pressed("ui_page_down", true) or event.is_action_pressed("ui_page_up", true):
		further(1 if event.is_action_pressed("ui_page_down", true) else -1)
		get_viewport().set_input_as_handled()
		return
	super._input(event)
