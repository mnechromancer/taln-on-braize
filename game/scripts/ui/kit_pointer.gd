class_name KitPointer
extends Control
## Where the Well is, while somebody is about to get into it and he is far away
## (KitWatch): its picture in a ring at the side it lies on, with a point toward
## it and how far it is. In front of him it stands over the Well itself.

## The ring he sees it on, as a share of the window, and how far over the Well.
const OUT := Vector2(0.3, 0.27)
const OVER := 7.0
const RADIUS := 25.0
const BEATS := 1.6
## From its middle to the end of its point or of the words with it.
const ROOM := Vector2(RADIUS + 5.0, RADIUS + 24.0)

var run: KitRun
## Who knows what else is on the screen; null: nothing is.
var hud: KitHud

var _icon: KitIcon
var _far: Label
var _clock: float = 0.0
var _at: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_icon = KitIcons.image(_picture(), 2)
	add_child(_icon)
	_far = Label.new()
	_far.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_far.add_theme_font_size_override(&"font_size", 15)
	_far.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_far.add_theme_constant_override(&"outline_size", 5)
	_far.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_far.custom_minimum_size.x = 80.0
	add_child(_far)


func _process(delta: float) -> void:
	var dt: float = KitClock.real_delta(delta)
	visible = not run.over and run.hand != null and _wants(dt) and run.camera().view != KitCamera.View.OVER
	if not visible:
		return
	_clock += dt
	_far.text = _says()
	_at = _clear_of_hud()
	_icon.position = (_at - _icon.custom_minimum_size * 0.5).round()
	# Over the ring when it points down: under it are his buttons.
	_far.position = Vector2(_at.x - 40.0, _at.y - RADIUS - 26.0 if _to().y > 0.3 else _at.y + RADIUS + 4.0).round()
	queue_redraw()


# --- what KitGoalMark does another way -------------------------------------------

## The place itself, on the ground.
func _where() -> Vector3:
	return run.well_at()


## How far over that place it stands.
func _over() -> float:
	return OVER


func _wants(_dt: float) -> bool:
	return run.watch.warns


func _picture() -> StringName:
	return KitMenu.GOAL_ICONS[run.layout.goal]


func _says() -> String:
	return "%d m" % roundi(_where().distance_to(run.taln().global_position))


## The ring's color, and how loud it is: 0 to 1.
func _color(beat: float) -> Color:
	return Color(KitLook.foe_light(), 0.55 + 0.45 * beat)


# --- where on the picture --------------------------------------------------------

## Whether the place is in the picture.
func is_in_view() -> bool:
	var cam: Camera3D = run.camera().view_camera()
	var over: Vector3 = _where() + Vector3.UP * _over()
	return not cam.is_position_behind(over) and Rect2(size * 0.12, size * 0.76).has_point(cam.unproject_position(over))


## Which way it is from the middle of the picture: up is ahead of him.
func way() -> Vector2:
	var to: Vector3 = _where() - run.taln().global_position
	var ahead: Vector3 = KitTaln.way(run.camera().yaw)
	return Vector2(to.dot(Vector3(-ahead.z, 0.0, ahead.x)), -to.dot(ahead)).normalized()


## The middle of the ring, before anything else on the screen is asked.
func place() -> Vector2:
	if is_in_view():
		return run.camera().view_camera().unproject_position(_where() + Vector3.UP * _over())
	return size * 0.5 + way() * size * OUT


## The same, clear of what else is on the screen: the ring, its point and how far it is.
func _clear_of_hud() -> Vector2:
	var at: Vector2 = place()
	if hud == null:
		return at
	# At his side it isn't over him either: there it would say that it is where he stands.
	var taken: Array[Rect2] = hud.taken if is_in_view() else hud.taken + ([_him()] as Array[Rect2])
	return HudRoom.clear(Rect2(at - ROOM, ROOM * 2.0), taken, Rect2(Vector2.ZERO, size)) + ROOM


## What he takes up in the picture.
func _him() -> Rect2:
	var cam: Camera3D = run.camera().view_camera()
	var feet: Vector3 = run.taln().global_position
	if cam.is_position_behind(feet):
		return Rect2()
	var low: Vector2 = cam.unproject_position(feet)
	var high: float = low.y - cam.unproject_position(feet + Vector3.UP * run.taln().tuning.capsule_height).y
	# From under the map his head can be lower in the picture than his feet.
	return Rect2(low.x - high * 0.4, low.y - high, high * 0.8, high).abs()


## What it takes up on the screen.
func box() -> Rect2:
	return Rect2(_at - ROOM, ROOM * 2.0)


## Where its point goes: down on the place under it, toward it from the side.
func _to() -> Vector2:
	if not is_in_view():
		return way()
	var on: Vector2 = place() + Vector2.DOWN * RADIUS * 1.5 - _at
	return Vector2.DOWN if on.is_zero_approx() else on.normalized()


func _draw() -> void:
	var beat: float = 0.5 + 0.5 * sin(_clock * TAU * BEATS)
	var red: Color = _color(beat)
	draw_circle(_at, RADIUS, Color("0b0b0e", 0.72))
	draw_arc(_at, RADIUS, 0.0, TAU, 40, red, 3.0)
	var to: Vector2 = _to()
	var side := Vector2(-to.y, to.x)
	var tip: Vector2 = _at + to * (RADIUS + 13.0 + 3.0 * beat)
	var foot: Vector2 = _at + to * (RADIUS + 3.0)
	draw_colored_polygon(PackedVector2Array([tip, foot + side * 9.0, foot - side * 9.0]), red)
