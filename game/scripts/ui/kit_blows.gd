class_name KitBlows
extends Control
## Where a blow at him came from (P2-100): a red arc round him on the side it
## came from, for a moment. One that came from straight above or below him is a
## whole ring. The arcs of many small bites from one side are one arc. A blow that
## is more than a bite has the picture of whoever it came from beside its arc.

## Round his middle on the screen, in pixels: lying down, so that what comes from
## behind him stays over his buttons.
const RING := Vector2(132.0, 92.0)
## How wide an arc is (radians), how thick a small blow and a big one make it.
const WIDE := 0.95
const THIN := 4.0
const THICK := 14.0
## What counts as big, and how long an arc stays (seconds).
const BIG := 25.0
const STAYS := 1.1
## Two from closer together than this (radians) are one.
const ONE_SIDE := 0.6
## Nearer than this, in metres, and it has no side.
const RIGHT_HERE := 0.7
const MOST := 5
## From how much on he is shown who it was, how far out beyond the arc, and how
## many times the picture's own pixels.
const SHOWS := 7.0
const OUT := 30.0
const TIMES := 2.0
const STEPS := 14

var run: KitRun

## Each blow: from (a place), here (it has no side), amount, left, by (a picture or none).
var blows: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_up() -> void:
	run.taln().struck.connect(_on_struck)


func _on_struck(amount: float, from: Vector3) -> void:
	var here: bool = _flat(from).length() < RIGHT_HERE
	var by: StringName = run.taln().struck_by if amount >= SHOWS and KitIcons.has(run.taln().struck_by) else &""
	for one: Dictionary in blows:
		if one.here == here and (here or absf(angle_difference(side_of(one.from), side_of(from))) < ONE_SIDE):
			one.from = from
			one.amount = minf(BIG, one.amount * one.left / STAYS + amount)
			one.left = STAYS
			if by != &"":
				one.by = by
			return
	blows.append({"from": from, "here": here, "amount": minf(BIG, amount), "left": STAYS, "by": by})
	if blows.size() > MOST:
		blows.pop_front()


func _process(delta: float) -> void:
	if blows.is_empty():
		return
	var dt: float = KitClock.real_delta(delta)
	for one: Dictionary in blows:
		one.left -= dt
	blows.assign(blows.filter(func(one: Dictionary) -> bool: return one.left > 0.0))
	queue_redraw()


func _flat(from: Vector3) -> Vector2:
	var to: Vector3 = from - run.taln().global_position
	return Vector2(to.x, to.z)


## Which way that is on the screen (radians; 0 is right, up is ahead of him).
func side_of(from: Vector3) -> float:
	var to: Vector2 = _flat(from)
	var ahead: Vector3 = KitTaln.way(run.camera().yaw)
	return Vector2(to.dot(Vector2(-ahead.z, ahead.x)), -to.dot(Vector2(ahead.x, ahead.z))).angle()


## His middle on the screen, or the screen's where he isn't on it.
func middle() -> Vector2:
	var cam: Camera3D = run.camera().view_camera()
	var him: Vector3 = run.taln().global_position + Vector3.UP
	if cam.is_position_behind(him):
		return size * 0.5
	var at: Vector2 = cam.unproject_position(him)
	return at if at.x > RING.x and at.y > RING.y and at.x < size.x - RING.x and at.y < size.y - RING.y else size * 0.5


func _draw() -> void:
	var at: Vector2 = middle()
	for one: Dictionary in blows:
		var strong: float = one.amount / BIG
		var red := Color(KitLook.foe_crack(), clampf(one.left / STAYS * 1.4, 0.0, 1.0) * (0.55 + 0.45 * strong))
		var thick: float = lerpf(THIN, THICK, strong)
		if one.here:
			var whole: PackedVector2Array = []
			for i in 49:
				whole.append(at + Vector2.from_angle(TAU * i / 48.0) * RING)
			draw_polyline(whole, red, thick * 0.6)
			_show(one, at + Vector2.UP * (RING.y + OUT), red.a)
			continue
		var side: float = side_of(one.from)
		# Thick in its middle, a point at both ends.
		var out: PackedVector2Array = []
		var back: PackedVector2Array = []
		for i in STEPS + 1:
			var share: float = float(i) / STEPS * 2.0 - 1.0
			var on := Vector2.from_angle(side + share * WIDE * 0.5)
			out.append(at + on * RING + on * (thick * (1.0 - share * share) + 0.5))
			back.append(at + on * RING)
		back.reverse()
		out.append_array(back)
		draw_colored_polygon(out, red)
		var on_it := Vector2.from_angle(side)
		_show(one, at + on_it * RING + on_it * (thick + OUT), red.a)


## Whoever it was, on something dark, in whole pixels.
func _show(one: Dictionary, at: Vector2, much: float) -> void:
	if one.by == &"":
		return
	var picture: AtlasTexture = KitIcons.texture(one.by)
	var wide: Vector2 = picture.region.size * TIMES
	var to := Rect2((at - wide * 0.5).round(), wide)
	draw_rect(to.grow(4.0), Color(MenuLook.PANEL, 0.8 * much))
	draw_rect(to.grow(4.0), Color(KitLook.foe_crack(), much), false, 2.0)
	draw_texture_rect(picture, to, false, Color(1.0, 1.0, 1.0, much))
