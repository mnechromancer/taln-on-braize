class_name KitClast
extends Node3D
## The Thunderclast's body on the four-kit run (P2-48): a giant of stones with
## joints. It kneels like a heap of rock while it is shut, gets up, breathes and
## looks at whoever it is after, lifts an arm to throw, walks with its feet on
## the ground, and comes apart when it falls. Only how it looks: KitFoeStone is
## what stands there, and the run says what it does. The other two (KitRam,
## KitGrasp) are of the same stones, and have a body and a way of moving of their own.

const BODY: PackedScene = preload("res://art/models/kit_clast.glb")
const TUNING: KitClastTuning = preload("res://data/tuning/kits/kit_clast_tuning.tres")
## The one that runs (P2-85), and the one that comes up out of the ground (P2-86).
## &"" is this one, which throws.
## So far under nothing of what is left of one shows (m).
const SUNK := 5.0
const RAM := &"ram"
const HAND := &"hand"
const STONE := &"Clast_Stone"
const SIDES: Array[StringName] = [&"R", &"L"]

var tuning: KitClastTuning
## Every part by its name, and where it hangs when it stands straight.
var parts: Dictionary[StringName, MeshInstance3D] = {}
var rest: Dictionary[StringName, Vector3] = {}
## Its eyes, as many as the stone has: the first two in its face, the last in its chest.
var eyes: Array[MeshInstance3D] = []
var stone_look: ShaderMaterial
var crack_look: ShaderMaterial

## 1 on its knees, 0 up.
var kneels: float = 1.0
var is_up: bool = false
## Where whoever it is after is, or null.
var after: Variant = null
## How far through a step it is, 0 to 1; below 0 it doesn't walk.
var stride: float = -1.0

var _clock: float = 0.0
var _turned: float = 0.0
var _look := Vector2.ZERO
var _wind: float = 0.0
## How wide what stands in the way is, metres from its middle (KitFoeStone).
var wide: float = 0.0
var _threw: float = 9.0
var _recoil: float = 0.0
## How hard it shakes to get him off, 0 to 1.
var bucks: float = 0.0
var _walks: float = 0.0
var _swings: int = 0
var _last_stride: float = -1.0
## What it was told at the last two ticks.
var _strides := Vector2(-1.0, -1.0)
var _going := Vector3.ZERO
var _was_at := Vector3.ZERO
## Each foot: where it stands in the world, and where its step began.
var _stands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _placed: bool = false
var _heart: OmniLight3D
var _wisps: CPUParticles3D
var _lit: float = 0.0
var _rubble := KitRubble.new()
## What is left of it goes into the ground: metres a second, 0 while it lies there.
var _sinks: float = 0.0


## The body of this kind of Thunderclast.
static func of(kind: StringName) -> KitClast:
	var out: KitClast
	match kind:
		RAM:
			out = KitRam.new()
			out.set_up(KitRam.RAM_TUNING)
		HAND:
			out = KitGrasp.new()
			out.set_up(KitGrasp.GRASP_TUNING)
		_:
			out = KitClast.new()
			out.set_up(TUNING)
	return out


func _model() -> PackedScene:
	return BODY


func set_up(of_it: KitClastTuning) -> void:
	tuning = of_it
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model: Node3D = _model().instantiate()
	add_child(model)
	stone_look = KitLook.stone(KitLook.sides.stone_of_theirs(), KitLook.PALETTE.color(&"ground_mid").darkened(tuning.dark))
	stone_look.set_shader_parameter("toned", true)
	stone_look.set_shader_parameter("veins", tuning.veins)
	stone_look.set_shader_parameter("vein", KitLook.foe_crack())
	stone_look.set_shader_parameter("rim", tuning.rim)
	crack_look = KitLook.glow(KitLook.foe_crack(), KitLook.foe_crack().lerp(Color.WHITE, 0.45))
	# An arm between the eye and him isn't drawn (P2-109): only its middle keeps the camera off.
	for look: ShaderMaterial in [stone_look, crack_look]:
		look.set_shader_parameter("raised_by_him", tuning.cut_high)
		look.set_shader_parameter("eye_room", KitLook.sides.eye_room)
		look.set_shader_parameter("him_room", 0.0)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts[part.name] = part
		part.set_instance_shader_parameter(&"own_middle", part.mesh.get_aabb().get_center())
		rest[part.name] = part.position
		for i in part.mesh.get_surface_count():
			var is_stone: bool = StringName(part.mesh.surface_get_material(i).resource_name) == STONE
			part.set_surface_override_material(i, stone_look if is_stone else crack_look)
	_heart = OmniLight3D.new()
	_heart.light_color = KitLook.foe_crack()
	_heart.omni_range = tuning.heart_range
	_heart.position = Vector3(0.0, 1.5, 0.9)
	parts[&"Chest"].add_child(_heart)
	_wisps = CPUParticles3D.new()
	_wisps.amount = maxi(tuning.wisps, 1)
	_wisps.emitting = tuning.wisps > 0
	_wisps.lifetime = 1.8
	_wisps.mesh = KitLook.card()
	_wisps.material_override = KitLook.bit_look(KitLook.Bit.WISP, KitLook.foe_light())
	_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wisps.emission_box_extents = Vector3(2.4, 1.2, 1.0)
	_wisps.direction = Vector3.UP
	_wisps.spread = 25.0
	_wisps.gravity = Vector3(0.0, 0.8, 0.0)
	_wisps.initial_velocity_min = 0.4
	_wisps.initial_velocity_max = 1.4
	_wisps.scale_amount_min = 0.25
	_wisps.scale_amount_max = 0.8
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wisps.position = Vector3(0.0, 2.4, -0.7)
	parts[&"Chest"].add_child(_wisps)


