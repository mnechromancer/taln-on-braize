class_name KitWarm
extends Node3D
## What a graphics card has to get ready before it can draw a thing for the first time
## (P2-185, spec v2.96). If that thing first shows up in the middle of a fight, the picture
## stands still for as long as it takes: 0.6 seconds once on a MacBook Air, most likely as
## the first Skater marked its lane. So whatever is only made later in a run is here once before it begins:
## a mark on the ground as something nobody sees (the engine gets it ready all the same),
## and each kind of line and shape of the HUD in a corner, without a color, while the
## start screen comes up.
##
## A new shader that no scene has from its beginning goes into MARKS.

const MARKS: Array[Shader] = [
	preload("res://shaders/kit_lane.gdshader"),
	preload("res://shaders/kit_grip.gdshader"),
	preload("res://shaders/kit_wheel.gdshader"),
]
const OVER_THE_PICTURE: Array[Shader] = [
	preload("res://shaders/kit_hurt.gdshader"),
	preload("res://shaders/agony_vignette.gdshader"),
]
## Pictures the shapes are there for.
const SHOWN := 3

## The shapes are needed once for as long as the game is open.
static var _had_shapes: bool = false

var _shapes: CanvasLayer
var _left: int = SHOWN


func _init() -> void:
	name = "KitWarm"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for shader in MARKS:
		var look := ShaderMaterial.new()
		look.shader = shader
		var mark: MeshInstance3D = KitLook.part(PlaneMesh.new(), look)
		mark.visible = false
		add_child(mark)
	set_process(not _had_shapes)
	if _had_shapes:
		return
	_had_shapes = true
	_shapes = CanvasLayer.new()
	_shapes.layer = -1
	var all := Control.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.draw.connect(_draw_shapes.bind(all))
	_shapes.add_child(all)
	for shader in OVER_THE_PICTURE:
		var one := ColorRect.new()
		one.material = ShaderMaterial.new()
		(one.material as ShaderMaterial).shader = shader
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.size = Vector2.ONE
		_shapes.add_child(one)
	add_child(_shapes)


func _process(_delta: float) -> void:
	_left -= 1
	if _left < 0:
		_shapes.queue_free()
		_shapes = null
		set_process(false)


## One of each kind the engine tells apart.
static func _draw_shapes(on: Control) -> void:
	var none := Color(0.0, 0.0, 0.0, 0.0)
	var box := StyleBoxFlat.new()
	box.bg_color = none
	box.set_corner_radius_all(2)
	on.draw_rect(Rect2(0.0, 0.0, 4.0, 4.0), none)
	on.draw_rect(Rect2(0.0, 0.0, 4.0, 4.0), none, false, 1.0)
	on.draw_style_box(box, Rect2(0.0, 0.0, 6.0, 6.0))
	on.draw_line(Vector2.ZERO, Vector2(4.0, 4.0), none)
	on.draw_line(Vector2.ZERO, Vector2(4.0, 4.0), none, 2.0)
	on.draw_circle(Vector2(3.0, 3.0), 2.0, none)
	on.draw_arc(Vector2(3.0, 3.0), 2.0, 0.0, 3.0, 6, none)
	on.draw_arc(Vector2(3.0, 3.0), 2.0, 0.0, 3.0, 6, none, 2.0)
