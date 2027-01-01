class_name KitTreeScreen
extends RefCounted
## The screen with his four kits and what he can put points into (P2-176, KitTree): a
## column for each, from its first abilities down to the one big thing at its foot. A
## press takes what he looks at, or gives it back once he has all of it. In the middle
## of a run he only takes: what he buys there is his at once.
##
## It stands in KitMenu's column, and its squares are rows of KitMenu's like any other.

const WIDE := 1120.0
const COLUMN := 272.0
const SQUARE := 54.0
const BETWEEN := 8
const PIP := 6.0
const ABOUT_HIGH := 78.0
const STEP_HIGH := 18.0
const STEP_TEXT := 13

## After he has tried something out the start screen goes straight on to his kits.
static var comes_back: bool = false

var menu: KitMenu

var _in_run: bool = false
var _about_icon: KitIcon
var _about_name: Label
var _about_line: Label
var _about_cost: Label


func _init(of: KitMenu) -> void:
	menu = of


func open(back: Callable, on: StringName = &"") -> void:
	var run: KitRun = menu.run
	_in_run = run.hand != null and not run.over
	if _in_run:
		run.hand.let_go()
	menu._open(&"tree", KitText.TREE, "")
	var left: int = KitTree.points_left()
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 26)
	if KitTree.on_trial:
		facts.add_child(MenuLook.fact(&"points", KitText.TRY_FREE, MenuLook.HONOR))
		if KitTree.trial_lacks() > 0 or not KitTree.trial_fits():
			facts.add_child(MenuLook.label(KitText.counted(KitText.TRY_SHORT % KitTree.trial_lacks()) if KitTree.trial_lacks() > 0 else KitText.TRY_ROWS, 17, MenuLook.DIM))
	else:
		facts.add_child(MenuLook.fact(&"points", KitText.counted(KitText.TREE_LEFT % left), MenuLook.HONOR if left > 0 else MenuLook.DIM))
	facts.add_child(MenuLook.label(KitText.TREE_PIPS, MenuLook.LINE_SIZE, MenuLook.DIM))
	menu._column.add_child(facts)
	var all := HBoxContainer.new()
	all.add_theme_constant_override(&"separation", KitMenu.APART)
	menu._column.add_child(all)
	var has: Array[StringName] = kits()
	var here: int = -1
	for kit in KitTree.KITS:
		var column: Column = Column.new(run.kit(kit).color(), has.has(kit))
		all.add_child(column)
		var head := HBoxContainer.new()
		head.add_theme_constant_override(&"separation", 10)
		var picture: KitIcon = KitIcons.image(kit, 2)
		picture.modulate = Color.WHITE if has.has(kit) else Color(0.35, 0.35, 0.35)
		head.add_child(picture)
		head.add_child(MenuLook.title(KitText.NAMES[kit], 2, run.kit(kit).color() if has.has(kit) else MenuLook.DIM))
		column.rows.add_child(head)
		if has.has(kit):
			var into: Label = MenuLook.label(KitText.counted(KitText.TREE_IN % KitTree.spent(kit)), MenuLook.LINE_SIZE, MenuLook.DIM)
			into.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			into.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			head.add_child(into)
		for row: Array in KitTree.ROWS[kit]:
			if row != KitTree.ROWS[kit][0]:
				column.rows.add_child(_step_to(kit, KitTree.ROWS[kit].find(row), has.has(kit)))
			var line := HBoxContainer.new()
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_theme_constant_override(&"separation", BETWEEN)
			column.rows.add_child(line)
			for node: StringName in row:
				if KitTree.key(kit, node) == on:
					here = menu._rows.size()
				line.add_child(_square(kit, node, has.has(kit), back))
				if here < 0 and has.has(kit) and KitTree.can_buy(kit, node) and (run.hand == null or kit == run.hand.id or not _in_run):
					here = menu._rows.size() - 1
	_build_about()
	menu._into = menu._column
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", KitMenu.APART)
	menu._column.add_child(foot)
	menu._into = foot
	var rows: int = 4 if KitTree.on_trial else 1 if _in_run else 2 + int(KitPractice.tuning.on)
	menu._half = floorf((WIDE - KitMenu.APART * (rows - 1)) / rows)
	if KitTree.on_trial:
		menu._row(KitText.TREE_ON, "", MenuLook.HONOR, back, &"back")
	if KitTree.on_trial or not _in_run:
		menu._row(KitText.TREE_ALL_BACK, "", MenuLook.TEXT, func() -> void:
			KitTree.take_all_back()
			_gives()
			open(back), &"again")
		menu._rows[-1].disabled = KitTree.spent_all() == 0
	if KitTree.on_trial:
		menu._row(KitText.TRY_KEEP, "", MenuLook.TEXT, func() -> void:
			if KitTree.keep_trial():
				_done_trying(), &"points")
		menu._rows[-1].disabled = KitTree.trial_lacks() > 0 or not KitTree.trial_fits() or KitTree.trial == Meta.state().tree
		menu._row(KitText.TRY_DONE, "", MenuLook.DIM, _done_trying, &"tree")
	else:
		if not _in_run and KitPractice.tuning.on:
			menu._row(KitText.TRY, "", MenuLook.TEXT, _try_out, &"they")
		menu._row(KitText.TREE_ON if _in_run else KitText.BACK, "", MenuLook.HONOR if _in_run else MenuLook.DIM, back, &"back")
	# No number on a square: there are more than nine, and it is its picture that counts.
	menu._rows[here if here >= 0 else -1].grab_focus()


