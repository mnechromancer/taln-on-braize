class_name KitFigures
extends Node
## Everybody on the four-kit run as pixel pictures (P2-44, spec v1.58): reads
## the models of Taln, the swarm and the army, says how each of them moves, and
## hands them to FigurePictures, which draws a picture when somebody is first
## seen that way. The swarm shows its own (SwarmType.figure); Taln has a
## KitTalnCard and a KitUnit a FigureCard.
##
## `--look=plain` after `--` leaves all of it out, and so does the tuning.

const FOES: PackedScene = preload("res://art/models/kit_foes.glb")
## The ones with a trade, and the elites (P2-49).
const TRADES: PackedScene = preload("res://art/models/kit_trades.glb")
## The Fused (P2-173), on Roshar and in a hold on Braize.
const FUSED := "res://art/models/kit_fused.glb"
const ARMY: PackedScene = preload("res://art/models/kit_army.glb")
const TALN: PackedScene = preload("res://art/models/taln.glb")
## As he was on Roshar (P2-59): no scars, whole plate, a cloak.
const TALN_BEFORE: PackedScene = preload("res://art/models/taln_before.glb")
const SHADER: Shader = preload("res://shaders/kit_card.gdshader")
const BEHIND: Shader = preload("res://shaders/kit_card_behind.gdshader")
## What the two of them have to be told alike: where a card stands.
const WHERE: Array[StringName] = [&"pictures", &"grain", &"see_through", &"see_through_high", &"line_gone", &"thins_over", &"him_gone", &"lift_step", &"foe_inks"]
## One of his with its shield up before somebody (KitRanks).
static var brace_pose: PackedFloat32Array = FigurePoses.pose(Vector2(0.55, -0.45), Vector2(-0.6, -0.2), Vector2(1.2, 1.2), Vector2(0.45, 0.45), 0.05, 0.0, 0.2, -0.07)
## How one of them ducks before it leaps, and how it is in the air.
static var DUCKS: PackedFloat32Array = FigurePoses.pose(Vector2(1.15, 0.5), Vector2(-1.7, -1.5), Vector2(-0.6, -0.6), Vector2(0.5, 0.5), 0.35, 0.2, 0.45, -0.38)
static var LEAPS: PackedFloat32Array = FigurePoses.pose(Vector2(1.0, -0.5), Vector2(-1.4, -0.8), Vector2(2.4, 2.4), Vector2(0.3, 0.3), 0.0, 0.8, 0.25)
const BREATHS := 8
const BLOWS := 8
## Poses of drawing back, and how far: this share of the blow, the other way.
const DRAWS := 3
const DRAWS_BACK := 0.6

@export var tuning: KitFigureTuning = preload("res://data/tuning/kits/kit_figure_tuning.tres")

var run: KitRun
## Null while everybody is drawn as before.
var pictures: FigurePictures
var material: ShaderMaterial
## What shows of theirs through his own walls (P2-125). Null: nothing does.
var behind: ShaderMaterial
## Whoever fell, in pieces.
var pieces: KitPieces
var card: KitTalnCard

## The poses of the people on Roshar, by who they are (KitPeople).
var people_poses: Dictionary[StringName, Array] = {}

var _view: PixelView
var _last_ink: int = 0
## Poses of the army, by sort: "walk" (the gait), "stand", "act", and its stride.
var _moves: Dictionary[StringName, Dictionary] = {}
## How many bodies each of the army has.
var _bodies: Dictionary[StringName, int] = {}


