class_name TalnPlate
extends CanvasLayer
## Taln's Health over his head on the lane map while he is hurt, and beside it
## what struck him and for how much (P2-33, spec v1.35). The corner bar is
## where nobody looks in a fight. Under low_share the bar blinks. Not in the
## whole-map view, and not while he is down.

const LIFT := 3.0
const BAR := Vector2(64.0, 7.0)
const EDGE := 1.0
const FONT_SIZE := 16
const OUTLINE := 4
## Between the bar and the words beside it, and between their lines.
const GAP := 8.0
const LINE := 19.0
## The rows of blows that show at once.
const ROWS := 2
## Blinks a second when he is low.
const BLINK := 1.5

@export var map: LaneMap
@export var rig: CameraRig
## Off: his Health shows in the corner alone, as before.
@export var shown: bool = true
## How long a blow stays beside the bar.
@export_range(0.0, 5.0, 0.1, "suffix:s") var blow_time: float = 1.1
## The share of his Health under which the bar blinks.
@export_range(0.0, 1.0, 0.01) var low_share: float = 0.33

## What struck him lately, newest first; blows from one source add up.
var blows: Array[Blow] = []
var _box: Control
var _fill: ColorRect
var _rows: Array[Label] = []
var _blink: float = 0.0


class Blow:
	var source: StringName
	var amount: float
	var left: float


func _ready() -> void:
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var back := _rect(Color.BLACK, BAR + Vector2.ONE * EDGE * 2.0)
	back.position = -Vector2.ONE * EDGE
	_rect(Hud.DIM, BAR)
	_fill = _rect(Hud.STONEWARD, BAR)
	for i in ROWS:
		var row := Label.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_font_size_override(&"font_size", FONT_SIZE)
		row.add_theme_constant_override(&"outline_size", OUTLINE)
		row.add_theme_color_override(&"font_outline_color", Color.BLACK)
		row.add_theme_color_override(&"font_color", Color.WHITE if i == 0 else Hud.TEXT)
		_box.add_child(row)
		_rows.append(row)
	_box.visible = false
	if map:
		map.taln_struck.connect(_on_struck)


func _process(delta: float) -> void:
	for blow: Blow in blows.duplicate():
		blow.left -= delta
		if blow.left <= 0.0:
			blows.erase(blow)
	var taln: Taln = rig.target as Taln if rig else null
	_box.visible = shown and taln != null and share(taln) < 1.0 and share(taln) > 0.0 and rig.wide_weight() < 0.5
	if not _box.visible:
		return
	var at: Vector2 = rig.view_camera().unproject_position(taln.get_global_transform_interpolated().origin + Vector3.UP * LIFT)
	_box.position = (at - Vector2(BAR.x * 0.5, 0.0)).round()
	_fill.size.x = maxf(BAR.x * share(taln), 1.0)
	_blink = fposmod(_blink + delta * BLINK, 1.0) if is_low(taln) else 0.0
	_fill.color = Color.WHITE if _blink > 0.5 else Hud.STONEWARD
	for i in ROWS:
		_rows[i].visible = i < blows.size()
		if _rows[i].visible:
			_rows[i].text = UiText.BLOW % [roundi(blows[i].amount), UiText.FOES[blows[i].source]]
			_rows[i].reset_size()
			_rows[i].position = Vector2(BAR.x + GAP, (BAR.y - _rows[i].size.y) * 0.5 + LINE * i)
			_rows[i].modulate.a = clampf(blows[i].left / maxf(blow_time * 0.4, 0.01), 0.0, 1.0)


static func share(taln: Taln) -> float:
	return taln.health.current / taln.tuning.max_health if taln.tuning.max_health > 0.0 else 0.0


func is_low(taln: Taln) -> bool:
	return share(taln) < low_share


func _on_struck(source: StringName, amount: float) -> void:
	var blow: Blow = null
	for old in blows:
		if old.source == source:
			blow = old
	if blow == null:
		blow = Blow.new()
		blow.source = source
	blows.erase(blow)
	blows.push_front(blow)
	blow.amount += amount
	blow.left = blow_time


func _rect(color: Color, size: Vector2) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = color
	rect.size = size
	_box.add_child(rect)
	return rect
