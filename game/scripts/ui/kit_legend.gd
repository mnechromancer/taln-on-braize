class_name KitLegend
extends Control
## What the marks on the small map are (P2-113, spec v2.27): beside it for as long
## as he looks at everything from above, and only what is on it just now. In a
## fight nobody has the time for it, so it isn't there.

const ROW := 24.0
const SIGN := 22.0
const SMALL := 15
const EDGE := 10.0

var run: KitRun
var map: KitHud.KitMap
var _rows: Array[Array] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(_delta: float) -> void:
	visible = run.hand != null and map.is_visible_in_tree() and run.camera().view == KitCamera.View.OVER
	if not visible:
		return
	_rows = rows()
	var font: Font = get_theme_default_font()
	var wide: float = 0.0
	for row in _rows:
		wide = maxf(wide, font.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL).x)
	size = Vector2(ceilf(EDGE * 2.0 + SIGN + 8.0 + wide), EDGE * 2.0 + ROW * _rows.size())
	global_position = (map.global_position + Vector2(-size.x - 6.0, 0.0)).round()
	queue_redraw()


## [mark, words] for each kind there is on the map now.
func rows() -> Array[Array]:
	var list: Array[Array] = [[&"him", KitText.LEGEND[&"him"]]]
	# Where nothing has a name these have none either.
	if not run.story.has_rule(KitStation.Rule.NAMES):
		list.append([&"goal", KitText.well_of(run.layout)])
		if run.outposts.any(func(stone: KitFoeStone) -> bool: return not stone.is_down):
			list.append([&"fortress", KitText.LEGEND[&"fortress"]])
		if run.outposts.any(func(stone: KitFoeStone) -> bool: return stone.is_down):
			list.append([&"broken", KitText.LEGEND[&"broken"]])
		list.append([&"breaker", KitText.LEGEND[&"breaker"]])
	if not run.everyone().is_empty():
		list.append([&"theirs", KitText.LEGEND[&"theirs"]])
	if not run.foes.elites().is_empty():
		list.append([&"elite", KitText.LEGEND[&"elite"]])
	if not run.fused.ones.is_empty():
		list.append([&"elite", KitText.LEGEND[&"fused"]])
	if run.cycle and run.cycle.taught and not run.cycle.taught.burning().is_empty():
		list.append([&"fire", KitText.LEGEND[&"fire"]])
	if not run.units().is_empty():
		list.append([&"yours", KitText.LEGEND[&"yours"]])
	if not run.structures().of_kind(&"kit_tower").is_empty():
		list.append([&"tower", KitText.LEGEND[&"tower"]])
	return list


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), KitHud.DARK_MAP)
	var font: Font = get_theme_default_font()
	for i in _rows.size():
		var middle := Vector2(EDGE + SIGN * 0.5, EDGE + ROW * (i + 0.5)).round()
		_sign(_rows[i][0], middle)
		draw_string(font, middle + Vector2(SIGN * 0.5 + 8.0, 5.0), _rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL, KitHud.TEXT)


## Each as it is on the map.
func _sign(what: StringName, at: Vector2) -> void:
	match what:
		&"him":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -8.0), at + Vector2(5.5, 5.0), at + Vector2(0.0, 2.5), at + Vector2(-5.5, 5.0)]), KitLook.kit_color(&"meteor"))
		&"goal":
			_picture(KitMenu.GOAL_ICONS[run.layout.goal], at, 1.0)
		&"fortress":
			_picture(run.outposts[0].icon(), at, 1.0)
		&"broken":
			_picture(run.outposts[0].icon(), at, 0.45)
			for way: Vector2 in [Vector2(5.0, 5.0), Vector2(5.0, -5.0)]:
				draw_line(at - way, at + way, KitLook.PALETTE.color(&"honor"), 2.0)
		&"breaker":
			_picture(run.breaker.icon(), at, 0.45 if run.breaker.is_shut else 1.0)
		&"theirs":
			_square(at, 3.0, KitLook.foe_light())
		&"elite":
			_square(at, 7.0, KitLook.elite_gold())
		&"fire":
			KitHud.KitMap.draw_fire(self, at)
		&"yours":
			_square(at, 3.0, KitLook.PALETTE.color(&"honor"))
		&"tower":
			_square(at, 5.0, KitLook.kit_color(&"earth"))


func _square(at: Vector2, wide: float, color: Color) -> void:
	draw_rect(Rect2((at - Vector2.ONE * wide * 0.5).floor(), Vector2.ONE * wide), color)


func _picture(icon: StringName, at: Vector2, alpha: float) -> void:
	var picture: Texture2D = KitIcons.texture(icon)
	draw_texture(picture, (at - picture.get_size() * 0.5).round(), Color(1.0, 1.0, 1.0, alpha))