func set_up(of: KitRun) -> void:
	run = of
	# After everybody has asked for theirs, and the camera has moved.
	process_priority = 900
	if not tuning.on or OS.get_cmdline_user_args().has("--look=plain"):
		return
	pictures = FigurePictures.new()
	pictures.set_room(tuning.layers, tuning.ms_a_frame)
	pictures.set_grain(tuning.grain)
	pictures.set_sides(tuning.sides)
	pictures.set_lift_step(tuning.lift_step)
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("pictures", pictures.get_texture())
	material.set_shader_parameter("inks", pictures.get_inks())
	material.set_shader_parameter("grain", tuning.grain)
	material.set_shader_parameter("see_through", tuning.see_through)
	material.set_shader_parameter("see_through_high", tuning.see_through_high)
	material.set_shader_parameter("line_gone", tuning.line_gone)
	material.set_shader_parameter("thins_over", tuning.thins_over)
	material.set_shader_parameter("him_gone", tuning.him_gone)
	material.set_shader_parameter("lift_step", tuning.lift_step)
	material.set_shader_parameter("flash_big", tuning.flash_big)
	pictures.set_card(QuadMesh.new(), material)
	# By the number of an ink the shader knows whose it is: theirs first, then his army's, then his.
	_read_foes()
	_read_trades()
	if run.layout.goal == KitMapLayout.Goal.TOWN:
		_read_copy()
	_read_fused()
	material.set_shader_parameter("foe_inks", _last_ink)
	pictures.next_side()
	_read_army()
	material.set_shader_parameter("army_inks", _last_ink)
	pictures.next_side()
	_add(&"taln", _him(), ["Taln", "Gem"], KitLook.Whose.TALN)
	if run.layout.goal == KitMapLayout.Goal.WELL and KitWear.tuning.on:
		for times in range(1, KitWear.tuning.after.size() + 1):
			_add(KitWear.called(times), KitWear.MODELS, ["Worn%d" % times, "Gem%d" % times], KitLook.Whose.TALN)
	if run.layout.goal != KitMapLayout.Goal.WELL:
		KitPeople.read(self)
	var sides: KitSidesTuning = KitLook.sides
	material.set_shader_parameter("foe_line", KitLook.PALETTE.color(&"sky").lerp(KitLook.foe_light(), sides.foe_line))
	material.set_shader_parameter("army_line", KitLook.PALETTE.color(&"sky").lerp(KitLook.kit_color(&"summon"), sides.army_line))
	material.set_shader_parameter("light_out", KitLook.PALETTE.color(&"sky").lerp(KitLook.PALETTE.color(&"ground_base"), 0.3))
	material.set_shader_parameter("him_below", tuning.him_below)
	material.set_shader_parameter("him_below_line", KitLook.PALETTE.color(&"sky").lerp(KitLook.kit_color(&"meteor"), tuning.him_below_line))
	material.set_shader_parameter("army_near", KitLook.PALETTE.color(&"sky").lerp(KitLook.kit_color(&"summon"), sides.army_line_near))
	for node: Node in run.find_children("*", "PixelView", true, false):
		_view = node as PixelView
	_show_behind()
	run.swarm().set_pictures(pictures)
	pieces = KitPieces.new(run, self)
	add_child(pieces)
	card = KitTalnCard.new()
	card.name = "Card"
	card.show_him(self)
	RenderingServer.frame_pre_draw.connect(pictures.flush)


## Whoever of theirs is behind stone he raised shows through it: from behind his own
## wall he couldn't see whom a push would take along.
func _show_behind() -> void:
	if tuning.behind_line <= 0.0:
		return
	behind = ShaderMaterial.new()
	behind.shader = BEHIND
	for what in WHERE:
		behind.set_shader_parameter(what, material.get_shader_parameter(what))
	behind.set_shader_parameter("color", KitLook.foe_light())
	behind.set_shader_parameter("line_shows", tuning.behind_line)
	behind.set_shader_parameter("fill_shows", tuning.behind_fill)
	# After the line round everything (PixelView's quad).
	behind.render_priority = 10
	material.next_pass = behind


func _exit_tree() -> void:
	if pictures and RenderingServer.frame_pre_draw.is_connected(pictures.flush):
		RenderingServer.frame_pre_draw.disconnect(pictures.flush)


func _process(_delta: float) -> void:
	if pictures == null:
		return
	var eye: Camera3D = run.camera().view_camera()
	var seen: Vector2 = Vector2(_view.internal_size) if _view and _view.pixel_on and _view.internal_size.y > 0 else get_viewport().get_visible_rect().size
	var half: float = tan(deg_to_rad(eye.fov) * 0.5)
	# A pixel of theirs doubles where the ground's does.
	pictures.look(eye.global_position, seen.y / (_view.finer() if _view else 1.0) / (2.0 * half))
	material.set_shader_parameter("him_ahead", ahead_of(eye.global_position))
	# Not where he can't see his hands: it would give away who is there.
	var through: ShaderMaterial = null if run.story.dark else behind
	if material.next_pass != through:
		material.next_pass = through
	# As far to the side as the picture's corners.
	pictures.set_sight(-eye.global_basis.z, cos(atan(half * Vector2(seen.x / seen.y, 1.0).length())))