## An eye at this place of the straight body, on whichever part is there.
func add_eye(at: Vector3, on: StringName, wide: float) -> MeshInstance3D:
	var eye: MeshInstance3D = KitLook.bit(KitLook.Bit.STAR, KitLook.foe_crack(), wide, Color.WHITE)
	(eye.material_override as ShaderMaterial).set_shader_parameter("pull", tuning.eye_pull)
	parts[on].add_child(eye)
	eye.position = at - _rest_of(on)
	eyes.append(eye)
	return eye


## As it was at the start: on its knees, or up.
func reset(shut: bool) -> void:
	if _sinks > 0.0:
		_sinks = 0.0
		_rubble.show_all(true)
	_rubble.put_back()
	for called: StringName in parts:
		parts[called].transform = Transform3D(Basis.IDENTITY, rest[called])
	is_up = not shut
	kneels = 1.0 if shut else 0.0
	stride = -1.0
	_strides = Vector2(-1.0, -1.0)
	_walks = 0.0
	_turned = 0.0
	_look = Vector2.ZERO
	_threw = 9.0
	_wind = 0.0
	_recoil = 0.0
	bucks = 0.0
	_placed = false
	_lit = 0.0 if shut else 1.0
	rotation = Vector3.ZERO
	_wisps.emitting = tuning.wisps > 0
	_heart.visible = true


## How far it has its arm back, 0 to 1.
func wind_up(much: float) -> void:
	_wind = maxf(_wind, much)


func throw_now() -> void:
	_wind = 0.0
	_threw = 0.0


## It stands at the Well and draws back for a blow at that, 0 to 1 (P2-145).
func winds_for_well(much: float) -> void:
	wind_up(much)


func strikes_well() -> void:
	throw_now()


## The hand it throws with.
func hand() -> Vector3:
	return parts[&"HandR"].global_position


func struck(much: float) -> void:
	_recoil = minf(1.0, _recoil + much)


func flash(much: float) -> void:
	stone_look.set_shader_parameter("base", KitLook.sides.stone_of_theirs().lerp(Color.WHITE, much * 0.6))


## Nothing holds it up any more.
func come_apart(rng: RandomNumberGenerator) -> void:
	if not _rubble.pieces.is_empty():
		return
	_wisps.emitting = false
	for called: StringName in parts:
		_rubble.let_go(parts[called], global_position, rng)


## All of it is under the ground after so long.
func sink(seconds: float) -> void:
	_sinks = SUNK / seconds


## The run has told it by now: it comes before whatever is in it.
func _physics_process(_delta: float) -> void:
	_strides = Vector2(_strides.y, stride)


## What goes up from tick to tick, between two of them. Where it begins again it doesn't go back.
static func between(told: Vector2) -> float:
	return told.y if told.x < 0.0 or told.y < told.x else lerpf(told.x, told.y, Engine.get_physics_interpolation_fraction())


func _process(delta: float) -> void:
	if tuning == null:
		return
	KitLook.make_room([stone_look, crack_look], global_position, wide, delta)
	_clock += delta
	if not _rubble.pieces.is_empty():
		_fall(delta)
		return
	kneels = move_toward(kneels, 0.0 if is_up else 1.0, delta / tuning.rise_seconds)
	_lit = move_toward(_lit, 1.0 if is_up else tuning.shut_light, delta * 0.8)
	crack_look.set_shader_parameter("lit", _lit)
	stone_look.set_shader_parameter("vein_lit", _lit)
	_heart.light_energy = tuning.heart_energy * _lit * (0.85 + 0.15 * sin(_clock * 2.4))
	_recoil = maxf(0.0, _recoil - delta * 2.5)
	bucks = maxf(0.0, bucks - delta * 2.0)
	_threw += delta
	_pose(delta)
	_wind = maxf(0.0, _wind - delta * 1.5)


