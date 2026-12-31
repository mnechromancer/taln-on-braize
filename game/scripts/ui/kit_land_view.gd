class_name KitLandView
extends CanvasLayer
## The camera on what stands behind the map, dark above and below, and a line in
## the dark under it, where it covers nothing (P2-96). KitFirstLook and KitLastLook are its two uses.

## Bots and checks turn both off: they don't look at anything.
static var on: bool = true

const LAYER := 40
## How much of the picture is dark above and below.
const BAR := 0.11

var _run: KitRun
var _land: KitLandmark
var _clock: float = 0.0
var _bars: Array[ColorRect] = []
var _line: Label


func _init(run: KitRun, land: KitLandmark) -> void:
	_run = run
	_land = land
	layer = LAYER


func _build(line: String, big: int) -> void:
	for low: bool in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		_bars.append(bar)
		add_child(bar)
	_line = MenuLook.title(line, big, MenuLook.HONOR)
	_line.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_line.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_line)


static func is_press(event: InputEvent) -> bool:
	return event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton)


## Where the camera looks at it from, this far through. `lift`: how much of the
## way up from him it is. `aside`: how far it has turned to make room for a menu.
func _place(share: float, lift: float, aside: float = 0.0) -> void:
	var tuning: KitLandmarkTuning = KitLandmark.TUNING
	if _land.is_round():
		_look_round(share, aside)
	else:
		var from := Vector3(_run.map_rect.get_center().x, tuning.look_from.y, _run.map_rect.position.y + tuning.look_from.x - tuning.look_moves * share)
		_look(_run, _land.looks_at(), from, aside)
	_run.camera().lifted_over = tuning.look_over
	_run.camera().lifted_share = lift
	_run.camera().sinks_in = 0.0


## The start screen's picture: him from behind, and what stands beyond the map.
static func show_title(run: KitRun, land: KitLandmark) -> void:
	run.camera().recenter()
	_look(run, land.looks_at(), run.taln().global_position + KitLandmark.TUNING.title_from, 1.0)
	run.camera().lifted_over = 0.0
	run.camera().lifted_share = 1.0


## One that goes round the map is looked at from over its middle.
func _look_round(share: float, aside: float) -> void:
	var tuning: KitLandmarkTuning = KitLandmark.TUNING
	var middle := Vector3(_land.global_position.x, 0.0, _land.global_position.z)
	var to: Vector3 = (_land.looks_at(_light()) - middle).rotated(Vector3.UP, deg_to_rad(_turned(share)))
	var out := Vector3(to.x, 0.0, to.z).normalized()
	_look(_run, middle + to, middle - out * tuning.round_from.x + Vector3.UP * tuning.round_from.y, aside)


## Which of its lights that is, and how far round from there (degrees) the camera still looks.
func _light() -> int:
	return 0


func _turned(_share: float) -> float:
	return 0.0


## `beside`: where `at` is then, from the picture's middle (0) to its right edge (1).
static func _look(run: KitRun, at: Vector3, from: Vector3, aside: float, beside: float = KitLandmark.TUNING.beside) -> void:
	var size: Vector2 = run.get_viewport().get_visible_rect().size
	var camera: KitCamera = run.camera()
	var wide: float = tan(deg_to_rad(camera.view_camera().fov) / 2.0) * size.x / maxf(size.y, 1.0)
	camera.lifted = Transform3D(Basis(Vector3.UP, atan(wide * beside) * aside) * Basis.looking_at(at - from), from)


func _dim(bars: float, line: float) -> void:
	var high: float = get_viewport().get_visible_rect().size.y
	var bar: float = roundf(high * BAR * bars)
	_bars[0].offset_bottom = bar
	_bars[1].offset_top = -bar
	_line.offset_bottom = -roundf(high * BAR * 0.5)
	_line.offset_top = _line.offset_bottom
	_line.modulate.a = line