## How far before him the nearest to the eye of those stands who are between the two,
## and a little more: so much nearer he is drawn (P2-109). A brute that got behind him
## hid him, and he had no way to see what he did.
func ahead_of(eye: Vector3) -> float:
	var him: Vector3 = run.taln().global_position + Vector3.UP
	var most: float = minf(tuning.ahead_most, him.distance_to(eye) - 0.5)
	if most <= 0.0 or eye.y < 0.0:
		return 0.0
	var way: Vector3 = him.direction_to(eye)
	var swarm: SwarmServer = run.swarm()
	var found: float = 0.0
	for slot: int in swarm.indices_in_radius(him - Vector3.UP, most):
		found = maxf(found, _before(swarm.get_enemy_position(slot), him, way))
	for unit in run.units():
		found = maxf(found, _before(unit.global_position, him, way))
	return minf(found + 1.0, most) if found > 0.0 else 0.0


## How far along the way to the eye somebody stands, or 0 where he hides nothing.
func _before(foot: Vector3, him: Vector3, way: Vector3) -> float:
	var off: Vector3 = foot + Vector3.UP - him
	var along: float = off.dot(way)
	return along if along > 0.1 and (off - way * along).length() < tuning.ahead_wide else 0.0


## A card for one of the army in one of its sort's bodies, or null while everybody is drawn
## as before.
func card_for(sort: StringName, body: int = 0) -> FigureCard:
	if pictures == null or not _moves.has(sort):
		return null
	var out := FigureCard.new()
	var called := StringName("kit_%s" % sort)
	out.set_up(pictures, other_body(called, body) if body > 0 and body < bodies(sort) else called)
	out.ember = 1.0
	return out


## How many bodies one of the army may have.
func bodies(sort: StringName) -> int:
	return _bodies.get(sort, 1)


## The one that fewest of those who stand now have (P2-156): there are only a few of them,
## so two alike beside each other are seen at once.
func next_body(sort: StringName) -> int:
	var many := PackedInt32Array()
	many.resize(bodies(sort))
	# Not run.units(): two may get up in the same tick.
	for unit: KitUnit in run.structures().of_kind(StringName("kit_%s" % sort)):
		if unit.body < many.size():
			many[unit.body] += 1
	var fewest: int = 0
	for i in many.size():
		if many[i] < many[fewest]:
			fewest = i
	return fewest


## What one of the army looks like now. walked: metres since it got up.
func pose_of(sort: StringName, doing: StringName, walked: float) -> PackedFloat32Array:
	var moves: Dictionary = _moves[sort]
	if doing != &"walk" and doing != &"rush":
		return moves[doing]
	var beat: float = floorf(fposmod(walked / float(moves["stride"]), 1.0) * tuning.beats)
	var step: PackedFloat32Array = FigurePoses.step(moves["walk"], (beat + 0.5) / tuning.beats * TAU)
	return step if doing == &"walk" else _as_it_draws_back(step, moves["ready"], moves["walk"])


## A step with a blow in it. Whoever goes on four puts his head down, the others have
## their arms free.
static func _as_it_draws_back(step: PackedFloat32Array, ready: PackedFloat32Array, gait: FigurePoses.Gait) -> PackedFloat32Array:
	var out: PackedFloat32Array = step.duplicate()
	for i: int in ([8] if gait.wrist > 0.0 else [4, 5, 6, 7, 8]):
		out[i] = ready[i]
	return out


func _add(called: StringName, scene: PackedScene, nodes: PackedStringArray, side: KitLook.Whose, coarse: int = 0,
		tints: Dictionary[String, Color] = {}) -> FigureModel:
	var model: FigureModel = FigureModel.read(scene, nodes, pictures, KitLook.worn.bind(side), tints)
	_last_ink = maxi(_last_ink, model.last_ink)
	pictures.add_figure(called, model.corners, model.inks, model.parts, model.joints, coarse)
	return model


# --- the swarm -------------------------------------------------------------------

