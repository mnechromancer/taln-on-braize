class_name CampaignMap
extends Control
## The campaign as a map (P2-176): his nine places on Braize from left to right, which
## comes after which, and under them the five on Roshar, each where it opens. Every place
## is a square he can press; what it has given him stands under it as small lights.

const SIDE := 32.0
const RING := 9.0
const HIGH := 78.0
const PIP := 6.0
const NAME_SIZE := 14
const EDGE := 54.0

var story: KitStory
var looked_at: StringName = &"":
	set(to):
		looked_at = to
		queue_redraw()
## By chapter.
var squares: Dictionary[StringName, Button] = {}

var _at: Dictionary[StringName, Vector2] = {}
var _rows_high: int = 2


func _init(of: KitStory, wide: float) -> void:
	story = of
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var steps: Array[Array] = StoryPath.columns(story.tuning)
	var apart: float = (wide - EDGE * 2.0) / (steps.size() - 1)
	custom_minimum_size = Vector2(wide, HIGH * 3.0 + 26.0)
	for i in steps.size():
		for n: int in steps[i].size():
			_at[steps[i][n].id] = Vector2(roundf(EDGE + i * apart), roundf(HIGH + (n - (steps[i].size() - 1) * 0.5) * HIGH - 12.0))
	for i in KitTree.tuning.roshar.size():
		# Between the last of those it comes after and the next.
		var far: float = 0.0
		for before: StringName in KitTree.tuning.roshar_after[i]:
			far = maxf(far, _at[before].x)
		_at[KitTree.tuning.roshar[i]] = Vector2(roundf(far + apart * 0.5), roundf(HIGH * 2.5 + 12.0))
	for id in _at:
		squares[id] = _square(id)
		add_child(squares[id])


static func roshar_after(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(KitTree.tuning.roshar_after[KitTree.tuning.roshar.find(id)])
	return out


## Whether he can go there now.
static func is_open(of: KitStory, id: StringName) -> bool:
	if KitChapter.is_roshar(id):
		return roshar_after(id).all(of.is_held)
	return of.is_held(id) or of.tuning.station(id).after.all(of.is_held)


## Whether he has Held it.
static func is_done(id: StringName) -> bool:
	return KitTree.bits_of(id) & KitTree.Point.HELD > 0


func color_of(id: StringName) -> Color:
	if KitChapter.is_roshar(id):
		return KitLook.PALETTE.color(&"day_low")
	var kit: StringName = story.tuning.station(id).kit
	return story.run.kit(kit).color() if kit != &"" else MenuLook.HONOR


func _square(id: StringName) -> Button:
	var made := Button.new()
	var open: bool = is_open(story, id)
	var side: float = SIDE + RING * 2.0
	made.position = _at[id] - Vector2.ONE * side * 0.5
	made.custom_minimum_size = Vector2.ONE * side
	made.size = made.custom_minimum_size
	for state: StringName in [&"normal", &"pressed", &"disabled", &"hover"]:
		var style: StyleBoxFlat = MenuLook._flat(MenuLook.ROW_UNDER_MOUSE if state == &"hover" else Color("1c1b1a"), 0.0)
		style.set_border_width_all(2)
		style.border_color = MenuLook.HONOR if is_done(id) else color_of(id) if open else MenuLook.WAITS
		if open and not is_done(id):
			style.bg_color = Color(color_of(id), 0.28 if state == &"hover" else 0.16)
		made.add_theme_stylebox_override(state, style)
	made.add_theme_stylebox_override(&"focus", MenuLook.lit())
	var picture: KitIcon = KitIcons.image(KitText.station(id).icon, 2)
	picture.position = Vector2.ONE * RING
	picture.modulate = Color.WHITE if open else Color(0.35, 0.35, 0.35)
	made.add_child(picture)
	for looks: Signal in [made.focus_entered, made.mouse_entered]:
		looks.connect(func() -> void: looked_at = id)
	return made


static func short_name(id: StringName) -> String:
	return KitText.STATIONS_SHORT.get(id, KitText.station(id).name)


func _line(from: Vector2, to: Vector2, color: Color) -> void:
	var turn: float = roundf((from.x + to.x) * 0.5)
	draw_polyline(PackedVector2Array([from, Vector2(turn, from.y), Vector2(turn, to.y), to]), color, 2.0)


func _draw() -> void:
	var half: float = SIDE * 0.5 + RING
	for one in story.tuning.stations:
		for before in one.after:
			_line(_at[before] + Vector2(half, 0.0), _at[one.id] - Vector2(half, 0.0), MenuLook.HONOR if story.is_held(before) else MenuLook.WAITS)
	# Roshar hangs under it in small steps, since it is no part of his way.
	for id in KitTree.tuning.roshar:
		var color: Color = color_of(id) if is_open(story, id) else MenuLook.WAITS
		var top: float = HIGH * 2.0 + 8.0
		var y: float = top
		while y < _at[id].y - half - 2.0:
			draw_rect(Rect2(_at[id].x - 1.0, y, 2.0, 4.0), color)
			y += 8.0
	draw_rect(Rect2(EDGE - half, HIGH * 2.0 + 6.0, size.x - (EDGE - half) * 2.0, 1.0), MenuLook.WAITS)
	var font: Font = get_theme_default_font()
	for id in _at:
		var open: bool = is_open(story, id)
		var called: String = short_name(id)
		var wide: float = font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE).x
		var at: Vector2 = _at[id]
		draw_string(font, Vector2(roundf(at.x - wide * 0.5), at.y + half + 15.0), called, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE,
				MenuLook.HONOR if looked_at == id else MenuLook.TEXT if open else MenuLook.WAITS)
		if not open:
			continue
		var bits: Array[int] = KitTree.bits_in(id)
		var many: int = bits.size()
		for i in many:
			var pip := Rect2(roundf(at.x - (many * (PIP + 3.0) - 3.0) * 0.5 + i * (PIP + 3.0)), at.y + half + 20.0, PIP, PIP)
			var full: bool = KitTree.bits_of(id) & bits[i] > 0
			draw_rect(pip, MenuLook.HONOR if full else MenuLook.DIM, full, -1.0 if full else 1.0)
