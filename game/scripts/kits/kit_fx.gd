class_name KitFx
extends Node3D
## What blows look like on the four-kit run (P2-41): rings, dust, and the line
## of a throw. All of it is presentation: nothing here is asked about anything.

const RINGS := 20
const PUFFS := 20
const DOTS := 150
const DOT := 0.24
const STREAKS := 40
const SPIKES := 24
const PLACES := 40
const SPIKE_TALL := 2.1
const RING_INNER := 0.86
## Pillars whose fall is shown at once, and how wide the edge of each strip is.
const FALLS := 3
const EDGE := 0.16
## An arc's pieces, and how long it takes to go round.
const ARC := 8
const ARC_SECONDS := 0.08

## The side the last blow came from.
var from_right: bool = false

## {node, look, left, all} each.
var _rings: Array[Dictionary] = []
var _next_ring: int = 0
var _puffs: Array[CPUParticles3D] = []
var _next_puff: int = 0
var _dots: MultiMesh
var _dots_node: MultiMeshInstance3D
var _dots_material: ShaderMaterial
var _mark: MeshInstance3D
var _mark_material: ShaderMaterial
var _trail: CPUParticles3D
var _ribbon: Trail3D
## {node, look, left, all} each.
var _streaks: Array[Dictionary] = []
var _next_streak: int = 0
var _spikes: Array[Dictionary] = []
var _next_spike: int = 0
var _places: Array[MeshInstance3D] = []
var _places_material: ShaderMaterial
## Three edges a strip: along each side, and across its far end.
var _falls: Array[MeshInstance3D] = []
var _falls_material: ShaderMaterial
## By whose they are: the Thunderclast's is nobody's (null).
var _lanes: Dictionary[Object, MeshInstance3D] = {}
var _grip: MeshInstance3D
var _grip_material: ShaderMaterial
## The ground round a Fortress whose nine are about to close in or fly out, by whose it is.
var _wheels: Dictionary[Node3D, MeshInstance3D] = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in RINGS:
		var look: ShaderMaterial = KitLook.ring_look(RING_INNER, Color.WHITE)
		look.set_shader_parameter("thick", KitLook.sides.own_ring)
		var ring := KitLook.part(KitLook.ring_mesh(RING_INNER), look)
		ring.visible = false
		add_child(ring)
		_rings.append({"node": ring, "look": look, "left": 0.0, "all": 1.0})
	for i in PUFFS:
		var puff := _particles()
		puff.one_shot = true
		puff.explosiveness = 1.0
		add_child(puff)
		_puffs.append(puff)
	_dots = MultiMesh.new()
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.mesh = KitLook.card()
	_dots.instance_count = DOTS
	_dots.visible_instance_count = 0
	_dots_material = KitLook.bit_look(KitLook.Bit.ORB, Color.WHITE)
	_dots_node = MultiMeshInstance3D.new()
	_dots_node.multimesh = _dots
	_dots_node.material_override = _dots_material
	_dots_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots_node.top_level = true
	add_child(_dots_node)
	_mark_material = KitLook.ring_look(0.88, Color.WHITE, 0.9)
	# However far he reaches it is a line: what is wide and has teeth is theirs.
	_mark_material.set_shader_parameter("thick", KitLook.sides.own_ring)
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
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/kit_streak.gdshader")
		# Over the outline pass, which redraws everything solid.
		look.render_priority = 1
		var streak := KitLook.part(KitLook.card(), look)
		streak.visible = false
		add_child(streak)
		_streaks.append({"node": streak, "look": look, "left": 0.0, "all": 1.0})
	for i in SPIKES:
		var spike := KitLook.part(KitDress.splinter(0.5, SPIKE_TALL, i), KitLook.stone(Color.WHITE, KitLook.PALETTE.color(&"bone")))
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
	_falls_material = KitLook.glow(Color.WHITE)
	for i in FALLS * 3:
		var side := KitLook.part(KitLook.box(Vector3.ONE), _falls_material)
		side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		side.visible = false
		add_child(side)
		_falls.append(side)


