class_name KitFallen
extends MultiMeshInstance3D
## A pillar of the four-kit run that comes down (P2-66), as it is drawn: its
## columns in short lengths, going over together, coming apart where they hit
## the ground and tumbling on, and sinking when the ground takes them back. KitPlace asks for
## one when a pillar breaks (KitPillars.broke).

## About how long a piece is.
const LENGTH := 1.7

## Where each piece is now.
var pieces: Array[Transform3D] = []

## Where each piece stood, and where it comes to lie.
var _stood: Array[Transform3D] = []
var _lies: Array[Transform3D] = []
## How high each hops on its way, and how often it goes over.
var _hops: PackedFloat32Array = []
var _turns: PackedInt32Array = []
var _pivot: Vector3
var _axis: Vector3


func _init(columns: Array[KitDress.Column], foot: Vector3, toward: Vector3, stump: float, material: Material, rng: RandomNumberGenerator) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pivot = Vector3(foot.x, stump * 0.7, foot.z) + toward * 0.5
	_axis = Vector3.UP.cross(toward).normalized()
	var shades: PackedFloat32Array = []
	for column in columns:
		var up: Vector3 = column.at.basis.y
		var tall: float = up.length()
		var radius: float = column.at.basis.x.length()
		var count: int = maxi(1, roundi((tall - stump) / LENGTH))
		for i in count if tall > stump + 0.4 else 0:
			var low: float = lerpf(stump, tall, float(i) / count) / tall
			var size := Vector3(1.0, 1.0 / count * (tall - stump) / tall, 1.0)
			_stood.append(Transform3D(column.at.basis.scaled_local(size), column.at.origin + up * low))
			var high: float = (float(i) + 0.5) / count * tall / 6.6
			_lies.append(_down(_stood[-1], radius, high, rng))
			_hops.append(rng.randf_range(0.2, 0.5) + high * 0.7)
			_turns.append(roundi(high * 2.0 + rng.randf_range(-0.4, 0.4)))
			shades.append(column.shade)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = KitDress.shaft()
	multimesh.instance_count = _stood.size()
	for i in _stood.size():
		multimesh.set_instance_color(i, Color(shades[i], shades[i], shades[i]))
	material_override = material
	pieces.resize(_stood.size())
	show_falling(0.0)


## Where a piece is with the pillar gone over this far.
func _over(piece: Transform3D, angle: float) -> Transform3D:
	var by := Basis(_axis, angle)
	return Transform3D(by * piece.basis, _pivot + by * (piece.origin - _pivot))


## Where it stays: apart from the others, half in the ground's dust. What was high
## up goes on the farthest.
func _down(piece: Transform3D, radius: float, high: float, rng: RandomNumberGenerator) -> Transform3D:
	var flat: Transform3D = _over(piece, PI * 0.5)
	var by := Basis(Vector3.UP, rng.randfn(0.0, 0.3 + high))
	var side: float = (flat.origin - _pivot).dot(_axis)
	var at: Vector3 = flat.origin + _axis * (side * (0.5 + high) + rng.randf_range(-0.8, 0.8) * KitPillars.tuning.rolls_wide * high) + _axis.cross(Vector3.UP) * KitPillars.tuning.rolls * high * rng.randf_range(0.75, 1.05)
	at.y = radius * rng.randf_range(0.55, 0.85)
	return Transform3D(by * flat.basis, at)


func show_falling(share: float) -> void:
	# Slow at first, and all its weight at the end.
	var angle: float = PI * 0.5 * pow(share, 2.4)
	for i in _stood.size():
		_show(i, _over(_stood[i], angle))


## Seconds since it hit the ground.
func show_lying(clock: float) -> void:
	var lasts: float = KitPillars.tuning.rolls_for
	if clock > lasts + 0.1:
		return
	var share: float = clampf(clock / lasts, 0.0, 1.0)
	var far: float = 1.0 - pow(1.0 - share, 2.0)
	for i in _stood.size():
		var at: Transform3D = _over(_stood[i], PI * 0.5).interpolate_with(_lies[i], far)
		# Up twice on the way, lower the second time.
		at.origin.y += absf(sin(TAU * far)) * _hops[i] * (1.0 - far * 0.6)
		at.basis = Basis(_axis, (far - 1.0) * TAU * _turns[i]) * at.basis
		_show(i, at)


func show_sinking(share: float) -> void:
	for i in _lies.size():
		_show(i, _lies[i].translated(Vector3.DOWN * 1.8 * share))


func _show(which: int, at: Transform3D) -> void:
	pieces[which] = at
	multimesh.set_instance_transform(which, at)
