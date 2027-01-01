class_name StoryPath
extends Control
## His stations as a path from left to right (P2-55, spec v1.70): which come
## after which, which he has Held, which are open now and which aren't yet. It
## goes by KitStation.after alone, so a new station needs nothing here.

const APART := 78.0
const HIGH := 74.0
const SIDE := 32.0
const RING := 5.0
## A dot for each thing he has gone back and Held it without.
const DOT := 4.0
const DOTS_APART := 6.0
## Its name under it.
const NAME_SIZE := 13
const NAME_DOWN := 20.0

var story: KitStory
## The one whose row he is on.
var looked_at: StringName = &"":
	set(to):
		looked_at = to
		queue_redraw()

var _at: Dictionary[StringName, Vector2] = {}


func _init(of: KitStory, wide: float) -> void:
	story = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var steps: Array[Array] = columns(story.tuning)
	var most: int = 1
	for step in steps:
		most = maxi(most, step.size())
	custom_minimum_size = Vector2(wide, most * HIGH)
	for i in steps.size():
		for n: int in steps[i].size():
			_at[steps[i][n].id] = Vector2(roundf(wide * 0.5 + (i - (steps.size() - 1) * 0.5) * APART),
					roundf(most * HIGH * 0.5 + (n - (steps[i].size() - 1) * 0.5) * HIGH - NAME_DOWN * 0.5))


## He sees where a row's station is while he is on that row.
func follow(row: Button, id: StringName) -> void:
	row.focus_entered.connect(func() -> void: looked_at = id)
	row.focus_exited.connect(func() -> void:
		if looked_at == id:
			looked_at = &"")


## The stations by how many come before them.
static func columns(tuning: KitStoryTuning) -> Array[Array]:
	var depth: Dictionary[StringName, int] = {}
	var out: Array[Array] = []
	for one in tuning.stations:
		var mine: int = 0
		for before in one.after:
			mine = maxi(mine, depth.get(before, 0) + 1)
		depth[one.id] = mine
		while out.size() <= mine:
			out.append([])
		out[mine].append(one)
	return out


func _draw() -> void:
	var open: Array[KitStation] = story.open_stations()
	for one in story.tuning.stations:
		for before in one.after:
			var way: Color = MenuLook.HONOR if story.is_held(before) else MenuLook.WAITS
			var from: Vector2 = _at[before] + Vector2(SIDE * 0.5 + RING, 0.0)
			var to: Vector2 = _at[one.id] - Vector2(SIDE * 0.5 + RING, 0.0)
			# Straight pieces only, like everything in squares.
			var turn: float = roundf((from.x + to.x) * 0.5)
			draw_polyline(PackedVector2Array([from, Vector2(turn, from.y), Vector2(turn, to.y), to]), way, 2.0)
	var font: Font = get_theme_default_font()
	for one in story.tuning.stations:
		var held: bool = story.is_held(one.id)
		var place := Rect2(_at[one.id] - Vector2.ONE * SIDE * 0.5, Vector2.ONE * SIDE)
		var icon: AtlasTexture = KitIcons.texture(KitText.STATIONS[one.id].icon)
		var tint: Color = Color.WHITE if held or open.has(one) else Color(0.45, 0.45, 0.45)
		draw_rect(place.grow(RING), MenuLook.ROW)
		draw_texture_rect_region(icon.atlas, place, icon.region, tint)
		var called: String = KitText.STATIONS_SHORT[one.id]
		var wide: float = font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE).x
		draw_string(font, Vector2(roundf(place.get_center().x - wide * 0.5), place.end.y + NAME_DOWN), called, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE,
				MenuLook.HONOR if looked_at == one.id else MenuLook.TEXT if held or open.has(one) else MenuLook.DIM)
		if held:
			draw_rect(place.grow(RING), MenuLook.HONOR, false, 2.0)
			var mark: AtlasTexture = KitIcons.texture(&"held")
			draw_texture_rect_region(mark.atlas, Rect2(place.end - Vector2.ONE * 9.0, mark.region.size), mark.region)
			var again: int = (Meta.state().stations_again.get(one.id, []) as Array).size()
			for i in again:
				draw_rect(Rect2(Vector2(roundf(place.get_center().x + (i - (again - 1) * 0.5) * DOTS_APART - DOT * 0.5), place.end.y + RING + 2.0),
						Vector2.ONE * DOT), MenuLook.HONOR)
		elif open.has(one):
			draw_rect(place.grow(RING), (story.run.kit(one.kit).color() if one.kit != &"" else MenuLook.HONOR), false, 2.0)
		if looked_at == one.id:
			draw_rect(place.grow(RING + 3.0), MenuLook.HONOR, false, 2.0)