func _process(delta: float) -> void:
	for list: Array[Dictionary] in [_streaks, _rings]:
		for one: Dictionary in list:
			if one.left > 0.0:
				one.left -= delta
				(one.look as ShaderMaterial).set_shader_parameter("left", clampf(one.left / one.all, 0.0, 1.0))
				(one.node as MeshInstance3D).visible = one.left > 0.0 and one.left <= one.all
	for one: Dictionary in _spikes:
		if one.left > 0.0:
			one.left -= delta
			var node: MeshInstance3D = one.node
			node.visible = one.left > 0.0 and one.left < 0.4
			# Up at once, down slowly.
			var up: float = clampf((0.4 - one.left) * 12.0, 0.0, 1.0) * clampf(one.left * 5.0, 0.0, 1.0)
			node.position = (one.at as Vector3) + Vector3.UP * (up - 1.0) * SPIKE_TALL


## A line that fades: a thorn's way, a bolt.
func streak(from: Vector3, to: Vector3, color: Color, width: float, seconds: float, later: float = 0.0) -> void:
	var length: float = from.distance_to(to)
	if length < 0.05:
		return
	var one: Dictionary = _streaks[_next_streak]
	_next_streak = (_next_streak + 1) % STREAKS
	var node: MeshInstance3D = one.node
	var dir: Vector3 = (to - from) / length
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(dir, up).scaled_local(Vector3(width, width, length)), (from + to) * 0.5)
	var look: ShaderMaterial = one.look
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("core", KitLook.core_of(color))
	look.set_shader_parameter("left", 1.0)
	node.visible = later <= 0.0
	one.left = seconds + later
	one.all = seconds


## Stone comes up here for a moment, this much later.
func spike(at: Vector3, color: Color, later: float = 0.0) -> void:
	var one: Dictionary = _spikes[_next_spike]
	_next_spike = (_next_spike + 1) % SPIKES
	one.at = Vector3(at.x, 0.0, at.z)
	one.left = 0.4 + later
	((one.node as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("base", color * 0.8)


## A blow in front of him: an arc that goes with his arm, broad in the middle, once
## from one side and once from the other.
func swing(at: Vector3, look: Vector3, reach: float, color: Color) -> void:
	from_right = not from_right
	var side: float = 1.0 if from_right else -1.0
	var right := Vector3(-look.z, 0.0, look.x)
	var last := Vector3.INF
	for i in ARC + 1:
		var turned: float = lerpf(1.15, -1.15, float(i) / ARC) * side
		var next: Vector3 = at + Vector3.UP * (1.45 - 0.7 * i / ARC) + right * sin(turned) * reach + look * cos(turned) * reach
		if last != Vector3.INF:
			streak(last, next, color, lerpf(0.08, 0.3, sin(PI * (i - 0.5) / ARC)), 0.14, ARC_SECONDS * (i - 1) / ARC)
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
	var one: Dictionary = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % RINGS
	var node: MeshInstance3D = one.node
	node.global_position = at + Vector3.UP * FlashRing.LIFT
	node.scale = Vector3(radius, 1.0, radius)
	var look: ShaderMaterial = one.look
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("left", 1.0)
	node.visible = seconds > 0.0
	one.left = seconds
	one.all = seconds


## A burst of bits: how many, how fast, how big. Bone is stone and comes off in
## chips; any other color is light and goes in sparks.
func puff(at: Vector3, amount: int, color: Color, speed: float = 6.0, size: float = 0.22, seconds: float = 0.7) -> void:
	var one: CPUParticles3D = _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % PUFFS
	one.global_position = at
	one.amount = maxi(amount, 1)
	one.lifetime = seconds
	var stone: bool = color.is_equal_approx(KitLook.PALETTE.color(&"bone"))
	(one.mesh as QuadMesh).size = Vector2.ONE
	one.scale_amount_min = size * (0.7 if stone else 0.6)
	one.scale_amount_max = size * (2.0 if stone else 1.5)
	_paint(one.material_override as ShaderMaterial, KitLook.Bit.CHIP if stone else KitLook.Bit.SPARK, color)
	one.initial_velocity_min = speed * 0.4
	one.initial_velocity_max = speed
	one.restart()


## Behind him while he goes fast.
func trail(at: Vector3, on: bool, color: Color) -> void:
	_trail.global_position = at
	_trail.emitting = on
	_paint(_trail.material_override as ShaderMaterial, KitLook.Bit.SPARK, color)
	_ribbon.global_position = at
	# Thin and see-through: the camera is right behind him.
	_ribbon.color = Color(color, 0.45)
	(_ribbon.material as ShaderMaterial).set_shader_parameter("core", KitLook.core_of(color))
	if _ribbon.emitting != on:
		_ribbon.emitting = on


## The line of a throw: the places on the way and a ring where it ends.
## bold: he is aiming; else only the ring.
func show_way(path: PackedVector3Array, to: Vector3, radius: float, color: Color, bold: bool, dot_size: float = 1.0) -> void:
	_paint(_dots_material, KitLook.Bit.ORB, color)
	var shown: int = mini(path.size(), DOTS) if bold else 0
	for i in shown:
		_dots.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * dot_size * DOT), path[i] + Vector3.UP * 0.8))
	_dots.visible_instance_count = shown
	_mark.visible = radius > 0.0
	if radius > 0.0:
		_mark.global_position = to + Vector3.UP * 0.07
		_mark.scale = Vector3(radius, 1.0, radius)
		_mark_material.set_shader_parameter("color", Color(color, 0.95 if bold else 0.4))