func _read_foes() -> void:
	var stand: PackedFloat32Array = FigurePoses.pose(Vector2.ZERO, Vector2(-0.05, -0.05), Vector2.ZERO, Vector2(0.1, 0.1))
	var limp: PackedFloat32Array = FigurePoses.pose(Vector2(1.05, 0.55), Vector2(-0.75, -0.95), Vector2(1.55, 2.25), Vector2(0.35, 0.15), -0.45, 0.55, -0.75)
	var reach: PackedFloat32Array = FigurePoses.pose(Vector2(0.35, -0.3), Vector2(-0.25, -0.15), Vector2(1.75, 1.35), Vector2(0.45, 0.55), 0.0, 0.0, 0.28)
	# Both arms up and back, so that he sees from afar who is about to strike.
	var over: PackedFloat32Array = FigurePoses.pose(Vector2(-0.15, 0.35), Vector2(-0.35, -0.2), Vector2(2.65, 2.35), Vector2(0.5, 0.65), -0.15, 0.0, -0.14, -0.03)
	_foe(&"kit_walker", "KitWalker", FigurePoses.Gait.new(), stand, reach, limp, FOES, 0, {}, KitLook.Whose.THEIRS, over)
	# Before it jumps, in the air, and down on its hands after (KitMinds).
	_poses(&"kit_walker",
			FigurePoses.pose(Vector2(1.25, 0.85), Vector2(-1.75, -1.6), Vector2(-0.75, -0.75), Vector2(0.35, 0.35), 0.45, 0.0, 0.55, -0.42),
			FigurePoses.pose(Vector2(0.75, -0.45), Vector2(-1.1, -0.6), Vector2(2.5, 2.3), Vector2(0.25, 0.35), 0.15, 0.0, 0.3),
			FigurePoses.pose(Vector2(1.35, 0.35), Vector2(-1.7, -1.35), Vector2(1.15, 0.95), Vector2(0.1, 0.1), 0.35, 0.0, 0.95, -0.42))
	_foe(&"kit_brute", "KitBrute", FigurePoses.Gait.new(0.5, 0.45, 0.06), stand, reach, limp, FOES, 0, {}, KitLook.Whose.THEIRS, over)
	_foe(&"kit_slinger", "KitSlinger", FigurePoses.Gait.new(0.45, 0.2), stand,
			FigurePoses.pose(Vector2(0.25, -0.25), Vector2(-0.15, -0.1), Vector2(0.25, 1.1), Vector2(0.35, 0.55), 0.0, 0.0, 0.22), limp, FOES, 0, {}, KitLook.Whose.THEIRS,
			FigurePoses.pose(Vector2(-0.3, 0.45), Vector2(-0.3, -0.25), Vector2(0.95, -1.5), Vector2(0.2, 0.75), -0.05, 0.0, -0.22, -0.03))
	_foe(&"kit_runner", "KitRunner", FigurePoses.Gait.new(0.6, 0.62, 0.0, 0.0, 0.8), FigurePoses.pose(),
			FigurePoses.pose(Vector2(-0.45, -0.35), Vector2(-0.15, -0.2), Vector2(0.95, 0.75), Vector2(-0.25, -0.35), -0.35, 0.0, 0.0, 0.1),
			FigurePoses.pose(Vector2(-0.85, 0.75), Vector2(-0.85, -0.55), Vector2(1.15, -0.65), Vector2(-0.65, -0.45), -0.45), FOES, 0, {}, KitLook.Whose.THEIRS,
			FigurePoses.pose(Vector2(0.6, 0.45), Vector2(-1.05, -0.95), Vector2(0.75, 0.6), Vector2(-0.95, -0.85), 0.4, 0.0, -0.05, -0.15))
	_poses(&"kit_runner",
			FigurePoses.pose(Vector2(0.75, 0.6), Vector2(-1.35, -1.25), Vector2(0.95, 0.8), Vector2(-1.15, -1.05), 0.25, 0.0, -0.12, -0.2),
			FigurePoses.pose(Vector2(-0.95, -0.8), Vector2(-0.35, -0.3), Vector2(1.2, 1.05), Vector2(-0.35, -0.3), 0.3, 0.0, -0.25),
			FigurePoses.pose(Vector2(0.95, -0.5), Vector2(-1.2, -0.5), Vector2(1.3, -0.35), Vector2(-0.45, -0.55), -0.4, 0.3, 0.15, -0.24))