## To the practice ground with everything for nothing.
func _try_out() -> void:
	KitTree.begin_trial()
	menu._practise(KitPractice.CROWD)


func _done_trying() -> void:
	KitTree.end_trial()
	comes_back = true
	menu._start_over()


## What he has just taken or given back is so in his hands at once.
func _gives() -> void:
	if KitTree.on_trial:
		for id in kits():
			KitTree.give(menu.run.kit(id), KitTalk.steps_of(id))
	elif _in_run and menu.run.story.chapter:
		menu.run.story.chapter.give_more()


## Those he has come to. In the middle of a run, those he has with him.
func kits() -> Array[StringName]:
	var out: Array[StringName] = menu.run.story.kits_held()
	if _in_run:
		for kit in menu.run.owned_kits():
			if not out.has(kit.id):
				out.append(kit.id)
		return out
	if out.is_empty():
		out.append(&"meteor")
	# One he came to in a run that closed: his points are in it, so he sees them.
	for kit in KitTree.KITS:
		if not out.has(kit) and KitTree.spent(kit) > 0:
			out.append(kit)
	return out


## What stands between two rows: a lock and how many points more, or a line once the next
## one is open (P2-181).
func _step_to(kit: StringName, row: int, has_kit: bool) -> Control:
	var more: int = KitTree.tuning.rows[row] - KitTree.spent(kit, row)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.custom_minimum_size.y = STEP_HIGH
	if not has_kit or KitTree.on_trial or more <= 0:
		var thread := ColorRect.new()
		thread.color = Color(menu.run.kit(kit).color(), 0.45) if has_kit else MenuLook.WAITS
		thread.custom_minimum_size = Vector2(2.0, STEP_HIGH)
		line.add_child(thread)
		return line
	line.add_theme_constant_override(&"separation", 6)
	var lock: KitIcon = KitIcons.image(&"shut", 1)
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(lock)
	line.add_child(MenuLook.label(KitText.counted(KitText.TREE_MORE % more), STEP_TEXT, MenuLook.DIM))
	return line