# --- how it stands -----------------------------------------------------------------

func _pose(delta: float) -> void:
	var here: Vector3 = _here().origin
	if not _placed:
		_was_at = here
	var going: Vector3 = (here - _was_at) / maxf(delta, 0.0001)
	_was_at = here
	var steps: float = between(_strides)
	var walking: bool = steps >= 0.0
	_walks = move_toward(_walks, 1.0 if walking else 0.0, delta * 1.6)
	if walking and going.length() > 0.05:
		_going = _going.lerp(going, minf(1.0, delta * 3.0))
		_turned = rotate_toward(_turned, atan2(_going.x, _going.z), delta * 0.7)
	rotation.y = _turned
	if not _placed:
		_placed = true
		for i in 2:
			_stands[i] = _foot_home(i)
	_step(steps, delta)
	# Toward whoever it is after: the head goes most of the way, the chest some.
	var want := Vector2.ZERO
	if after != null and is_up:
		var to: Vector3 = to_local(after as Vector3) - Vector3(0.0, 7.0, 0.0)
		want = Vector2(clampf(atan2(to.x, to.z), -1.1, 1.1), clampf(atan2(-to.y, Vector2(to.x, to.z).length()), -0.3, 0.7))
	_look = _look.lerp(want, minf(1.0, delta * 1.8))
	var down: float = smoothstep(0.0, 1.0, kneels)
	var up: float = 1.0 - down
	var breath: float = sin(_clock * (0.9 if is_up else 0.5))
	# The weight goes over to the foot that stands.
	var over: float = sin(maxf(steps, 0.0) * PI) * (1.0 if _swings == 0 else -1.0) * _walks
	var hips: MeshInstance3D = parts[&"Hips"]
	hips.position = rest[&"Hips"] + Vector3(over * tuning.sway, -tuning.kneel_down * down + breath * 0.05
			- _walks * tuning.stoop + absf(over) * tuning.bob - _recoil * 0.12, -0.35 * down - _recoil * 0.25)
	var tosses: float = sin(_clock * 27.0) * tuning.bucks_far * bucks
	hips.basis = Basis.from_euler(Vector3(0.34 * down + 0.06 * _walks + tosses * 0.5, tosses, -over * 0.05 + tosses * 0.7))
	var cast: float = _cast()
	var chest: MeshInstance3D = parts[&"Chest"]
	chest.basis = Basis.from_euler(Vector3(0.52 * down + breath * 0.025 + 0.1 * _walks - _recoil * 0.18 + cast * 0.3,
			_look.x * 0.3 * up - over * 0.1 + cast * 0.35, over * 0.04))
	var head: MeshInstance3D = parts[&"Head"]
	head.basis = Basis.from_euler(Vector3(0.45 * down + _look.y * 0.7 * up - breath * 0.03 - _recoil * 0.3 - 0.1 * _walks, _look.x * 0.55 * up, 0.0))
	_arms(down, breath, over, cast)
	for i in 2:
		_leg(i)


## The throwing arm: below 0 it goes back, above 0 it comes over.
func _cast() -> float:
	if _threw < 0.22:
		return lerpf(-1.0, 1.0, smoothstep(0.0, 0.22, _threw))
	if _threw < 1.4:
		return 1.0 - smoothstep(0.45, 1.4, _threw)
	return -smoothstep(0.0, 1.0, _wind)


func _arms(down: float, breath: float, over: float, cast: float) -> void:
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		# Hands on the ground before it while it kneels; else they hang and swing.
		var shoulder := Vector3(-0.85 * down + side * over * 0.22 * -1.0 + breath * 0.02, 0.0, side * (0.06 + 0.02 * breath) + side * 0.12 * down)
		var elbow: float = -0.12 - 0.5 * down - 0.12 * _walks
		if i == 0:
			var back: float = maxf(0.0, -cast)
			var fore: float = maxf(0.0, cast)
			shoulder.x += -2.75 * back - 1.15 * fore
			shoulder.z += -0.25 * back
			elbow += -0.9 * back + 0.05 * fore
		var name_of: StringName = SIDES[i]
		parts[StringName("Arm%s" % name_of)].basis = Basis.from_euler(shoulder)
		parts[StringName("Fore%s" % name_of)].basis = Basis.from_euler(Vector3(elbow, 0.0, 0.0))
		parts[StringName("Hand%s" % name_of)].basis = Basis.from_euler(Vector3(0.15 * down + 0.05 * breath, 0.0, 0.0))