func _foe(called: StringName, node: String, gait: FigurePoses.Gait, stand: PackedFloat32Array, blow: PackedFloat32Array, limp: PackedFloat32Array,
		from: PackedScene = FOES, coarse: int = 0, tints: Dictionary[String, Color] = {}, whose: KitLook.Whose = KitLook.Whose.THEIRS,
		ready: PackedFloat32Array = []) -> void:
	_add(called, from, [node], whose, coarse, tints)
	var figure: int = pictures.find_figure(called)
	var up: PackedFloat32Array = stand.duplicate()
	up[FigurePoses.RAISED] += 0.015
	up[4] += 0.05
	up[5] += 0.05
	# Before a blow it draws back, also on its way to him (P2-166).
	if ready.is_empty():
		ready = FigurePoses.between(stand, blow, -DRAWS_BACK)
	var steps: Array[PackedFloat32Array] = FigurePoses.stride(gait, tuning.beats)
	pictures.set_frames(figure, FigurePictures.DOING_WALK, FigurePoses.flat(steps))
	for i in steps.size():
		steps[i] = _as_it_draws_back(steps[i], ready, gait)
	pictures.set_frames(figure, FigurePictures.DOING_RUSH, FigurePoses.flat(steps))
	pictures.set_frames(figure, FigurePictures.DOING_READY, FigurePoses.flat(FigurePoses.into(stand, ready, DRAWS)))
	pictures.set_frames(figure, FigurePictures.DOING_STAND, FigurePoses.flat(FigurePoses.breath(stand, up, BREATHS)))
	pictures.set_frames(figure, FigurePictures.DOING_STRIKE, FigurePoses.flat(FigurePoses.through(ready, blow, stand, BLOWS)))
	pictures.set_frames(figure, FigurePictures.DOING_THROWN, limp)
	# Another body of the same kind moves alike.
	var others: PackedStringArray = tuning.others.get(called, PackedStringArray())
	for i in others.size():
		_foe(other_body(called, i + 1), others[i], gait, stand, blow, limp, from, coarse, tints, whose, ready)


## What another body of a kind is called, from 1 on.
static func other_body(called: StringName, which: int) -> StringName:
	return StringName("%s_%d" % [called, which])


## Somebody of theirs who has just come gets one of its kind's bodies (P2-137).
func dress(slot: int) -> void:
	if pictures == null or slot < 0:
		return
	var swarm: SwarmServer = run.swarm()
	var called: StringName = swarm.get_enemy_type(slot).figure
	var body: StringName = body_of(swarm.get_enemy_serial(slot), called)
	if body != called:
		swarm.set_enemy_figure(slot, body)


## The body of the so-manieth who came. By no dice, so that a run with the same seed goes
## the same; not by turns either: every second of them isn't there at one of his stations,
## and he could tell by the body.
func body_of(serial: int, called: StringName) -> StringName:
	var many: int = tuning.others.get(called, PackedStringArray()).size()
	var which: int = posmod(hash(serial), many + 1)
	return other_body(called, which) if which > 0 else called


## Who walks behind a slab keeps its arms on it; an elite also crouches, leaps
## and is left open (SwarmServer.set_enemy_pose).
func _his_plate() -> Dictionary[String, Color]:
	var palette: Palette = KitLook.PALETTE
	return {"Env_HisPlate": palette.color(&"bone"), "Sig_HisStrap": palette.color(&"stoneward_dark"), "Sig_HisLight": palette.color(&"agony_light")}


