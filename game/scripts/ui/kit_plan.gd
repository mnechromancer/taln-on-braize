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
	for ring in layout.rings:
		for place in ring.places:
			if not place in ring.open:
				var middle: Vector2 = layout.well + KitRing.out(ring.bearing(place)) * ring.radius
				var half: Vector2 = KitRing.out(ring.bearing(place)).orthogonal() * ring.long() * 0.5
				draw_line(_at(middle - half), _at(middle + half), STONE, maxf(ring.thick * _by, 1.0))
	for gate in layout.gates:
		draw_rect(_box(Rect2(gate - layout.gate_size * 0.5, layout.gate_size)), KitLook.foe_crack())
	_draw_what_he_left()
	_draw_lights()
	var foe: Color = KitLook.foe_light()
	for road in layout.roads:
		_square(road.outpost, 5.0, foe)
	_square(layout.breaker, 7.0, foe, false)
	_square(layout.well, 5.0, KitLook.PALETTE.color(&"honor"))


## The nine lights behind it (P2-96), at its far end, or round it where they go
## round: those that are out are dark.
func _draw_lights() -> void:
	if layout.land == null or layout.land.landmark == &"":
		return
	var out: int = Meta.state().lights_out.get(layout.id, 0)
	var from: float = roundf(size.x * 0.5 - KitLandmark.LIGHTS * 2.0 + 1.0)
	for i in KitLandmark.LIGHTS:
		var burns: bool = i >= out
		var at := Vector2(from + i * 4.0, 2.0)
		if layout.land.landmark_round:
			var turned: float = TAU * (i * 4 % KitLandmark.LIGHTS) / KitLandmark.LIGHTS
			at = (size * 0.5 + Vector2(sin(turned), -cos(turned)) * (size * 0.5 - Vector2(3.0, 3.0))).round() - Vector2(1.0, 1.0)
		draw_rect(Rect2(at, Vector2(2.0, 3.0)), KitLook.PALETTE.color(&"honor" if burns else &"sky"))


## What he left there (P2-94), as it is kept.
func _draw_what_he_left() -> void:
	if not KitRemains.tuning.on or layout.goal != KitMapLayout.Goal.WELL:
		return
	var there: Dictionary = Meta.state().left_there.get(layout.id, {})
	var spot := func(place: Array) -> Vector2: return _at(Vector2(float(place[0]), float(place[1])))
	for heap: Dictionary in there.get("heaps", []):
		draw_left(self, KitRemains.HEAP, [spot.call(heap.at)])
	for wall: Dictionary in there.get("walls", []):
		draw_left(self, KitRemains.WALL, (wall.at as Array).map(spot))
	for soldier: Dictionary in there.get("soldiers", []):
		draw_left(self, KitRemains.SOLDIER, [spot.call(soldier.at)])
	for pair: Array in [["cairn", KitRemains.CAIRN], ["bush", KitRemains.BUSH]]:
		if there.has(pair[0]):
			draw_left(self, pair[1], [spot.call(there[pair[0]])])


## One thing he left, on this or on the map in a run: open where his own of the
## kind are full.
static func draw_left(on: CanvasItem, what: StringName, places: Array) -> void:
	var color: Color = KitLook.kit_color(KitRemains.KIT_OF[what])
	match what:
		KitRemains.WALL:
			on.draw_line(places[0], places[-1], color.darkened(0.2), 2.0)
		KitRemains.HEAP:
			var at: Vector2 = (places[0] as Vector2).round()
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-3.0, 2.0), at + Vector2(0.0, -3.0), at + Vector2(3.0, 2.0)]), KitLook.PALETTE.color(&"bone").darkened(0.35))
		_:
			on.draw_rect(Rect2((places[0] as Vector2).round() - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), color, false, 1.0)
