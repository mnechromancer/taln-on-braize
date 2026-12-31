class_name KitLook
extends RefCounted
## The four-kit run's materials and shapes (P2-41), and whose color is whose
## (P2-48): one color a kit, one light for the enemy, all from the palette.
## Everything that shines or flies is drawn in the map's own squares.

## What a bit in the air is, as kit_bit.gdshader knows it.
enum Bit { CHIP, SPARK, ORB, WISP, ROCK, STAR, HIT }
## Whose a model's materials are.
enum Whose { TALN, HIS, THEIRS, COPY }

const PALETTE: Palette = preload("res://data/art/palette.tres")
## A kit's color, by id. The army's is in the sides' tuning.
const KIT_ROLES: Dictionary[StringName, StringName] = {
	&"meteor": &"agony_light",
	&"plague": &"ashynite",
	&"earth": &"stoneward_light",
}

static var sides: KitSidesTuning = preload("res://data/tuning/kits/kit_sides_tuning.tres")
## How far he looks through the sight, 0 to 1 (KitPlace, each frame).
static var through_sight: float = 0.0
## Where the camera and he are now (KitPlace, each frame).
static var eye: Vector3 = Vector3.ZERO
static var him: Vector3 = Vector3.ZERO


## Where it stands in this picture. A tick is longer than a picture on a quick screen:
## whatever is drawn at somebody, or measured from him for something drawn, goes by this
## and not by global_position (P2-153).
static func seen(node: Node3D) -> Vector3:
	return node.global_position if Engine.is_in_physics_frame() else node.get_global_transform_interpolated().origin


static func kit_color(id: StringName) -> Color:
	return PALETTE.color(sides.army_light if id == &"summon" else KIT_ROLES.get(id, &"honor"))


## The enemy's own light: shots, marks, lamps, bars.
static func foe_light() -> Color:
	return PALETTE.color(sides.foe_light)


## What shows through their stones.
static func foe_crack() -> Color:
	return PALETTE.color(sides.foe_crack)


## What sets an elite apart: on its body, over its fall, on the HUD and the map.
static func elite_gold() -> Color:
	return PALETTE.color(sides.foe_elite)


## What is in the middle of a light of this color: dark in theirs, nearly white in his.
static func core_of(color: Color) -> Color:
	if color.is_equal_approx(foe_light()):
		return PALETTE.color(sides.foe_dark)
	return color.lerp(Color.WHITE, 0.7)


## A model's material as this run shows it. Models name what a part is (stone,
## the enemy's light); whose side it is on decides the color.
static func worn(color: Color, own_light: float, side: Whose) -> Color:
	var out: Color = color
	if side == Whose.THEIRS:
		if own_light <= 0.0 and color.s > 0.4:
			# The only bright color on their shells is an elite's gold.
			out = elite_gold()
		elif own_light <= 0.0:
			# As light or dark as the model has it, against its middle shell.
			out = sides.stone_of_theirs() * (color.get_luminance() / 0.28)
		else:
			out = foe_crack() if own_light >= FigureModel.HALF_LIT_BELOW else foe_light()
	elif side == Whose.COPY:
		# His own shape with nothing of his in it.
		out = foe_crack() if own_light > 0.0 else PALETTE.color(&"storm") * (0.35 + color.get_luminance() * 1.6)
	elif side == Whose.HIS and color.s > 0.2 and absf(color.h - PALETTE.color(&"voidlight_rim").h) < 0.06:
		out = sides.stone_of_the_army() * (color.v / 0.5) if own_light <= 0.0 else PALETTE.color(sides.army_light)
	return Color(minf(out.r, 1.0), minf(out.g, 1.0), minf(out.b, 1.0))


## What shines on something solid: a split in a stone, a sign.
static func glow(color: Color, core: Color = core_of(color), beat: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_glow.gdshader")
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("core", core)
	material.set_shader_parameter("beat", beat)
	return material


## What a bit in the air looks like (kit_bit.gdshader), for a card a metre wide.
static func bit_look(kind: Bit, color: Color, core: Color = core_of(color)) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_bit.gdshader")
	material.set_shader_parameter("kind", kind)
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("core", core)
	return material


## A card a metre wide: the shader turns it to the eye.
static func card() -> QuadMesh:
	var mesh := QuadMesh.new()
	# It turns whichever way, so it needs room on every side.
	mesh.custom_aabb = AABB(Vector3.ONE * -0.71, Vector3.ONE * 1.42)
	return mesh


## One bit by itself, this wide.
static func bit(kind: Bit, color: Color, wide: float, core: Color = core_of(color)) -> MeshInstance3D:
	var node := part(card(), bit_look(kind, color, core))
	node.scale = Vector3.ONE * wide
	return node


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
	material.set_shader_parameter("core", core_of(color))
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


## Each frame, for the big ones of theirs, one that stands `at` and is so `wide`: how near
## the eye nothing of it is drawn (through the sight he may stand right under one, and
## then it is all there is to see), and a hole he is seen through while it hides him.
static func make_room(looks: Array[ShaderMaterial], at: Vector3, wide: float, delta: float) -> void:
	var open: float = sides.him_room if hides_him(at, wide + sides.him_beside) else 0.0
	for look in looks:
		look.set_shader_parameter("eye_room", lerpf(sides.eye_room, sides.eye_room_sight, through_sight))
		var is_open: float = look.get_shader_parameter("him_room")
		if is_open != open:
			look.set_shader_parameter("him_room", move_toward(is_open, open, delta * sides.him_opens))


## Something so wide that stands there is between the camera and him, seen from above.
static func hides_him(at: Vector3, wide: float) -> bool:
	var from := Vector2(eye.x, eye.z)
	var to := Vector2(him.x, him.z)
	var here := Vector2(at.x, at.z)
	return Geometry2D.get_closest_point_to_segment(here, from, to).distance_to(here) < wide and here.distance_to(from) < to.distance_to(from) + wide
