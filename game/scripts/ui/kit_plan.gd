class_name KitPlan
extends Control
## A map of the four-kit run, small, for the menus (P2-68, spec v1.83): its
## ground, its stones, its roads and what stands on them. Drawn from its layout,
## so a changed map or a new one needs nothing here.

const GROUND := Color("2a2825")
const STONE := Color("5a564f")
const ROAD := 0.55
## How much of a stretch's kit shows on its ground.
const WHOSE := 0.16

var layout: KitMapLayout
## The dot in it is where the Well is, or what they go for there.
var _by: float = 1.0


func _init(of: KitMapLayout, most: Vector2) -> void:
	layout = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_by = minf(most.x / of.rect.size.x, most.y / of.rect.size.y)
	custom_minimum_size = (of.rect.size * _by).round()
	size = custom_minimum_size


## Whole pixels, or its lines are washed out.
func _at(place: Vector2) -> Vector2:
	return ((place - layout.rect.position) * _by).round()


func _box(place: Rect2) -> Rect2:
	var from: Vector2 = _at(place.position)
	return Rect2(from, (_at(place.end) - from).max(Vector2.ONE)).intersection(Rect2(Vector2.ZERO, size))


func _square(place: Vector2, wide: float, color: Color, filled: bool = true) -> void:
	draw_rect(Rect2(_at(place) - Vector2.ONE * floorf(wide * 0.5), Vector2.ONE * wide), color, filled, -1.0 if filled else 1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
	for i in layout.stretches.size():
		if KitText.GROUNDS.has(layout.stretch_kinds[i]):
			draw_rect(_box(layout.stretches[i]), Color(KitLook.kit_color(layout.stretch_kinds[i]), WHOSE))
	for road in layout.roads:
		var line := PackedVector2Array([_at(layout.well)])
		for point in road.points:
			line.append(_at(point))
		line.append(_at(layout.breaker))
		draw_polyline(line, Color(KitLook.PALETTE.color(&"bone"), ROAD), 1.0)
	for ledge in layout.ledges:
		draw_rect(_box(ledge), STONE)
	for pillar in layout.pillars:
		if layout.rect.has_point(pillar):
			_square(pillar, 2.0, STONE)
	for gate in layout.gates:
		draw_rect(_box(Rect2(gate - layout.gate_size * 0.5, layout.gate_size)), KitLook.foe_crack())
	var foe: Color = KitLook.foe_light()
	for road in layout.roads:
		_square(road.outpost, 5.0, foe)
	_square(layout.breaker, 7.0, foe, false)
	_square(layout.well, 5.0, KitLook.PALETTE.color(&"honor"))
