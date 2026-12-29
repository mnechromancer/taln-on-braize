class_name MarchPath
extends Control
## The whole way as a line of nine (P2-81, spec v1.95): the places he has been
## through, the one he comes to, and between two of them what he gave up there
## with the kit that hits harder for it.

const HIGH := 78.0
const SIDE := 32.0
const RING := 5.0
## Where the places' middles are, from the top.
const ROW := 22.0

var state: KitMarch.State
var tuning: KitStoryTuning
var _apart: float


func _init(of: KitMarch.State, by: KitStoryTuning, wide: float) -> void:
	state = of
	tuning = by
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(wide, HIGH)
	_apart = floorf((wide - SIDE - RING * 2.0) / (tuning.stations.size() - 1))


func at(place: int) -> Vector2:
	return Vector2(SIDE * 0.5 + RING + _apart * place, ROW)


func _draw() -> void:
	for i in tuning.stations.size():
		var been: bool = i < state.at
		var next: bool = i == state.at
		if i > 0:
			var from: Vector2 = at(i - 1) + Vector2(SIDE * 0.5 + RING, 0.0)
			draw_line(from, at(i) - Vector2(SIDE * 0.5 + RING, 0.0), MenuLook.HONOR if i <= state.at else MenuLook.WAITS, 2.0)
		if i < state.without.size():
			var middle: Vector2 = ((at(i) + at(i + 1)) * 0.5).round()
			_small(state.without[i], middle + Vector2(0.0, 21.0), Color(0.55, 0.55, 0.55), 2.0)
			draw_line(middle + Vector2(-13.0, 34.0), middle + Vector2(13.0, 8.0), KitLook.foe_crack(), 2.0)
			_small(state.gains[i], middle + Vector2(0.0, 44.0), Color.WHITE)
		var place := Rect2(at(i) - Vector2.ONE * SIDE * 0.5, Vector2.ONE * SIDE)
		var icon: AtlasTexture = KitIcons.texture(KitText.STATIONS[tuning.stations[i].id].icon)
		draw_rect(place.grow(RING), MenuLook.ROW)
		draw_texture_rect_region(icon.atlas, place, icon.region, Color.WHITE if been or next else Color(0.3, 0.3, 0.3))
		if been:
			var mark: AtlasTexture = KitIcons.texture(&"held")
			draw_texture_rect_region(mark.atlas, Rect2(place.end - Vector2.ONE * 9.0, mark.region.size), mark.region)
		if been or next:
			draw_rect(place.grow(RING), MenuLook.HONOR if been else KitLook.foe_light(), false, 2.0)


## A thing by the station he knows it from, or a kit, so many times as big as it is made.
func _small(what: StringName, middle: Vector2, tint: Color, times: float = 1.0) -> void:
	var icon: AtlasTexture = KitIcons.texture(KitText.STATIONS[what].icon if KitText.STATIONS.has(what) else what)
	draw_texture_rect_region(icon.atlas, Rect2((middle - icon.region.size * times * 0.5).round(), icon.region.size * times), icon.region, tint)
