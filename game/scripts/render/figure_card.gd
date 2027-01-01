class_name FigureCard
extends MultiMeshInstance3D
## One figure shown as pictures that face the eye (P2-44): Taln, or one of his
## army. Whoever owns it says what pose to take; it goes there over a moment, a
## few pictures on the way, and picks the side, the height and the size of
## pixel to show from where the eye is.
##
## It is a MultiMesh of one so that it can say with its colour and custom data
## what the swarm's instances say, and share their material.

## Pictures between one pose and the next.
const STAGES := 5

var pictures: FigurePictures
var figure: int = -1
## Its bearing, when its parent doesn't turn with it.
var face: float = 0.0
## What kit_card.gdshader is told besides the picture.
var ember: float = 0.0
var flash: float = 0.0
var rooted: float = 0.0

## The picture on it now (FigurePictures.place).
var picture := Color(0, 0, 0, 0)

var _seen := Vector3i(-1, 0, -1)
var _doing: StringName = &""
var _from: PackedFloat32Array
var _shown: PackedFloat32Array
var _since: float = 0.0
var _over: float = 0.0


func set_up(of: FigurePictures, called: StringName) -> void:
	pictures = of
	figure = of.find_figure(called)
	# Only its place is between two ticks, and that is its parent's: the numbers must arrive as they are.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = of.get_card_mesh()
	multimesh.instance_count = 1
	multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	multimesh.set_instance_color(0, Color(0, 0, 0, 0))
	material_override = of.get_card_material()
	var reach: float = of.get_height(figure) * 1.5
	custom_aabb = AABB(Vector3(-reach, -reach, -reach), Vector3(reach, reach, reach) * 2.0)


## Takes this pose, over this many seconds if it was doing something else.
func take(doing: StringName, pose: PackedFloat32Array, seconds: float = 0.1) -> void:
	if doing != _doing:
		_doing = doing
		_from = _shown
		_since = 0.0
		_over = seconds if not _from.is_empty() else 0.0
	var share: float = 1.0 if _over <= 0.0 else minf(1.0, _since / _over)
	if share < 1.0:
		pose = FigurePoses.between(_from, pose, floorf(share * STAGES) / STAGES)
	_shown = pose


## After take, once a frame.
func show_now(delta: float) -> void:
	_since += delta
	if _shown.is_empty() or figure < 0:
		return
	var yaw: float = global_rotation.y + face
	_seen = pictures.view(figure, global_position, yaw, global_basis.x.length(), _seen)
	picture = pictures.place(figure, _shown, _seen.x, _seen.y, _seen.z)
	multimesh.set_instance_color(0, picture)
	multimesh.set_instance_custom_data(0, Color(ember, flash, 1.0, rooted))


func doing_now() -> StringName:
	return _doing


func shown_pose() -> PackedFloat32Array:
	return _shown
