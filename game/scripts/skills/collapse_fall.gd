class_name CollapseFall
extends Node3D
## Placeholder look for one Collapse (P2-30): a copy of the structure's stone
## tips and sinks into the ground over fall_time while a ring of dust runs
## out from it to the burst's edge, and the burst's reach flashes on the
## ground for flash_time. Top-level, so it stays where the stone stood; frees
## itself.
##
## Its rings draw at render priority 1, after the pixel render's outline
## pass, which repaints the screen over anything transparent drawn before it
## (the same reason PixelFlipbook does).

const TILT_DEG := 28.0
const SQUASH := 0.25
const DUST_WIDTH := 0.35
const EDGE_WIDTH := 0.12
const SEGMENTS := 48
const LIFT := 0.04
const RENDER_PRIORITY := 1

var fall_time: float = 0.35
var flash_time: float = 0.2
var ring_color: Color = Color("d9a55b", 0.85)
var dust_color: Color = Color("c9b48a")

var _t: float = 0.0
var _height: float = 1.0
var _reach: float = 0.5
var _radius: float = 1.0
var _stone: Node3D
var _dust: MeshInstance3D
var _edge: MeshInstance3D


func _ready() -> void:
	top_level = true
	# Animated in _process, so engine interpolation would only smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Copies structure's meshes (not its groups or collision) and starts the fall.
func start(structure: Structure, radius: float) -> void:
	global_transform = structure.global_transform
	_reach = maxf(structure.reach(), 0.3)
	_radius = radius
	_stone = Node3D.new()
	add_child(_stone)
	var top: float = 0.5
	for node: Node in structure.find_children("*", "MeshInstance3D", true, false):
		if node is FlashRing:
			continue
		var src := node as MeshInstance3D
		var copy := MeshInstance3D.new()
		copy.mesh = src.mesh
		copy.material_override = src.material_override
		copy.transform = structure.global_transform.affine_inverse() * src.global_transform
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stone.add_child(copy)
		if src.mesh:
			var box: AABB = copy.transform * src.mesh.get_aabb()
			top = maxf(top, box.end.y)
	_height = top
	_dust = _ring(1.0 - DUST_WIDTH, dust_color)
	_edge = _ring(1.0 - EDGE_WIDTH, ring_color)
	_edge.scale = Vector3(radius, 1.0, radius)
	_step(0.0)


func is_showing() -> bool:
	return _dust != null and (_dust.visible or _edge.visible)


func _ring(inner: float, color: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.mesh = SkillBehavior.build_ring_mesh(inner, 1.0, SEGMENTS)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = RENDER_PRIORITY
	material.albedo_color = color
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.top_level = true
	add_child(ring)
	ring.global_position = global_position + Vector3.UP * LIFT
	return ring


func _process(delta: float) -> void:
	_t += delta
	_step(_t)
	if _t >= maxf(fall_time, flash_time):
		queue_free()


func _step(t: float) -> void:
	var k: float = clampf(t / maxf(fall_time, 0.001), 0.0, 1.0)
	var fall: float = k * k
	if _stone:
		_stone.visible = k < 1.0
		_stone.rotation = Vector3(deg_to_rad(TILT_DEG) * fall, 0.0, 0.0)
		_stone.position.y = -_height * fall
		_stone.scale = Vector3(1.0, lerpf(1.0, SQUASH, fall), 1.0)
	if _dust:
		var r: float = lerpf(_reach, _radius, sqrt(k))
		_dust.scale = Vector3(r, 1.0, r)
		_dust.visible = k < 1.0
		(_dust.material_override as StandardMaterial3D).albedo_color = Color(dust_color, dust_color.a * (1.0 - k))
	if _edge:
		var e: float = clampf(t / maxf(flash_time, 0.001), 0.0, 1.0)
		_edge.visible = e < 1.0
		(_edge.material_override as StandardMaterial3D).albedo_color = Color(ring_color, ring_color.a * (1.0 - e))
