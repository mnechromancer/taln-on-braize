class_name KitLook
extends RefCounted
## The four-kit run's plain materials and shapes (P2-41): one color a kit, from
## the palette. A graphics pass replaces what stands here, not who uses it.

const PALETTE: Palette = preload("res://data/art/palette.tres")
## A kit's color, by id.
const KIT_ROLES: Dictionary[StringName, StringName] = {
	&"meteor": &"agony_light",
	&"plague": &"ashynite",
	&"earth": &"stoneward_light",
	&"summon": &"voidlight_rim",
}


static func kit_color(id: StringName) -> Color:
	return PALETTE.color(KIT_ROLES.get(id, &"honor"))


## Its own light, no shade: signs, rings, shots.
static func bright(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color, alpha)
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.render_priority = 1
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Stone the pixel render draws: a base that shows unlit and a color light adds.
static func stone(base: Color, lit: Color, share: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_stone.gdshader")
	material.set_shader_parameter("base", Color(base.r * share, base.g * share, base.b * share))
	material.set_shader_parameter("albedo", lit)
	material.set_shader_parameter("seams", false)
	return material


static func part(mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, turned: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = turned
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func post(top: float, bottom: float, height: float, sides: int = 7) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return mesh


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	return mesh


## A flat ring one metre out, drawn in the ground's own squares; scale it.
static func ring(inner: float, color: Color, alpha: float = 1.0, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return part(ring_mesh(inner), ring_look(inner, color, alpha), at)


static func ring_mesh(inner: float) -> ArrayMesh:
	# Room at both edges for whole squares.
	return SkillBehavior.build_ring_mesh(maxf(inner - 0.15, 0.0), 1.15, 48)


static func ring_look(inner: float, color: Color, alpha: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_ring.gdshader")
	material.render_priority = 1
	material.set_shader_parameter("inner", inner)
	material.set_shader_parameter("color", Color(color, alpha))
	return material


## A ribbon behind something that flies (Godot's Trail3D): full where it is now,
## gone after this long.
static func trail(color: Color, width: float, seconds: float) -> Trail3D:
	var node := Trail3D.new()
	node.width = width
	node.lifetime = seconds
	node.color = color
	node.min_section_length = 0.3
	node.mesh_alignment = Trail3D.MESH_ALIGNMENT_BILLBOARD
	node.material_mode = Trail3D.MATERIAL_MODE_CUSTOM
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_trail.gdshader")
	# Over the outline pass, which redraws everything solid.
	material.render_priority = 1
	node.material = material
	var thin := Curve.new()
	thin.add_point(Vector2(0.0, 1.0))
	thin.add_point(Vector2(1.0, 0.0))
	node.width_curve = thin
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.85), Color(1.0, 1.0, 1.0, 0.0)])
	node.color_gradient = fade
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.emitting = false
	return node
