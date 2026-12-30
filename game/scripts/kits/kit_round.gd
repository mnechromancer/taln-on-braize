class_name KitRound
extends KitFort
## The body of the Fortress whose nine stones go round it (P2-91, spec v2.05): a
## boulder that burns inside, over a pit, between three claws, and the nine, which
## touch the ground nowhere. Only how it looks: where they are is KitWheel's.
## The model is art/blender/kit_wheel's.

const ROUND: PackedScene = preload("res://art/models/kit_wheel.glb")
## Where its three eyes are (its Heart's gaps), and how high it is with its claws.
const EYES: Array[Vector3] = [Vector3(0.0, 3.05, 1.62), Vector3(1.403, 3.05, -0.81), Vector3(-1.403, 3.05, -0.81)]
const TALL := 4.9
## He comes nearer to these than to the others' one.
const EYE_ACROSS := 1.4
const CLAWS: Array[StringName] = [&"Claw1", &"Claw2", &"Claw3"]

var wheel: KitWheel
## The nine's own: between the camera and him only their points are drawn.
var ring_look: ShaderMaterial
var ring_crack: ShaderMaterial


func _model(_kind: int) -> PackedScene:
	return ROUND


func set_up(of: KitFortTuning, kind: int, _of_rock: StringName = &"Slab") -> void:
	super.set_up(of, kind)
	ring_look = stone_look.duplicate()
	ring_crack = crack_look.duplicate()
	for look: ShaderMaterial in [ring_look, ring_crack]:
		look.set_shader_parameter("raised_by_him", KitWheel.tuning.high)
		look.set_shader_parameter("foot_high", KitWheel.tuning.point)
	for i in KitFoeStone.NINE:
		var part: MeshInstance3D = parts[StringName("Stone%d" % (i + 1))]
		for k in part.mesh.get_surface_count():
			if part.get_surface_override_material(k) == stone_look:
				part.set_surface_override_material(k, ring_look)
			elif part.get_surface_override_material(k) == crack_look:
				part.set_surface_override_material(k, ring_crack)


func _process(delta: float) -> void:
	super._process(delta)
	if ring_look:
		ring_look.set_shader_parameter("veins", stone_look.get_shader_parameter("veins"))
		ring_crack.set_shader_parameter("lit", crack_look.get_shader_parameter("lit"))
		# One that goes past right before the sight would be all there is to see.
		if wheel:
			var room: float = lerpf(KitLook.sides.eye_room, KitWheel.tuning.eye_room, wheel.sight())
			ring_look.set_shader_parameter("eye_room", room)
			ring_crack.set_shader_parameter("eye_room", room)


func flash(much: float) -> void:
	super.flash(much)
	ring_look.set_shader_parameter("base", _base.lerp(Color.WHITE, much * 0.6))


func let_go(which: int) -> void:
	super.let_go(which)
	var called := StringName("Stone%d" % (which + 1))
	_loose[called].from = parts[called].transform
	_loose[called].axis = Vector3.UP.cross(wheel.way_of(which)).normalized()


func _stand(_delta: float) -> void:
	var heart: MeshInstance3D = parts[&"Heart"]
	var own: KitWheelTuning = KitWheel.tuning
	heart.position = rest[&"Heart"].origin + Vector3.UP * (sin(_clock * 1.1) * tuning.floats + sin(_clock * 43.0) * _shake * tuning.shake * 2.0)
	heart.rotation.y = 0.05 * sin(_clock * 0.7)
	for i in CLAWS.size():
		var out: Vector3 = rest[CLAWS[i]].origin
		parts[CLAWS[i]].basis = Basis(Vector3.UP.cross(Vector3(out.x, 0.0, out.z)).normalized(), tuning.apart * _worn * _worn)
	if wheel == null:
		return
	# Between two ticks they go on.
	var share_of_it: float = Engine.get_physics_interpolation_fraction()
	var turn: float = lerp_angle(wheel.was_turn, wheel.turn, share_of_it)
	var ring: float = lerpf(wheel.was_ring, wheel.ring, share_of_it)
	var is_stuck: bool = wheel.step == KitWheel.STUCK
	for i in KitFoeStone.NINE:
		var called := StringName("Stone%d" % (i + 1))
		if _loose.has(called):
			continue
		var out: Vector3 = Basis(Vector3.UP, turn) * KitFoeStone.way_of(i)
		var up: float = own.off_ground + sin(_clock * 1.7 + i * 2.1) * own.bobs + wheel.ups[i]
		if wheel.step == KitWheel.STANDS or is_stuck:
			# In the ground.
			up = -own.off_ground * 2.0
		var part: MeshInstance3D = parts[called]
		var lean: float = own.leans * wheel.pace() * wheel.way * 2.0
		if is_stuck:
			lean = own.shakes * sin(_clock * 37.0 + i * 1.9)
		# rest is each where it stands at first: turned on from there.
		part.transform = Transform3D(Basis(out, lean) * Basis(Vector3.UP, turn) * rest[called].basis, out * ring + Vector3.UP * up)