## Where pillars would come to lie: [from its foot, to its top] each, and how
## far to each side they reach, there and there. thick: how wide its edges are,
## so they show from far off too.
func show_falls(lines: Array[Array], wide: Vector2, color: Color, thick: float = 1.0) -> void:
	if not lines.is_empty():
		_falls_material.set_shader_parameter("color", color)
		_falls_material.set_shader_parameter("core", KitLook.core_of(color))
	for i in FALLS:
		var shown: bool = i < lines.size()
		for k in 3:
			_falls[i * 3 + k].visible = shown
		if not shown:
			continue
		var from: Vector3 = lines[i][0]
		var to: Vector3 = lines[i][1]
		var along: Vector3 = (to - from).normalized()
		var side: Vector3 = Vector3.UP.cross(along)
		_edge(_falls[i * 3], from + side * wide.x, to + side * wide.y, thick)
		_edge(_falls[i * 3 + 1], from - side * wide.x, to - side * wide.y, thick)
		_edge(_falls[i * 3 + 2], to - side * wide.y, to + side * wide.y, thick)


## The lane their Thunderclast is about to run down (KitCharge), half as wide as
## this. share: how much of the warning is over.
func show_lane(from: Vector3, to: Vector3, half: float, share: float, color: Color = KitLook.foe_light(), whose: Object = null) -> void:
	if not _lanes.has(whose):
		var made := ShaderMaterial.new()
		made.shader = preload("res://shaders/kit_lane.gdshader")
		made.render_priority = 1
		var card := PlaneMesh.new()
		card.size = Vector2.ONE
		var sign_of_it: MeshInstance3D = KitLook.part(card, made)
		sign_of_it.top_level = true
		sign_of_it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sign_of_it)
		_lanes[whose] = sign_of_it
	var lane: MeshInstance3D = _lanes[whose]
	var look := lane.material_override as ShaderMaterial
	from.y = 0.0
	to.y = 0.0
	var along: Vector3 = to - from
	var long: float = along.length()
	lane.visible = long > 0.5
	if not lane.visible:
		return
	along /= long
	lane.global_transform = Transform3D(Basis.looking_at(along).scaled_local(Vector3(half * 2.0 + 1.0, 1.0, long + 1.0)), (from + to) * 0.5 + Vector3.UP * 0.07)
	look.set_shader_parameter("from", Vector2(from.x, from.z))
	look.set_shader_parameter("way", Vector2(along.x, along.z))
	look.set_shader_parameter("along", long)
	look.set_shader_parameter("half_wide", half)
	look.set_shader_parameter("share", share)
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("dark", Color(KitLook.core_of(color), 0.6))


func hide_lane(whose: Object = null) -> void:
	if not _lanes.has(whose):
		return
	if whose == null:
		_lanes[whose].visible = false
		return
	_lanes[whose].queue_free()
	_lanes.erase(whose)


