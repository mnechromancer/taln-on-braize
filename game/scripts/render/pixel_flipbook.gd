class_name PixelFlipbook
extends MeshInstance3D
## A one-shot flipbook from the 2D pixel layer (P3-04), played once where it
## is put and then freed: the dust of a Stoneward slam, and later sparks and
## bursts. Drawn by shaders/pixel_flipbook.gdshader at one sprite pixel per
## internal pixel; its origin is the sheet's anchor (bottom centre: put it on
## the ground). Steps in game time at the sheet's own fps.

const SHADER: Shader = preload("res://shaders/pixel_flipbook.gdshader")

static var _quad: QuadMesh

var sheet: PixelSheet
var elapsed: float = 0.0
var _material: ShaderMaterial


## Plays `asset` once at `at` (world), as a child of `parent`.
static func play(parent: Node, asset: StringName, at: Vector3) -> PixelFlipbook:
	var book := PixelFlipbook.new()
	book.sheet = PixelSheet.named(asset)
	parent.add_child(book)
	book.global_position = at
	return book


func _ready() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
	mesh = _quad
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The shader places the quad on screen itself; keep it from being culled.
	extra_cull_margin = 4.0
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	# Drawn after the ground effects it bursts over, such as Settle's crack cone.
	_material.render_priority = 1
	_material.set_shader_parameter(&"sheet", sheet.texture)
	_material.set_shader_parameter(&"frames", sheet.frame_count())
	_material.set_shader_parameter(&"frame_px", Vector2(sheet.frame_size))
	_material.set_shader_parameter(&"frame_index", 0)
	material_override = _material


func frame() -> int:
	return floori(elapsed * sheet.fps)


func _process(delta: float) -> void:
	elapsed += delta
	var f: int = frame()
	if f >= sheet.frame_count():
		queue_free()
		return
	_material.set_shader_parameter(&"frame_index", f)