## The Skater goes on its blades and hardly lifts them; the Lifter hangs.
func _read_fused() -> void:
	var from: PackedScene = load(FUSED)
	var limp: PackedFloat32Array = FigurePoses.pose(Vector2(1.05, 0.55), Vector2(-0.75, -0.95), Vector2(1.55, 2.25), Vector2(0.35, 0.15), -0.45, 0.55, -0.75)
	var open: PackedFloat32Array = FigurePoses.pose(Vector2(1.0, -0.3), Vector2(-1.3, -0.9), Vector2(0.55, 0.45), Vector2(0.1, 0.1), 0.5, 0.3, 0.75, -0.25)

	var low: PackedFloat32Array = FigurePoses.pose(Vector2(0.15, -0.15), Vector2(-0.1, -0.1), Vector2(-0.1, -0.1), Vector2(0.1, 0.1))
	var slash: PackedFloat32Array = FigurePoses.pose(Vector2(0.5, -0.5), Vector2(-0.3, -0.2), Vector2(1.9, 0.4), Vector2(0.2, 0.3), 0.0, 0.2, 0.3)
	_foe(&"fused_skater", "FusedSkater", FigurePoses.Gait.new(0.5, 0.3, 0.1), low, slash, limp, from)
	_poses(&"fused_skater",
			FigurePoses.pose(Vector2(0.8, 0.1), Vector2(-1.2, -0.7), Vector2(-0.5, -0.5), Vector2(0.3, 0.3), 0.2, 0.2, 0.35, -0.24),
			FigurePoses.pose(Vector2(0.9, -0.75), Vector2(-0.9, -0.15), Vector2(-0.7, -0.7), Vector2(0.1, 0.1), 0.1, 0.5, 0.45, -0.2),
			open)

	var wide: PackedFloat32Array = FigurePoses.pose(Vector2(0.05, -0.05), Vector2(-0.05, -0.05), Vector2(0.05, 0.05), Vector2(0.1, 0.1))
	var scoops: PackedFloat32Array = FigurePoses.pose(Vector2(0.4, -0.4), Vector2(-0.2, -0.2), Vector2(2.3, 2.3), Vector2(0.3, 0.3), -0.2, 0.0, -0.2)
	_foe(&"fused_diver", "FusedDiver", FigurePoses.Gait.new(0.5, 0.35, 0.08), wide, scoops, limp, from)
	_poses(&"fused_diver",
			FigurePoses.pose(Vector2(0.9, 0.7), Vector2(-1.4, -1.3), Vector2(1.2, 1.2), Vector2(0.4, 0.4), 0.4, 0.2, 0.7, -0.3),
			FigurePoses.pose(Vector2(-0.4, -0.5), Vector2(-0.3, -0.5), Vector2(2.7, 2.7), Vector2(0.2, 0.2), 0.0, 0.3, 0.5),
			open)

	var hangs: PackedFloat32Array = FigurePoses.pose(Vector2(-0.1, -0.2), Vector2(-0.25, -0.35), Vector2(0.15, 0.15), Vector2(0.15, 0.15), 0.1, 0.2)
	var pulls: PackedFloat32Array = FigurePoses.pose(Vector2(-0.15, -0.3), Vector2(-0.3, -0.5), Vector2(2.6, 2.6), Vector2(0.3, 0.3), -0.3, 0.3, -0.15)
	_foe(&"fused_lifter", "FusedLifter", FigurePoses.Gait.new(0.08, 0.1, 0.06), hangs, pulls, limp, from)
	_poses(&"fused_lifter",
			FigurePoses.pose(Vector2(-0.1, -0.2), Vector2(-0.3, -0.45), Vector2(1.5, 1.5), Vector2(0.9, 0.9), 0.35, 0.3, 0.2),
			pulls,
			open)


