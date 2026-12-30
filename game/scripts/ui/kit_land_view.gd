class_name KitLandView
extends CanvasLayer
## The camera on what stands behind the map, dark above and below, and a line
## under it (P2-96). KitFirstLook and KitLastLook are its two uses.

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


func _build(line: String, size: int) -> void:
	for low: bool in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		_bars.append(bar)
		add_child(bar)
	_line = MenuLook.label(line, size, MenuLook.HONOR)
	_line.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_line)


static func is_press(event: InputEvent) -> bool:
	return event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton)


## Where the camera looks at it from, this far through. `lift`: how much of the
## way up from him it is.
func _place(share: float, lift: float) -> void:
	var tuning: KitLandmarkTuning = KitLandmark.TUNING
	var at: Vector3 = _land.global_position + Vector3(0.0, tuning.look_at_height * _land.scale.y, 0.0)
	var from := Vector3(_run.map_rect.get_center().x, tuning.look_from.y, _run.map_rect.position.y + tuning.look_from.x - tuning.look_moves * share)
	var camera: KitCamera = _run.camera()
	camera.lifted = Transform3D(Basis.looking_at(at - from), from)
	camera.lifted_share = lift


func _dim(bars: float, line: float) -> void:
	var high: float = get_viewport().get_visible_rect().size.y
	var bar: float = roundf(high * BAR * bars)
	_bars[0].offset_bottom = bar
	_bars[1].offset_top = -bar
	_line.offset_bottom = -roundf(high * (BAR + 0.03))
	_line.offset_top = _line.offset_bottom
	_line.modulate.a = line
