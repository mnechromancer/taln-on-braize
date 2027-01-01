class_name CyclePath
extends Control
## The cycle of Desolations as a line (P2-173, spec v2.84): the five places on Roshar
## with how many people lived through each, and between two of them Braize with how many
## years it was.

## Without and with a number under a place.
const LOW := 50.0
const HIGH := 74.0
const SIDE := 32.0
const RING := 5.0
const ROW := 22.0
const FONT_SIZE := 15

var state: KitCycle.State
var _apart: float
## Whether he is in it; not on the screen before one.
var _is_on: bool


func _init(of: KitCycle.State, wide: float, is_on: bool = true) -> void:
	state = of
	_is_on = is_on
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(wide, LOW if of.lived.is_empty() else HIGH)
	_apart = floorf((wide - SIDE * 2.0 - RING * 2.0) / (KitCycle.RETURNS - 1))


func at(place: float) -> Vector2:
	return Vector2(SIDE + RING + _apart * place, ROW).round()


func _draw() -> void:
	var ends: Array = [KitCycle.Part.TEACH, KitCycle.Part.FIGHT]
	for i in KitCycle.RETURNS:
		var been: bool = i < state.lived.size()
		var here: bool = _is_on and i == state.at and state.part in ends
		if i > 0:
			var was: bool = i - 1 < state.years.size()
			var now: bool = _is_on and i - 1 == state.at and state.part == KitCycle.Part.HOLD
			var line: Color = MenuLook.HONOR if was else KitLook.foe_light() if now else MenuLook.WAITS
			draw_line(at(i - 1) + Vector2(SIDE * 0.5 + RING, 0.0), at(i) - Vector2(SIDE * 0.5 + RING, 0.0), line, 2.0)
			var middle: Vector2 = at(i - 0.5)
			var well: AtlasTexture = KitIcons.texture(&"well")
			var small := Rect2((middle - well.region.size * 0.5).round(), well.region.size)
			draw_rect(small.grow(4.0), MenuLook.ROW)
			draw_texture_rect_region(well.atlas, small, well.region, Color.WHITE if was or now else Color(0.4, 0.4, 0.4))
			if now:
				draw_rect(small.grow(4.0), line, false, 2.0)
			if was:
				_text(KitText.counted(KitText.CYCLE_YEARS % state.years[i - 1]), middle + Vector2(0.0, 34.0), MenuLook.TEXT)
		var place := Rect2(at(i) - Vector2.ONE * SIDE * 0.5, Vector2.ONE * SIDE)
		var icon: AtlasTexture = KitIcons.texture(_icon(i))
		draw_rect(place.grow(RING), MenuLook.ROW)
		draw_texture_rect_region(icon.atlas, place, icon.region, Color.WHITE if been or here or not _is_on else Color(0.35, 0.35, 0.35))
		if been or here:
			draw_rect(place.grow(RING), MenuLook.HONOR if been else KitLook.foe_light(), false, 2.0)
		if been:
			_text(KitCycleScreens.thousands(state.lived[i]), at(i) + Vector2(0.0, 42.0), MenuLook.HONOR)


## In a Desolation run only the places he has picked have a picture.
func _icon(which: int) -> StringName:
	if not state.rogue:
		return KitText.station(KitCycle.TUNING.places[which]).icon
	return KitText.station(state.route[which]).icon if which < state.route.size() else &"roshar"


func _text(what: String, middle: Vector2, color: Color) -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var wide: float = font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	draw_string(font, (middle - Vector2(wide * 0.5, 0.0)).round(), what, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)