func _read_trades() -> void:
	var stand: PackedFloat32Array = FigurePoses.pose(Vector2.ZERO, Vector2(-0.05, -0.05), Vector2.ZERO, Vector2(0.1, 0.1))
	var limp: PackedFloat32Array = FigurePoses.pose(Vector2(1.05, 0.55), Vector2(-0.75, -0.95), Vector2(1.55, 2.25), Vector2(0.35, 0.15), -0.45, 0.55, -0.75)
	var held: PackedFloat32Array = FigurePoses.pose()
	var shove: PackedFloat32Array = FigurePoses.pose(Vector2(0.45, -0.4), Vector2(-0.3, -0.2), Vector2(0.2, 0.2), Vector2(0.1, 0.1), 0.0, 0.0, 0.3)
	_foe(&"kit_bearer", "KitShield", FigurePoses.Gait.new(0.4, 0.06, 0.08), held, shove, limp, TRADES)
	_foe(&"kit_bearer_bare", "KitShieldBare", FigurePoses.Gait.new(0.6, 0.5), stand, shove, limp, TRADES)
	_foe(&"kit_lamp", "KitLamp", FigurePoses.Gait.new(0.55, 0.3), stand, stand, limp, TRADES)

	var cut: PackedFloat32Array = FigurePoses.pose(Vector2(0.7, -0.5), Vector2(-0.4, -0.2), Vector2(1.7, 0.3), Vector2(0.2, 0.4), 0.0, 0.3, 0.35)
	_foe(&"kit_duelist", "KitDuelist", FigurePoses.Gait.new(0.7, 0.35, 0.22), stand, cut, limp, TRADES)
	# The same with one of his plates on (KitThief): that one keeps its colours.
	_foe(&"kit_duelist_plate", "KitDuelistPlate", FigurePoses.Gait.new(0.7, 0.35, 0.22), stand, cut, limp, TRADES, 0, _his_plate())
	for called: StringName in [&"kit_duelist", &"kit_duelist_plate"]:
		_poses(called, DUCKS, LEAPS,
				FigurePoses.pose(Vector2(1.0, -0.3), Vector2(-1.3, -0.9), Vector2(0.55, 0.45), Vector2(0.1, 0.1), 0.5, 0.3, 0.85, -0.25))

	var heavy := FigurePoses.Gait.new(0.5, 0.4, 0.05)
	var claws: PackedFloat32Array = FigurePoses.pose(Vector2(0.4, -0.35), Vector2(-0.3, -0.15), Vector2(1.9, 1.5), Vector2(0.4, 0.5), 0.0, 0.0, 0.3)
	_foe(&"kit_student", "KitStudent", heavy, stand, claws, limp, TRADES)
	for kit: StringName in Kit.STRIKERS:
		var tint: Color = KitLook.kit_color(kit)
		var tints: Dictionary[String, Color] = {"Env_Bone_62": tint.darkened(0.3), "Env_Bone_74": tint.darkened(0.12)}
		_foe(StringName("kit_student_%s" % kit), "KitStudent", heavy, stand, claws, limp, TRADES, 0, tints)
		_foe(StringName("kit_student_plate_%s" % kit), "KitStudentPlate", heavy, stand, claws, limp, TRADES, 0, tints.merged(_his_plate()))
	_foe(&"kit_student_plate", "KitStudentPlate", heavy, stand, claws, limp, TRADES, 0, _his_plate())

	# As big as the army's giant, so its pixels are too.
	_foe(&"kit_porter", "KitPorter", FigurePoses.Gait.new(0.32, 0.0), held, held, held, TRADES, 1)
	_poses(&"kit_porter",
			FigurePoses.pose(Vector2(0.9, 0.9), Vector2(-1.6, -1.6), Vector2.ZERO, Vector2.ZERO, 0.15, 0.0, 0.0, -0.4),
			held,
			FigurePoses.pose(Vector2(1.5, 1.2), Vector2(-0.5, -0.9), Vector2.ZERO, Vector2.ZERO, -0.3, 0.0, -1.0, -0.3))


## Which of the two he is here: every map that isn't at the Well is on Roshar.
func _him() -> PackedScene:
	return TALN_BEFORE if tuning.before and run.layout.goal != KitMapLayout.Goal.WELL else TALN


## Taln, all black, with red where he glows (KitCopies).
func _read_copy() -> void:
	var stand: PackedFloat32Array = FigurePoses.pose(Vector2(0.06, -0.06), Vector2(-0.1, -0.06), Vector2(0.05, -0.05), Vector2(0.22, 0.28))
	_foe(&"kit_copy", "Taln", FigurePoses.Gait.new(0.72, 0.62, 0.14), stand,
			FigurePoses.pose(Vector2(0.55, -0.35), Vector2(-0.65, -0.25), Vector2(-0.45, 1.65), Vector2(0.95, 0.2), 0.1, -0.15, 0.32, -0.06),
			FigurePoses.pose(Vector2(1.05, 0.55), Vector2(-0.75, -0.95), Vector2(1.55, 2.25), Vector2(0.35, 0.15), -0.45, 0.55, -0.75), _him(), 0, {}, KitLook.Whose.COPY)


func _poses(called: StringName, crouch: PackedFloat32Array, leap: PackedFloat32Array, open: PackedFloat32Array) -> void:
	var figure: int = pictures.find_figure(called)
	pictures.set_frames(figure, FigurePictures.DOING_CROUCH, crouch)
	pictures.set_frames(figure, FigurePictures.DOING_LEAP, leap)
	pictures.set_frames(figure, FigurePictures.DOING_OPEN, open)
	for i in tuning.others.get(called, PackedStringArray()).size():
		_poses(other_body(called, i + 1), crouch, leap, open)


# --- the army --------------------------------------------------------------------

