class_name KitPeople
extends MultiMeshInstance3D
## The people of Roshar (P2-57; as pixel pictures since P2-75, spec v1.89): a
## crowd of up to so many, each with a model, dyes and a pace of their own.
## Whoever has one says each frame where everybody stands (`stands`) and who is
## no longer there (`only`); they walk, run, stand about, talk with their
## hands, sit, duck and pick things up by themselves here.
##
## It is one MultiMesh, and its instances say in their colour which picture they
## show, as the swarm's do. A new picture is drawn when it is first asked for, so
## only so many of them change theirs in a frame (`people_a_frame`, `people_ms`),
## the nearest first.

## How somebody is told to be. By itself: walking when they get on, standing when they don't.
enum Doing { BY_ITSELF, RUNS, PICKS, SITS, DUCKS }

const MODELS: PackedScene = preload("res://art/models/kit_people.glb")
const NODES: Dictionary[StringName, String] = {&"robe": "PersonRobe", &"coat": "PersonCoat", &"old": "PersonOld", &"child": "PersonChild",
		&"load": "PersonLoad", &"fisher": "PersonFisher", &"basket": "PersonBasket"}
## Who goes along with whom, round and round.
const TRAVELLERS: Array[StringName] = [&"robe", &"load", &"coat", &"child", &"old", &"robe", &"coat", &"load", &"child", &"robe", &"load"]
const AT_THE_LAKE: Array[StringName] = [&"fisher", &"robe", &"fisher", &"child", &"coat", &"fisher", &"robe", &"old", &"child"]
## What Dye_A and Dye_B on the models become.
const DYES: Array[Array] = [[&"cloth", &"rock_light"], [&"day_high", &"day_low"], [&"rock_light", &"cloth"], [&"day_low", &"day_high"]]

## Where each kind of pose begins in a list of them, two of each until they walk.
const STANDS := 0
const WAYS_TO_STAND := 3
const TALKS := 6
const PICKS := 8
const SITS := 10
const DUCKS := 12
const WALKS := 14
const BEATS := 12
const RUNS := WALKS + BEATS

const BREATH := 0.95
const TALK_EVERY := 9.0
const TALK_FOR := 1.6
## Metres a second: slower is standing, faster is running.
const STILL := 0.25
const FAST := 3.7
## Nobody's place is told as often as a picture is drawn: they get there smoothly.
const EASE := 24.0
const JUMP := 2.5
## Whole, and one of them (kit_card.gdshader): they turn see-through before the eye.
const FOLK := 2.0
## A picture that nobody asks for makes room for others after a while.
const ASK_AGAIN := 90

var figures: KitFigures
var sorts: Array[StringName] = TRAVELLERS

var _at: PackedVector3Array = []
var _shown_at: PackedVector3Array = []
var _turned: PackedFloat32Array = []
var _pace: PackedFloat32Array = []
var _walked: PackedFloat32Array = []
var _doing: PackedByteArray = []
var _is_here: PackedByteArray = []
var _with: Array[StringName] = []
var _figure: PackedInt32Array = []
var _pose: PackedInt32Array = []
var _seen: Array[Vector3i] = []
var _asked: PackedInt32Array = []
var _clock: float = 0.0
var _frame: int = 0
var _fresh: PackedByteArray = []


## Room for this many, all of them there and none told where.
static func crowd(of: KitFigures, most: int, who: Array[StringName] = TRAVELLERS) -> KitPeople:
	var out := KitPeople.new()
	out.figures = of
	out.sorts = who
	out._set_up(most)
	return out


## The dyes and models of all of them, for the maps they are on.
static func read(of: KitFigures) -> void:
	for sort: StringName in NODES:
		for i in DYES.size():
			var tints: Dictionary[String, Color] = {"Dye_A": KitLook.PALETTE.color(DYES[i][0]), "Dye_B": KitLook.PALETTE.color(DYES[i][1])}
			of._add(_name(sort, i), MODELS, [NODES[sort]], KitLook.Whose.TALN, 0, tints)
		of.people_poses[sort] = _poses(sort)


