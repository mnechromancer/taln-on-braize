class_name KitMarks
extends RefCounted
## Where the ground was struck on the four-kit run (spec v1.56): one picture of
## the whole map (Godot's DrawableTexture2D) that blows are drawn into on the
## graphics card and that closes over by itself. The ground, the haze and the ice
## all look at it, so a hard landing opens the cracks he landed on, from both sides.

const PER_METRE := 8.0
## A step of an 8-bit colour.
const STEP := 1.0 / 255.0

var map: Rect2
var picture: DrawableTexture2D
## How many are drawn so far.
var drawn: int = 0

var _blow: ShaderMaterial
var _close: BlitMaterial
var _white: GradientTexture2D
var _left: Vector3 = Vector3.ZERO
var _open_for: float = 0.0


func _init(of: Rect2) -> void:
	map = of
	picture = DrawableTexture2D.new()
	picture.setup(roundi(map.size.x * PER_METRE), roundi(map.size.y * PER_METRE), DrawableTexture2D.DRAWABLE_FORMAT_RGBA8, Color.BLACK)
	_blow = ShaderMaterial.new()
	_blow.shader = preload("res://shaders/kit_strike.gdshader")
	_close = BlitMaterial.new()
	_close.blend_mode = BlitMaterial.BLEND_MODE_SUB
	var all := Gradient.new()
	all.colors = PackedColorArray([Color.WHITE, Color.WHITE])
	_white = GradientTexture2D.new()
	_white.width = 4
	_white.height = 4
	_white.gradient = all


## A blow here: metres across from the middle, how far the ground opens (0 to
## 1), and how much of the light is Taln's own.
func strike(at: Vector3, radius: float, open: float, ours: float) -> void:
	var middle: Vector2 = (Vector2(at.x, at.z) - map.position) * PER_METRE
	var half: float = radius * PER_METRE
	picture.blit_rect(Rect2i(Vector2i(middle - Vector2(half, half)), Vector2i.ONE * roundi(half * 2.0)), _white, Color(open, open, ours, fmod(drawn * 0.37, 1.0)), 0, _blow)
	drawn += 1
	_open_for = 1.0


## The ground closes over: seconds until an open crack is shut, a split gone, and
## Taln's light out of it.
func close(delta: float, seconds: Vector3) -> void:
	if _open_for <= 0.0:
		return
	_open_for -= delta / maxf(maxf(seconds.x, seconds.y), seconds.z)
	_left += Vector3(delta / seconds.x, delta / seconds.y, delta / seconds.z)
	# In whole steps of the picture's colours, or nothing would be taken off.
	if _left[_left.max_axis_index()] < STEP * 4.0:
		return
	var off: Vector3 = (_left / STEP).floor() * STEP
	_left -= off
	picture.blit_rect(Rect2i(Vector2i.ZERO, Vector2i(picture.get_width(), picture.get_height())), _white, Color(off.x, off.y, off.z, 0.0), 0, _close)