## Where a foot stands when nothing moves, in the world.
func _foot_home(i: int) -> Vector3:
	return _here() * _rest_of(StringName("Foot%s" % SIDES[i]))


## The feet stay where they were put; one at a time goes on ahead.
## steps: how far through one it is, below 0 while it stands.
func _step(steps: float, delta: float) -> void:
	if steps >= 0.0:
		if steps < _last_stride or _last_stride < 0.0:
			_swings = 1 - _swings
			_from[_swings] = _stands[_swings]
		var ahead: Vector3 = _foot_home(_swings) + _going * tuning.step_seconds * (1.5 - steps)
		var along: float = smoothstep(0.12, 0.95, steps)
		_stands[_swings] = _from[_swings].lerp(ahead, along) + Vector3.UP * sin(along * PI) * tuning.step_high
		if steps > 0.97:
			_stands[_swings].y = _foot_home(_swings).y
	else:
		for i in 2:
			_stands[i] = _stands[i].lerp(_foot_home(i), minf(1.0, delta * 5.0))
	_last_stride = maxf(steps, -1.0)


func _leg(i: int) -> void:
	# Its knees go forward and a little out.
	_bend(SIDES[i], parts[&"Hips"].transform, _here().affine_inverse() * _stands[i], Vector3((-1.0 if i == 0 else 1.0) * (0.25 + 0.5 * kneels), 0.0, 1.0))


## Bends a leg so that its foot is there. of_it: what it hangs from. knee_way:
## where its knee goes.
func _bend(leg: StringName, of_it: Transform3D, to: Vector3, knee_way: Vector3) -> void:
	var thigh: StringName = StringName("Thigh%s" % leg)
	var shin: StringName = StringName("Shin%s" % leg)
	var foot: StringName = StringName("Foot%s" % leg)
	var from: Vector3 = of_it * rest[thigh]
	var upper: float = rest[shin].length()
	var lower: float = rest[foot].length()
	var way: Vector3 = to - from
	var long: float = clampf(way.length(), absf(upper - lower) + 0.05, upper + lower - 0.02)
	way = way.normalized()
	knee_way = (knee_way - way * knee_way.dot(way)).normalized()
	var along: float = (upper * upper - lower * lower + long * long) / (2.0 * long)
	var knee: Vector3 = from + way * along + knee_way * sqrt(maxf(0.0, upper * upper - along * along))
	var turned_upper: Basis = _turn(rest[shin], knee - from, knee_way)
	var turned_lower: Basis = _turn(rest[foot], from + way * long - knee, knee_way)
	parts[thigh].basis = of_it.basis.inverse() * turned_upper
	parts[shin].basis = turned_upper.inverse() * turned_lower
	parts[foot].basis = turned_lower.inverse()


## Turns a bone that lay this way so that it lies that way, its front to the same side.
static func _turn(from: Vector3, to: Vector3, front: Vector3) -> Basis:
	return _frame(to, front) * _frame(from, Vector3(0.0, 0.0, 1.0)).inverse()


static func _frame(down: Vector3, front: Vector3) -> Basis:
	var y: Vector3 = -down.normalized()
	var x: Vector3 = y.cross(front).normalized()
	return Basis(x, y, x.cross(y))


## Where it stands in this picture. What it is on is moved at each tick and drawn
## between two of them, and so is this, with it.
func _here() -> Transform3D:
	return Transform3D(global_basis, get_global_transform_interpolated().origin)


## A part's joint in the straight body.
func _rest_of(called: StringName) -> Vector3:
	var at := Vector3.ZERO
	var node: Node = parts[called]
	while node is MeshInstance3D:
		at += rest[StringName(node.name)]
		node = node.get_parent()
	return at


func _fall(of_the_world: float) -> void:
	# The world is slow while the run ends, and the end screen comes before it would lie still.
	var delta: float = of_the_world * lerpf(1.0, 1.0 / maxf(Engine.time_scale, 0.1), tuning.fall_own_time)
	_lit = move_toward(_lit, 0.0, delta * 0.9)
	crack_look.set_shader_parameter("lit", _lit)
	stone_look.set_shader_parameter("vein_lit", _lit)
	_heart.light_energy = tuning.heart_energy * _lit
	if _sinks <= 0.0:
		_rubble.fall(delta)
	elif _rubble.sunk < SUNK:
		_rubble.sink(_sinks * delta)
		_rubble.show_all(_rubble.sunk < SUNK)