static func _name(sort: StringName, dye: int) -> StringName:
	return StringName("kit_person_%s_%d" % [sort, dye])


func sort_of(i: int) -> StringName:
	return sorts[i % sorts.size()]


## How high the top of their head is.
func height_of(i: int) -> float:
	if figures == null or figures.pictures == null:
		return 1.62 * _basis(i, 0.0).get_scale().y
	return figures.pictures.get_height(_figure[i])


## Somebody is at this place, looks this way and does this. with: another model for now (&"basket"), the same dyes.
func stands(i: int, at: Vector3, turned: float, doing: Doing = Doing.BY_ITSELF, with: StringName = &"") -> void:
	_at[i] = at
	_turned[i] = turned
	_doing[i] = doing
	_is_here[i] = 1
	if _with[i] != with:
		_with[i] = with
		_dress(i)


## Nobody but the first so many is there.
func only(many: int) -> void:
	for i in _is_here.size():
		_is_here[i] = 1 if i < many else 0


func leaves(i: int) -> void:
	_is_here[i] = 0


func how_many() -> int:
	return _is_here.count(1)


## What somebody is shown doing now: a pose's number.
func pose_now(i: int) -> int:
	return _pose[i]


func _set_up(most: int) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# After the eye has moved.
	process_priority = 901
	_at.resize(most)
	_shown_at.resize(most)
	_turned.resize(most)
	_pace.resize(most)
	_walked.resize(most)
	_doing.resize(most)
	_is_here.resize(most)
	_with.resize(most)
	_figure.resize(most)
	_pose.resize(most)
	_seen.resize(most)
	_asked.resize(most)
	_fresh.resize(most)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	if figures and figures.pictures:
		multimesh.use_custom_data = true
		multimesh.mesh = figures.pictures.get_card_mesh()
		material_override = figures.pictures.get_card_material()
	else:
		multimesh.mesh = _person()
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/kit_people.gdshader")
		material_override = look
	multimesh.instance_count = most
	for i in most:
		_is_here[i] = 1
		_seen[i] = Vector3i(-1, 0, -1)
		_dress(i)
		_walked[i] = i * 0.37
		_fresh[i] = 1
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.ZERO))
		if multimesh.use_custom_data:
			multimesh.set_instance_color(i, Color(0, 0, 0, 0))
			multimesh.set_instance_custom_data(i, Color(0.0, 0.0, FOLK, 0.0))
		else:
			multimesh.set_instance_color(i, KitLook.PALETTE.color(DYES[_dye(i)][0]))


static func _dye(i: int) -> int:
	return (i * 7 + i / 5) % DYES.size()


func _dress(i: int) -> void:
	if figures and figures.pictures:
		_figure[i] = figures.pictures.find_figure(_name(_with[i] if _with[i] else sort_of(i), _dye(i)))
	_pose[i] = -1


