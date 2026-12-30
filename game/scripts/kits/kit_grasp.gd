class_name KitGrasp
extends KitClast
## The body of the Thunderclast that comes up out of the ground (P2-86, spec
## v2.00): nine fingers of three stones each, in a ring round a palm that burns.
## Shut, it lies closed like the ruin of a hall. It stands open like a crown and
## drums, goes down until only its tips show, comes up and closes, or lies there
## with every finger thrown out. Only how it looks: what it does is KitGrip's.

const GRASP_BODY: PackedScene = preload("res://art/models/kit_hand.glb")
const GRASP_TUNING: KitGraspTuning = preload("res://data/tuning/kits/kit_grasp_tuning.tres")
## Standing open, in the ground up to its tips, closed (closes says how far), thrown open.
enum Shows { CROWN, TIPS, FIST, OPEN }
## How much of its height is left while it lies open: its palm.
const OPEN_TALL := 0.3
const NINE := KitFoeStone.NINE

var shows: Shows = Shows.CROWN:
	set(to):
		if to != shows:
			shows = to
			_since = 0.0
## While it comes up: 0 only its tips, 1 closed.
var closes: float = 1.0
## It has nearly got itself free.
var pulls: bool = false

## Where each finger is: how far out and how high its foot is, and its three bends.
var _out: PackedFloat32Array = []
var _up: PackedFloat32Array = []
var _bends: Array[Vector3] = []
## How high the ground is under each.
var _ground: PackedFloat32Array = []
var _since: float = 0.0
var _spun: float = 0.0
var _palm: float = 0.0
## The last two ticks' closes and _spun.
var _closing := Vector2.ONE
var _spins := Vector2.ZERO


func _model() -> PackedScene:
	return GRASP_BODY


func set_up(of_it: KitClastTuning) -> void:
	super.set_up(of_it)
	_heart.position = Vector3(0.0, 2.2, 0.0)
	_wisps.position = Vector3(0.0, 1.6, 0.0)
	_wisps.emission_box_extents = Vector3(2.6, 0.6, 2.6)


func _own() -> KitGraspTuning:
	return tuning as KitGraspTuning


func reset(shut: bool) -> void:
	super.reset(shut)
	shows = Shows.CROWN
	closes = 1.0
	pulls = false
	position = Vector3.ZERO
	_since = 99.0
	_spun = 0.0
	_palm = 0.0
	_closing = Vector2.ONE
	_spins = Vector2.ZERO
	_out.resize(NINE)
	_up.resize(NINE)
	_ground.resize(NINE)
	_bends.resize(NINE)
	for i in NINE:
		_ground[i] = 0.0
		_out[i] = _own().ring
		_up[i] = 0.0
		_bends[i] = _own().shut if shut else _own().crown


func add_eye(at: Vector3, on: StringName, wide: float) -> MeshInstance3D:
	var eye: MeshInstance3D = super.add_eye(at, on, wide)
	if on == &"Chest":
		(eye.material_override as ShaderMaterial).set_shader_parameter("pull", _own().palm_pull)
	return eye


## The middle of its palm.
func hand() -> Vector3:
	return global_transform * Vector3(0.0, 1.5, 0.0)


func winds_for_well(_much: float) -> void:
	shows = Shows.CROWN


## It closes on it, and opens again before it does the next time.
func strikes_well() -> void:
	closes = 1.0
	shows = Shows.FIST


## It has gone so far under the ground, and turned with it.
func spins(far: float) -> void:
	_spun = wrapf(_spun + far * _own().turns, -PI, PI)


## So high is the ground there: high(at) says it.
func on_ground(high: Callable) -> void:
	for i in NINE:
		_ground[i] = high.call(global_position + Basis(Vector3.UP, _spun) * KitFoeStone.way_of(i) * _own().ring)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_closing = Vector2(_closing.y, closes)
	_spins = Vector2(_spins.y, _spun)


