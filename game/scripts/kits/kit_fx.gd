class_name KitFx
extends Node3D
## What blows look like on the four-kit run (P2-41): rings, dust, and the line
## of a throw. All of it is presentation: nothing here is asked about anything.

const RINGS := 20
const PUFFS := 20
const DOTS := 150
const STREAKS := 40
const SPIKES := 24
const PLACES := 40

var _rings: Array[FlashRing] = []
var _next_ring: int = 0
var _puffs: Array[CPUParticles3D] = []
var _next_puff: int = 0
var _dots: MultiMesh
var _dots_node: MultiMeshInstance3D
var _dots_material: StandardMaterial3D
var _mark: MeshInstance3D
var _mark_material: ShaderMaterial
var _trail: CPUParticles3D
var _ribbon: Trail3D
## {node, left, all} each.
var _streaks: Array[Dictionary] = []
var _next_streak: int = 0
var _spikes: Array[Dictionary] = []
var _next_spike: int = 0
var _places: Array[MeshInstance3D] = []
var _places_material: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in RINGS:
		var ring := FlashRing.new()
		add_child(ring)
		_rings.append(ring)
	for i in PUFFS:
		var puff := _particles()
		puff.one_shot = true
		puff.explosiveness = 1.0
		add_child(puff)
		_puffs.append(puff)
	_dots = MultiMesh.new()
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.mesh = KitLook.ball(0.11)
	_dots.instance_count = DOTS
	_dots.visible_instance_count = 0
	_dots_material = KitLook.bright(Color.WHITE)
	_dots_node = MultiMeshInstance3D.new()
	_dots_node.multimesh = _dots
	_dots_node.material_override = _dots_material
	_dots_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots_node.top_level = true
	add_child(_dots_node)
	_mark_material = KitLook.ring_look(0.88, Color.WHITE, 0.9)
	_mark = KitLook.part(KitLook.ring_mesh(0.88), _mark_material)
	_mark.top_level = true
	_mark.visible = false
	add_child(_mark)
	_trail = _particles()
	_trail.amount = 48
	_trail.lifetime = 0.55
	_trail.emitting = false
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 1.2
	_trail.gravity = Vector3.ZERO
	add_child(_trail)
	_ribbon = KitLook.trail(Color.WHITE, 0.4, 0.45)
	add_child(_ribbon)
	for i in STREAKS:
		var streak := KitLook.part(KitLook.box(Vector3.ONE), KitLook.bright(Color.WHITE, 0.99))
		streak.visible = false
		add_child(streak)
		_streaks.append({"node": streak, "left": 0.0, "all": 1.0})
	for i in SPIKES:
		var spike := KitLook.part(KitLook.post(0.0, 0.55, 1.9, 4), KitLook.bright(Color.WHITE))
		spike.visible = false
		add_child(spike)
		_spikes.append({"node": spike, "left": 0.0, "at": Vector3.ZERO})
	_places_material = KitLook.ring_look(0.8, Color.WHITE, 0.8)
	var ring_mesh: ArrayMesh = KitLook.ring_mesh(0.8)
	for i in PLACES:
		var place := KitLook.part(ring_mesh, _places_material)
		place.visible = false
		add_child(place)
		_places.append(place)


func _process(delta: float) -> void:
	for one: Dictionary in _streaks:
		if one.left > 0.0:
			one.left -= delta
			var node: MeshInstance3D = one.node
			(node.material_override as StandardMaterial3D).albedo_color.a = clampf(one.left / one.all, 0.0, 1.0)
			node.visible = one.left > 0.0
	for one: Dictionary in _spikes:
		if one.left > 0.0:
			one.left -= delta
			var node: MeshInstance3D = one.node
			node.visible = one.left > 0.0 and one.left < 0.4
			# Up at once, down slowly.
			var up: float = clampf((0.4 - one.left) * 12.0, 0.0, 1.0) * clampf(one.left * 5.0, 0.0, 1.0)
			node.position = (one.at as Vector3) + Vector3.UP * (up * 1.9 - 0.95)


## A line that fades: a thorn's way, a bolt.
func streak(from: Vector3, to: Vector3, color: Color, width: float, seconds: float) -> void:
	var length: float = from.distance_to(to)
	if length < 0.05:
		return
	var one: Dictionary = _streaks[_next_streak]
	_next_streak = (_next_streak + 1) % STREAKS
	var node: MeshInstance3D = one.node
	var dir: Vector3 = (to - from) / length
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(dir, up).scaled_local(Vector3(width, width, length)), (from + to) * 0.5)
	(node.material_override as StandardMaterial3D).albedo_color = color
	node.visible = true
	one.left = seconds
	one.all = seconds