func _process(delta: float) -> void:
	_clock += delta
	_frame += 1
	var many: int = _at.size()
	var ease_by: float = 1.0 - exp(-EASE * delta)
	var slow: float = 1.0 - exp(-9.0 * delta)
	var by_card: bool = figures != null and figures.pictures != null
	var whole: Transform3D = global_transform if is_inside_tree() else Transform3D.IDENTITY
	var eye: Vector3 = figures.run.camera().view_camera().global_position if by_card else Vector3.ZERO
	var wants: Array[Vector3] = []
	var poses: PackedInt32Array = []
	poses.resize(many)
	for i in many:
		if _is_here[i] == 0:
			if by_card:
				multimesh.set_instance_color(i, Color(0, 0, 0, 0))
				_pose[i] = -1
			else:
				multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), _at[i]))
			_fresh[i] = 1
			continue
		var was: Vector3 = _shown_at[i]
		var now: Vector3 = _at[i] if _fresh[i] == 1 or was.distance_squared_to(_at[i]) > JUMP * JUMP else was.lerp(_at[i], ease_by)
		var went: float = 0.0 if _fresh[i] == 1 else Vector2(now.x - was.x, now.z - was.z).length()
		_fresh[i] = 0
		_shown_at[i] = now
		_walked[i] += went
		_pace[i] = lerpf(_pace[i], went / maxf(delta, 0.0001), slow)
		if not by_card:
			multimesh.set_instance_transform(i, Transform3D(_basis(i, _turned[i]), now))
			continue
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, now))
		var there: Vector3 = whole * now
		if not figures.pictures.in_sight(there):
			continue
		var pose: int = _choose(i)
		var seen: Vector3i = figures.pictures.view(_figure[i], there, _turned[i] + whole.basis.get_euler().y, 1.0, _seen[i])
		poses[i] = pose
		if pose != _pose[i] or seen != _seen[i] or _frame - _asked[i] > ASK_AGAIN:
			# Whoever shows nothing yet comes before everybody.
			wants.append(Vector3(there.distance_squared_to(eye) - (1000000.0 if _pose[i] < 0 else 0.0) - (_frame - _asked[i]) * 20.0, i, 0.0))
	if wants.is_empty():
		return
	if wants.size() > figures.tuning.people_a_frame:
		wants.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	# One that was drawn before costs nothing, a new one a tenth of a millisecond or more.
	var since: int = Time.get_ticks_usec()
	for k in mini(wants.size(), figures.tuning.people_a_frame):
		if k > 0 and Time.get_ticks_usec() - since > figures.tuning.people_ms * 1000.0:
			break
		var i: int = int(wants[k].y)
		_seen[i] = figures.pictures.view(_figure[i], whole * _shown_at[i], _turned[i] + whole.basis.get_euler().y, 1.0, _seen[i])
		_pose[i] = poses[i]
		_asked[i] = _frame
		var all: Array = figures.people_poses[_with[i] if _with[i] else sort_of(i)]
		multimesh.set_instance_color(i, figures.pictures.place(_figure[i], all[_pose[i]], _seen[i].x, _seen[i].y, _seen[i].z))


## The pose somebody should have now.
func _choose(i: int) -> int:
	var own: float = i * 1.618
	var beat: int = int(floorf(_clock / BREATH + own)) % 2
	match _doing[i]:
		Doing.PICKS:
			return PICKS + int(floorf(_clock * 2.6 + own)) % 2
		Doing.SITS:
			return SITS + beat
		Doing.DUCKS:
			return DUCKS + int(floorf(_clock * 3.0 + own)) % 2
	if _pace[i] > STILL:
		var runs: bool = _doing[i] == Doing.RUNS or _pace[i] > FAST
		var stride: float = height_of(i) * (1.35 if runs else 0.92)
		return (RUNS if runs else WALKS) + int(fposmod(_walked[i] / stride, 1.0) * BEATS)
	if fposmod(_clock + own * 3.7, TALK_EVERY) < TALK_FOR:
		return TALKS + int(floorf(_clock * 2.2 + own)) % 2
	return STANDS + (i % WAYS_TO_STAND) * 2 + beat


# --- how they move ------------------------------------------------------------------