func _pose(delta: float) -> void:
	var own: KitGraspTuning = _own()
	rotation = Vector3(0.0, lerp_angle(_spins.x, _spins.y, Engine.get_physics_interpolation_fraction()), 0.0)
	var shut: float = between(_closing)
	_since += delta
	var is_shut: bool = kneels > 0.99 and not is_up
	var toward := Vector3.ZERO
	if after != null and is_up and shows == Shows.CROWN:
		toward = to_local(after as Vector3)
		toward = Vector3(toward.x, 0.0, toward.z).limit_length(1.0)
	_look = _look.lerp(Vector2(toward.x, toward.z), minf(1.0, delta * 2.0))
	var down: float = -own.long + own.tips_out
	for i in NINE:
		var way: Vector3 = KitFoeStone.way_of(i)
		var out: float = own.ring
		var up: float = 0.0
		var bends: Vector3 = own.crown
		var fast: float = own.opens
		var late: float = own.after_another * i
		match shows:
			Shows.CROWN:
				if is_shut:
					bends = own.shut
				else:
					# One after the other, as somebody drums on a table.
					var beat: float = pow(maxf(0.0, sin(TAU * (_clock * own.drums - i / float(NINE)))), 6.0)
					bends += Vector3(0.0, 0.5, 1.0) * own.drums_far * beat
					bends.x -= way.dot(Vector3(_look.x, 0.0, _look.y)) * own.leans
			Shows.TIPS:
				out = own.ring_under
				up = down + 0.35 * sin(_clock * 5.0 + i * 2.1)
				bends = Vector3(0.0, 0.0, 0.25)
				fast = own.sinks
			Shows.FIST:
				late = 0.0
				if shut < 1.0:
					# Up first, then in.
					up = lerpf(down, 0.0, smoothstep(0.0, 0.5, shut))
					bends = own.fist * smoothstep(0.3, 1.0, shut)
					fast = INF
				else:
					bends = own.fist + Vector3(0.0, 1.0, 1.0) * sin(_clock * 31.0 + i * 1.7) * own.shakes * (2.6 if pulls else 1.0 if _since > 0.6 else 0.0)
					fast = 20.0
			Shows.OPEN:
				late = 0.0
				bends = own.open + Vector3(sin(_clock * 23.0 + i), 0.0, 0.0) * own.shakes * (2.0 if pulls else 0.0)
				fast = own.flung
		if _since >= late:
			var share: float = 1.0 - exp(-fast * delta) if is_finite(fast) else 1.0
			_out[i] = lerpf(_out[i], out, share)
			_up[i] = lerpf(_up[i], up, share)
			_bends[i] = _bends[i].lerp(bends, share)
		_finger(i, way)
	var low: float = -own.kneel_down * smoothstep(0.0, 1.0, kneels)
	var palm: float = down * 0.5 if shows == Shows.TIPS else lerpf(down * 0.5, 0.0, shut) if shows == Shows.FIST else low
	_palm = lerpf(_palm, palm, 1.0 - exp(-9.0 * delta)) if shows != Shows.FIST or shut >= 1.0 else palm
	var chest: MeshInstance3D = parts[&"Chest"]
	chest.position = rest[&"Chest"] + Vector3.UP * (_palm + 0.06 * sin(_clock * 1.3) - 0.2 * _recoil)


func _finger(i: int, way: Vector3) -> void:
	# Round this a bend goes toward the middle.
	var axis: Vector3 = way.cross(Vector3.UP).normalized()
	var root: MeshInstance3D = parts[StringName("Root%d" % i)]
	var low: float = -_own().kneel_down * smoothstep(0.0, 1.0, kneels)
	root.position = way * _out[i] + Vector3.UP * (_up[i] + _ground[i] + low)
	root.basis = Basis(axis, _bends[i].x - 0.05 * _recoil)
	parts[StringName("Mid%d" % i)].basis = Basis(axis, _bends[i].y)
	parts[StringName("Tip%d" % i)].basis = Basis(axis, _bends[i].z)