## Stone comes up here for a moment, this much later.
func spike(at: Vector3, color: Color, later: float = 0.0) -> void:
	var one: Dictionary = _spikes[_next_spike]
	_next_spike = (_next_spike + 1) % SPIKES
	one.at = Vector3(at.x, 0.0, at.z)
	one.left = 0.4 + later
	((one.node as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = color.darkened(0.2)


## A blow in front of him: an arc of bits.
func swing(at: Vector3, look: Vector3, reach: float, color: Color) -> void:
	var right := Vector3(-look.z, 0.0, look.x)
	var last: Vector3 = at + Vector3.UP * 1.1 - right * reach * 0.8 + look * reach * 0.5
	for i in range(1, 6):
		var turned: float = lerpf(-0.95, 0.95, i / 5.0)
		var next: Vector3 = at + Vector3.UP * (1.1 - 0.1 * i) + right * sin(turned) * reach + look * cos(turned) * reach
		streak(last, next, color, 0.12, 0.16)
		last = next


## Rings where things would stand: blocks of a wall, an army's places.
func show_places(places: Array[Vector3], radius: float, color: Color) -> void:
	_places_material.set_shader_parameter("color", Color(color, 0.85))
	for i in PLACES:
		_places[i].visible = i < places.size()
		if i < places.size():
			_places[i].global_position = places[i] + Vector3.UP * 0.06
			_places[i].scale = Vector3(radius, 1.0, radius)


func hide_places() -> void:
	for place in _places:
		place.visible = false


func ring(at: Vector3, radius: float, color: Color, seconds: float = 0.35) -> void:
	var one: FlashRing = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % RINGS
	one.color = color
	one.time = seconds
	one.show_at(at, radius)


## A burst of bits: how many, how fast, how big.
func puff(at: Vector3, amount: int, color: Color, speed: float = 6.0, size: float = 0.22, seconds: float = 0.7) -> void:
	var one: CPUParticles3D = _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % PUFFS
	one.global_position = at
	one.amount = maxi(amount, 1)
	one.lifetime = seconds
	(one.mesh as BoxMesh).size = Vector3.ONE * size
	(one.material_override as StandardMaterial3D).albedo_color = color
	one.initial_velocity_min = speed * 0.4
	one.initial_velocity_max = speed
	one.restart()


## Behind him while he goes fast.
func trail(at: Vector3, on: bool, color: Color) -> void:
	_trail.global_position = at
	_trail.emitting = on
	(_trail.material_override as StandardMaterial3D).albedo_color = color
	_ribbon.global_position = at
	# Thin and see-through: the camera is right behind him.
	_ribbon.color = Color(color, 0.45)
	if _ribbon.emitting != on:
		_ribbon.emitting = on


## The line of a throw: the places on the way and a ring where it ends.
## bold: he is aiming; else only the ring.
func show_way(path: PackedVector3Array, to: Vector3, radius: float, color: Color, bold: bool, dot_size: float = 1.0) -> void:
	_dots_material.albedo_color = color
	var shown: int = mini(path.size(), DOTS) if bold else 0
	for i in shown:
		_dots.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * dot_size), path[i] + Vector3.UP * 0.8))
	_dots.visible_instance_count = shown
	_mark.visible = radius > 0.0
	if radius > 0.0:
		_mark.global_position = to + Vector3.UP * 0.07
		_mark.scale = Vector3(radius, 1.0, radius)
		_mark_material.set_shader_parameter("color", Color(color, 0.95 if bold else 0.4))


func hide_way() -> void:
	_dots.visible_instance_count = 0
	_mark.visible = false


func _particles() -> CPUParticles3D:
	var one := CPUParticles3D.new()
	one.emitting = false
	one.mesh = KitLook.box(Vector3.ONE * 0.2)
	one.material_override = KitLook.bright(Color.WHITE)
	one.direction = Vector3.UP
	one.spread = 75.0
	one.gravity = Vector3(0.0, -14.0, 0.0)
	one.scale_amount_min = 0.5
	one.scale_amount_max = 1.2
	one.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	one.emission_sphere_radius = 0.3
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	one.scale_amount_curve = fade
	return one