static func _poses(sort: StringName) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	var none := Vector2.ZERO
	# Arms at their sides, folded, one hand at the sash.
	for arms: Array in [[Vector2(0.04, -0.04), Vector2(0.2, 0.25)], [Vector2(0.42, 0.5), Vector2(1.75, 1.6)], [Vector2(0.05, -0.25), Vector2(0.2, 1.35)]]:
		out.append(FigurePoses.pose(none, Vector2(-0.05, -0.05), arms[0], arms[1]))
		out.append(FigurePoses.pose(none, Vector2(-0.05, -0.05), arms[0] + Vector2(0.05, 0.05), arms[1], 0.06, 0.0, 0.0, 0.012))
	out.append(FigurePoses.pose(none, Vector2(-0.05, -0.05), Vector2(0.7, 0.1), Vector2(1.3, 0.5), -0.12))
	out.append(FigurePoses.pose(none, Vector2(-0.05, -0.05), Vector2(1.05, 0.15), Vector2(0.75, 0.6), 0.1))
	out.append(FigurePoses.pose(Vector2(0.55, 0.2), Vector2(-0.75, -0.7), Vector2(1.35, 1.2), Vector2(0.15, 0.2), 0.2, 0.0, 1.0, -0.12))
	out.append(FigurePoses.pose(Vector2(0.65, 0.3), Vector2(-0.95, -0.85), Vector2(1.6, 1.5), Vector2(0.1, 0.1), 0.25, 0.0, 1.15, -0.2))
	out.append(FigurePoses.pose(Vector2(1.45, 1.35), Vector2(-1.35, -1.25), Vector2(0.5, 0.45), Vector2(0.7, 0.8), 0.0, 0.0, 0.0, -0.62))
	out.append(FigurePoses.pose(Vector2(1.45, 1.35), Vector2(-1.35, -1.25), Vector2(0.55, 0.5), Vector2(0.7, 0.8), 0.12, 0.0, 0.03, -0.61))
	out.append(FigurePoses.pose(Vector2(1.0, 0.7), Vector2(-1.6, -1.5), Vector2(2.3, 2.2), Vector2(1.0, 1.1), 0.4, 0.0, 0.5, -0.34))
	out.append(FigurePoses.pose(Vector2(1.05, 0.75), Vector2(-1.7, -1.6), Vector2(2.4, 2.1), Vector2(1.1, 0.95), 0.5, 0.0, 0.58, -0.38))
	var walk := FigurePoses.Gait.new(0.46, 0.42, 0.03)
	var run := FigurePoses.Gait.new(0.82, 0.8, 0.24, 3.4)
	if sort == &"old":
		walk = FigurePoses.Gait.new(0.3, 0.2, 0.05)
		run = FigurePoses.Gait.new(0.5, 0.3, 0.12)
	elif sort == &"load":
		walk = FigurePoses.Gait.new(0.42, 0.25, 0.1)
	out.append_array(FigurePoses.stride(walk, BEATS))
	out.append_array(FigurePoses.stride(run, BEATS))
	for i in out.size():
		if sort == &"old":
			# The stick is in that hand.
			out[i][5] *= 0.15
			out[i][7] = 0.12
		elif sort == &"load" and i < TALKS:
			# Both thumbs under the straps.
			for k in 2:
				out[i][4 + k] = 0.35
				out[i][6 + k] = 1.9
		elif sort == &"basket":
			# One hand up at it, both when they run.
			out[i][5] = 2.65
			out[i][7] = 0.35
			if i >= RUNS:
				out[i][4] = 2.65
				out[i][6] = 0.35
	return out


# --- without pictures ---------------------------------------------------------------

static func _basis(i: int, turned: float) -> Basis:
	return Basis(Vector3.UP, turned).scaled(Vector3.ONE * (0.6 if i % 7 == 3 else 0.86 + 0.2 * fposmod(i * 0.618, 1.0)))


static func _person() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A cloak, shoulders, a face, a hood over it, and a bundle on the back.
	for piece: Array in [[KitLook.post(0.17, 0.32, 1.2, 6), Vector3(0.0, 0.6, 0.0), 0.0], [KitLook.box(Vector3(0.46, 0.2, 0.26)), Vector3(0.0, 1.17, 0.0), 0.0],
			[KitLook.box(Vector3(0.22, 0.26, 0.22)), Vector3(0.0, 1.41, -0.03), 1.0], [KitLook.box(Vector3(0.28, 0.16, 0.28)), Vector3(0.0, 1.56, 0.03), 0.5],
			[KitLook.box(Vector3(0.3, 0.42, 0.2)), Vector3(0.05, 0.98, 0.24), 0.5]]:
		var arrays: Array = (piece[0] as PrimitiveMesh).get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.set_uv(Vector2(piece[2], 0.0))
			tool.set_normal(ways[index])
			tool.add_vertex(points[index] + (piece[1] as Vector3))
	return tool.commit()