func _square(kit: StringName, node: StringName, has_kit: bool, back: Callable) -> Button:
	var made := Square.new(kit, node, menu.run.kit(kit).color(), has_kit)
	var index: int = menu._rows.size()
	made.pressed.connect(func() -> void: menu.press(index))
	menu._rows.append(made)
	menu._answers.append(_press.bind(kit, node, back))
	for looks: Signal in [made.focus_entered, made.mouse_entered]:
		looks.connect(_tell.bind(kit, node, has_kit))
	if not _in_run or KitTree.on_trial:
		made.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT and KitTree.take_back(kit, node):
				UiSounds.press(made)
				_gives()
				open(back, KitTree.key(kit, node)))
	return made


func _press(kit: StringName, node: StringName, back: Callable) -> void:
	if kits().has(kit):
		if KitTree.buy(kit, node):
			_gives()
		elif (not _in_run or KitTree.on_trial) and KitTree.rank(kit, node) >= KitTree.most(node) and KitTree.take_back(kit, node):
			_gives()
	open(back, KitTree.key(kit, node))


# --- what it says about the one he looks at ----------------------------------------

func _build_about() -> void:
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(WIDE, ABOUT_HIGH)
	plate.add_theme_stylebox_override(&"panel", MenuLook._flat(MenuLook.ROW, 14.0))
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	plate.add_child(line)
	_about_icon = KitIcons.image(&"points", 3)
	line.add_child(_about_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	_about_name = MenuLook.title("", 2, MenuLook.HONOR)
	words.add_child(_about_name)
	_about_line = MenuLook.label("", 16, MenuLook.SAID)
	words.add_child(_about_line)
	_about_cost = MenuLook.label("", 16, MenuLook.TEXT)
	_about_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_about_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_about_cost.custom_minimum_size.x = 290.0
	_about_cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(_about_cost)
	menu._column.add_child(plate)


func _tell(kit: StringName, node: StringName, has_kit: bool) -> void:
	if _about_name == null or not is_instance_valid(_about_name):
		return
	var words: Array = KitTree.words(kit, node)
	_about_icon.shown = KitTree.icon(kit, node)
	var key: StringName = menu.run.kit(kit).keys.get(node, &"")
	_about_name.text = KitText.with_buttons("%s   {%s}" % [words[0], key] if key != &"" else words[0])
	_about_name.add_theme_color_override(&"font_color", menu.run.kit(kit).color())
	_about_line.text = KitText.with_buttons(words[1])
	_about_cost.text = KitText.counted(state_of(kit, node, has_kit))
	_about_cost.add_theme_color_override(&"font_color", MenuLook.HONOR if has_kit and KitTree.can_buy(kit, node) else MenuLook.DIM)


## What stands between him and it, or what a press does.
func state_of(kit: StringName, node: StringName, has_kit: bool) -> String:
	if not has_kit:
		return KitText.TREE_NO_KIT % place_of(kit)
	var has: int = KitTree.rank(kit, node)
	var most: int = KitTree.most(node)
	var parts: PackedStringArray = []
	if has > 0:
		parts.append(KitText.TREE_HAS if most == 1 else KitText.TREE_HAS_OF % [has, most])
		var id: StringName = KitTree.key(kit, node)
		if Meta.state().worth.has(id):
			parts.append(KitText.WORTH_FAR % KitWorth.said(id, Meta.state().worth[id]))
	if has >= most:
		if not _in_run or KitTree.on_trial:
			parts.append(KitText.TREE_BACK if KitTree.can_take_back(kit, node) else KitText.TREE_NOT_BACK)
		return "\n".join(parts)
	if not KitTree.has_need(kit, node):
		parts.append(KitText.TREE_NEEDS % KitTree.words(kit, KitTree.NEEDS[node])[0])
		return "\n".join(parts)
	if not KitTree.is_open(kit, node):
		parts.append(KitText.TREE_SHUT % KitTree.tuning.rows[KitTree.row_of(kit, node)])
		return "\n".join(parts)
	if has > 0 and (not _in_run or KitTree.on_trial):
		parts.append(KitText.TREE_ONE_BACK)
	var costs: int = KitTree.cost(kit, node)
	if KitTree.on_trial:
		parts.append(KitText.TRY_COSTS % costs)
		parts.append(KitText.TREE_BUY)
		return "\n".join(parts)
	parts.append(KitText.TREE_COST % costs)
	parts.append(KitText.TREE_BUY if costs <= KitTree.points_left() else KitText.TREE_SHORT % (costs - KitTree.points_left()))
	return "\n".join(parts)


## The station he gets a kit at.
static func place_of(kit: StringName) -> String:
	for one in KitTree.stations().stations:
		if one.kit == kit:
			return KitText.STATIONS[one.id].name
	return ""


## A kit's plate, with its squares one row under the other and a line down through them.
class Column extends PanelContainer:
	var rows: VBoxContainer

	func _init(color: Color, has: bool) -> void:
		custom_minimum_size.x = COLUMN
		var style: StyleBoxFlat = MenuLook._flat(MenuLook.ROW, 12.0, 10.0)
		style.content_margin_top = 10.0
		style.content_margin_right = 12.0
		style.border_color = color if has else MenuLook.WAITS
		style.border_width_top = 2
		add_theme_stylebox_override(&"panel", style)
		rows = VBoxContainer.new()
		rows.add_theme_constant_override(&"separation", 6)
		add_child(rows)


## One thing he can put points into.
class Square extends Button:
	var kit: StringName
	var node: StringName
	var color: Color
	var has_kit: bool

	func _init(of: StringName, what: StringName, in_color: Color, has: bool) -> void:
		kit = of
		node = what
		color = in_color
		has_kit = has
		var big: bool = KitKnack.BIG[kit].has(node)
		var side: float = SQUARE + (14.0 if big else 0.0)
		custom_minimum_size = Vector2.ONE * side
		for state: StringName in [&"normal", &"pressed", &"disabled", &"hover"]:
			add_theme_stylebox_override(state, _style(state == &"hover"))
		add_theme_stylebox_override(&"focus", MenuLook.lit())
		var picture: KitIcon = KitIcons.image(KitTree.icon(kit, node), 3 if big else 2)
		picture.position = (Vector2.ONE * side - picture.custom_minimum_size) * 0.5
		picture.position = picture.position.round() - Vector2(0.0, 3.0)
		picture.modulate = Color.WHITE if _has() else Color(0.8, 0.8, 0.8) if has_kit and KitTree.is_open(kit, node) else Color(0.3, 0.3, 0.3)
		add_child(picture)

	func _has() -> bool:
		return has_kit and KitTree.rank(kit, node) > 0

	func _style(under_mouse: bool) -> StyleBoxFlat:
		var style: StyleBoxFlat = MenuLook._flat(MenuLook.ROW_UNDER_MOUSE if under_mouse else MenuLook.ROW, 0.0)
		if _has():
			style.bg_color = Color(color, 0.22 if not under_mouse else 0.34)
		style.set_border_width_all(2)
		style.border_color = color if _has() else Color(color, 0.55) if has_kit and KitTree.can_buy(kit, node) else MenuLook.WAITS
		return style

	## What it costs as small lights at its foot, those he has paid for full.
	func _draw() -> void:
		var most: int = KitTree.most(node)
		var many: int = most if most > 1 else KitTree.cost(kit, node, 0)
		var full: int = KitTree.rank(kit, node) if most > 1 else many if _has() else 0
		for i in many:
			var at := Rect2(roundf(size.x * 0.5 - (many * (PIP + 3.0) - 3.0) * 0.5 + i * (PIP + 3.0)), size.y - PIP - 4.0, PIP, PIP)
			draw_rect(at, color if i < full else MenuLook.DIM if has_kit else MenuLook.WAITS, i < full, -1.0 if i < full else 1.0)