## The ring their Thunderclast is in under the ground, and where its fingers will
## close (KitGrip). share: how much of the warning is over, 0 while it still goes.
func show_grip(at: Vector3, radius: float, share: float) -> void:
	if _grip == null:
		_grip_material = ShaderMaterial.new()
		_grip_material.shader = preload("res://shaders/kit_grip.gdshader")
		_grip_material.render_priority = 1
		_grip_material.set_shader_parameter("color", KitLook.foe_light())
		_grip_material.set_shader_parameter("dark", Color(KitLook.core_of(KitLook.foe_light()), 0.6))
		var card := PlaneMesh.new()
		card.size = Vector2.ONE
		_grip = KitLook.part(card, _grip_material)
		_grip.top_level = true
		_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_grip)
	_grip.visible = true
	_grip.global_transform = Transform3D(Basis().scaled(Vector3(radius * 2.0 + 2.0, 1.0, radius * 2.0 + 2.0)), Vector3(at.x, 0.07, at.z))
	_grip_material.set_shader_parameter("middle", Vector2(at.x, at.z))
	_grip_material.set_shader_parameter("wide", radius)
	_grip_material.set_shader_parameter("share", share)


func hide_grip() -> void:
	if _grip:
		_grip.visible = false


## Where nobody may be when the nine that go round a Fortress close in or fly out
## (KitWheel): from so near its middle to so far. share: how much of the warning is over.
func show_wheel(whose: Node3D, zone: Vector2, share: float, goes_in: bool) -> void:
	if not _wheels.has(whose):
		var made := ShaderMaterial.new()
		made.shader = preload("res://shaders/kit_wheel.gdshader")
		made.render_priority = 1
		made.set_shader_parameter("color", KitLook.foe_light())
		made.set_shader_parameter("dark", Color(KitLook.core_of(KitLook.foe_light()), 0.6))
		var card := PlaneMesh.new()
		card.size = Vector2.ONE
		var sign_of_it: MeshInstance3D = KitLook.part(card, made)
		sign_of_it.top_level = true
		sign_of_it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sign_of_it)
		_wheels[whose] = sign_of_it
	var at: Vector3 = whose.global_position
	var mark: MeshInstance3D = _wheels[whose]
	mark.visible = true
	mark.global_transform = Transform3D(Basis().scaled(Vector3(zone.y * 2.0 + 2.0, 1.0, zone.y * 2.0 + 2.0)), Vector3(at.x, 0.07, at.z))
	var look := mark.material_override as ShaderMaterial
	look.set_shader_parameter("middle", Vector2(at.x, at.z))
	look.set_shader_parameter("zone", zone)
	look.set_shader_parameter("share", share)
	look.set_shader_parameter("goes_in", goes_in)


func hide_wheel(whose: Node3D) -> void:
	if _wheels.has(whose):
		_wheels[whose].visible = false


func _edge(node: MeshInstance3D, from: Vector3, to: Vector3, thick: float) -> void:
	node.global_transform = Transform3D(Basis.looking_at(to - from).scaled_local(Vector3(EDGE * thick, 0.05, from.distance_to(to) + EDGE * thick)),
			(from + to) * 0.5 + Vector3.UP * 0.08)


func hide_way() -> void:
	_dots.visible_instance_count = 0
	_mark.visible = false


func _particles() -> CPUParticles3D:
	var one := CPUParticles3D.new()
	one.emitting = false
	one.mesh = KitLook.card()
	one.material_override = KitLook.bit_look(KitLook.Bit.SPARK, Color.WHITE)
	one.direction = Vector3.UP
	one.spread = 75.0
	one.gravity = Vector3(0.0, -14.0, 0.0)
	one.scale_amount_min = 0.1
	one.scale_amount_max = 0.24
	one.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	one.emission_sphere_radius = 0.3
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	one.scale_amount_curve = fade
	return one


func _paint(look: ShaderMaterial, kind: KitLook.Bit, color: Color) -> void:
	look.set_shader_parameter("kind", kind)
	look.set_shader_parameter("color", color)
	# A spark is too small for a dark middle.
	look.set_shader_parameter("core", color.lerp(Color.WHITE, 0.6) if kind == KitLook.Bit.SPARK else KitLook.core_of(color))