func _read_army() -> void:
	var steady := FigurePoses.Gait.new(0.4, 0.3)
	var two := FigurePoses.Gait.new()
	var four := FigurePoses.Gait.new(0.6, 0.62, 0.0, 0.0, 0.8)
	var shove: PackedFloat32Array = FigurePoses.pose(Vector2(0.4, -0.35), Vector2(-0.25, -0.15), Vector2(1.05, 1.05), Vector2(0.35, 0.35), 0.0, 0.0, 0.22)
	var overhead: PackedFloat32Array = FigurePoses.pose(Vector2(0.35, -0.25), Vector2(-0.25, -0.1), Vector2(1.95, 1.65), Vector2(0.35, 0.45), 0.0, 0.0, 0.25)
	# Both hands over the head; back on its hind legs; the sling behind it.
	var over: PackedFloat32Array = FigurePoses.pose(Vector2(-0.2, 0.3), Vector2(-0.3, -0.2), Vector2(2.75, 2.6), Vector2(0.4, 0.5), -0.1, 0.0, -0.18, -0.02)
	var low: PackedFloat32Array = FigurePoses.pose(Vector2(0.6, 0.45), Vector2(-1.05, -0.95), Vector2(0.75, 0.6), Vector2(-0.95, -0.85), 0.4, 0.0, -0.05, -0.15)
	var behind_it: PackedFloat32Array = FigurePoses.pose(Vector2(-0.3, 0.45), Vector2(-0.3, -0.25), Vector2(0.95, -1.5), Vector2(0.2, 0.75), -0.05, 0.0, -0.22, -0.03)
	_ally(&"shield", "KitShield", steady, shove)
	_ally(&"hound", "KitHound", four, FigurePoses.pose(Vector2(-0.45, -0.35), Vector2(-0.15, -0.2), Vector2(0.95, 0.75), Vector2(-0.25, -0.35), -0.35, 0.0, 0.0, 0.1), low)
	_ally(&"sling", "KitSling", two, shove, behind_it)
	_ally(&"bull", "KitBull", four, FigurePoses.pose(Vector2(-0.35, -0.25), Vector2(-0.1, -0.15), Vector2(0.45, 0.3), Vector2(-0.15, -0.2), 0.35))
	_ally(&"lantern", "KitLantern", two, FigurePoses.pose(Vector2.ZERO, Vector2.ZERO, Vector2(2.35, 2.35), Vector2(0.35, 0.35)))
	# Four metres of giant: its pixels are twice as big, like everything about it.
	_ally(&"giant", "KitGiant", steady, overhead, over, 1)
	if run.layout.goal == KitMapLayout.Goal.WELL:
		_ally(&"guard", "KitGuard", two, shove)
	else:
		# People with spears, who hold them upright and lower them to strike.
		_ally(&"guard", "PersonSpear", FigurePoses.Gait.new(0.5, 0.0, 0.05), FigurePoses.pose(Vector2(0.5, -0.45), Vector2(-0.4, -0.2), Vector2(0.9, -0.55), Vector2(0.9, -0.95), 0.0, 0.0, 0.2),
				[], 0, KitPeople.MODELS)
	_ally(&"warden", "KitWarden", steady, overhead, over)


func _ally(sort: StringName, node: String, gait: FigurePoses.Gait, act: PackedFloat32Array, ready: PackedFloat32Array = [], coarse: int = 0, from: PackedScene = ARMY) -> void:
	var called := StringName("kit_%s" % sort)
	var model: FigureModel = _add(called, from, [node], KitLook.Whose.HIS, coarse)
	# Another body of the same sort moves alike. Whoever guards a town is a person.
	var others: PackedStringArray = tuning.army.get(sort, PackedStringArray()) if from == ARMY else PackedStringArray()
	for i in others.size():
		_add(other_body(called, i + 1), from, [others[i]], KitLook.Whose.HIS, coarse)
	_bodies[sort] = others.size() + 1
	_moves[sort] = {"walk": gait, "stride": gait.stride(model.hip()) * tuning.stride_mult, "stand": FigurePoses.pose(), "act": act,
			"ready": ready if not ready.is_empty() else FigurePoses.between(FigurePoses.pose(), act, -DRAWS_BACK),
			"kneel": KitRemains.down_on_one_knee(sort), "brace": brace_pose}
