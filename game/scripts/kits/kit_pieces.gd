class_name KitPieces
extends MultiMeshInstance3D
## Whoever falls breaks apart (P2-167, spec v2.78): the picture that was shown of
## him last comes down in six pieces, the way the blow went, and they lie there
## for a moment. All of it is told once, as he falls; the rest is worked out by
## kit_card_piece.gdshader. Looks only.

signal broke(at: Vector3, takes: Vector3)

const SHADER := preload("res://shaders/kit_card_piece.gdshader")
## Across and up. The shader has the same two.
const GRID := Vector2i(2, 3)
## What is said to it as to the cards.
const SAME: Array[StringName] = [&"pictures", &"inks", &"grain", &"foe_inks", &"army_inks", &"foe_line", &"army_line", &"flash_big"]

static var tuning: KitPiecesTuning = preload("res://data/tuning/kits/kit_pieces_tuning.tres")

## How many bodies have broken apart so far.
var broken: int = 0

var _ground: StationGround
var _look: ShaderMaterial
var _now: float = 0.0
## When the last of them has gone.
var _until: float = 0.0


func _init(run: KitRun, figures: KitFigures) -> void:
	_ground = run.get_node(^"StationGround")
	name = "KitPieces"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look = ShaderMaterial.new()
	_look.shader = SHADER
	for what in SAME:
		_look.set_shader_parameter(what, figures.material.get_shader_parameter(what))
	for what: StringName in [&"seconds", &"goes", &"gravity", &"apart", &"up", &"bounces", &"spins", &"light_lasts", &"flash"]:
		_look.set_shader_parameter(what, tuning.get(what))
	material_override = _look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = tuning.many * GRID.x * GRID.y
	for i in multimesh.instance_count:
		multimesh.set_instance_custom_data(i, Color(-1000.0, 0, 0, 0))
	custom_aabb = AABB(Vector3(-400, -60, -400), Vector3(800, 160, 800))
	visible = false
	run.swarm().enemy_broke.connect(_on_enemy_broke)


func _process(delta: float) -> void:
	_now += delta
	visible = _now < _until
	if visible:
		_look.set_shader_parameter("now", _now)


## This picture of somebody (FigurePictures.place), whose feet were there, going that way.
func apart(picture: Color, at: Vector3, going: Vector3, big: float = 1.0) -> void:
	if not tuning.on:
		return
	var pieces: int = GRID.x * GRID.y
	var first: int = broken % tuning.many * pieces
	var takes: Vector3 = (going * tuning.takes).limit_length(tuning.takes_most)
	var ground: float = minf(0.0, _ground.get_surface_height_at(at.x, at.z) - at.y)
	# A card has no way of its own to face, so its place says the rest.
	var told := Transform3D(takes, Vector3(big, ground, 0.0), Vector3.ZERO, at)
	for i in pieces:
		multimesh.set_instance_transform(first + i, told)
		multimesh.set_instance_color(first + i, picture)
		multimesh.set_instance_custom_data(first + i, Color(_now, i, float(broken % 997), 0.0))
	broken += 1
	broke.emit(at, takes)
	_until = _now + tuning.seconds


## One of his, or anybody else who is a card of his own.
func card_apart(card: FigureCard, going: Vector3) -> void:
	if card and card.is_visible_in_tree():
		apart(card.picture, card.global_position, going, card.global_basis.x.length())


## Whoever wasn't there leaves nothing.
func _on_enemy_broke(id: StringName, at: Vector3, going: Vector3, picture: Color) -> void:
	if id != KitStory.NOT_THERE:
		apart(picture, at, going)
