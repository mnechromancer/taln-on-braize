class_name KitDress
extends RefCounted
## The four-kit run's stones as nine-sided columns (Art Direction, The Nine:
## "repetition with drift"; spec v1.56). Shapes only: what stops him or the
## swarm is the plain stone each of these stands in for.

const SIDES := 9


## A column's place: foot, radius, height, lean (radians), shade.
class Column:
	var at: Transform3D
	var shade: float

	func _init(foot: Vector3, radius: float, height: float, turned: float, lean: Vector2, tone: float) -> void:
		at = Transform3D(Basis.from_euler(Vector3(lean.x, turned, lean.y)).scaled_local(Vector3(radius, height, radius)), foot)
		shade = tone


static func _shaft() -> ArrayMesh:
	# Its foot at 0, one metre tall, one metre wide from the middle.
	var tool := SurfaceTool.new()
	var from := CylinderMesh.new()
	from.top_radius = 0.96
	from.bottom_radius = 1.0
	from.height = 1.0
	from.radial_segments = SIDES
	from.rings = 0
	tool.append_from(from, 0, Transform3D(Basis(), Vector3.UP * 0.5))
	return tool.commit()


## A splinter that stands on its foot: straight for a while, then to a point
## that isn't quite over its middle.
static func splinter(radius: float, height: float, number: int) -> ArrayMesh:
	const ROUND := 5
	var rng := RandomNumberGenerator.new()
	rng.seed = number + 1
	var foot: PackedVector3Array = []
	var waist: PackedVector3Array = []
	for k in ROUND:
		var out := Vector3(cos(TAU * k / ROUND), 0.0, sin(TAU * k / ROUND)) * radius
		foot.append(out * rng.randf_range(0.8, 1.05))
		waist.append(out * rng.randf_range(0.6, 0.85) + Vector3.UP * height * rng.randf_range(0.36, 0.5))
	var tip := Vector3(rng.randf_range(-0.3, 0.3) * radius, height, rng.randf_range(-0.3, 0.3) * radius)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for k in ROUND:
		var j: int = (k + 1) % ROUND
		for at: Vector3 in [foot[k], waist[k], waist[j], foot[k], waist[j], foot[j], waist[k], tip, waist[j]]:
			tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


static func stone_material() -> ShaderMaterial:
	var material: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"ground_mid"), KitLook.PALETTE.color(&"bone"), 0.75)
	material.set_shader_parameter("shaded", true)
	return material


## Many columns drawn at once.
static func columns(list: Array[Column], material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _shaft()
	many.instance_count = list.size()
	for i in list.size():
		many.set_instance_transform(i, list[i].at)
		many.set_instance_color(i, Color(list[i].shade, list[i].shade, list[i].shade))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	return node


## A pillar: one tall column and four round it, inside its radius.
static func pillar(foot: Vector3, radius: float, height: float, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	const TALL: Array[float] = [1.0, 0.72, 0.88, 0.5, 0.8]
	for i in TALL.size():
		var turned: float = TAU * i / 4.0 + foot.x
		var off: float = radius * 0.54 if i > 0 else 0.0
		list.append(Column.new(foot + Vector3(cos(turned), 0.0, sin(turned)) * off, radius * (0.44 if i > 0 else 0.68), height * TALL[i],
				rng.randf() * TAU, Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03)), rng.randf_range(0.85, 1.1)))
	return list


## High ground: columns packed into its block. Nobody's feet go under a top: none is higher than the block.
static func ledge(middle: Vector3, size: Vector3, height: float, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	const APART := 1.32
	const WIDE := 0.86
	var across: int = maxi(2, roundi(size.x / APART))
	var along: int = maxi(2, roundi(size.z / APART))
	var inset: float = WIDE - 0.12
	for i in across + 1:
		for j in along + 1:
			var rim: bool = i == 0 or j == 0 or i == across or j == along
			var at := Vector3(lerpf(inset, size.x - inset, float(i) / across) - size.x * 0.5, 0.0,
					lerpf(inset, size.z - inset, float(j) / along) - size.z * 0.5)
			var short: float = rng.randf_range(0.0, 0.3) if rim else rng.randf_range(0.0, 0.05)
			list.append(Column.new(middle + at, WIDE, height - short, rng.randf() * TAU, Vector2.ZERO, rng.randf_range(0.82, 1.12)))
	return list


## Along the map's edge: a low row, and a taller one behind it.
static func edge(from: Vector3, to: Vector3, out: Vector3, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	var count: int = maxi(1, roundi(from.distance_to(to) / 1.9))
	for i in count + 1:
		var at: Vector3 = from.lerp(to, float(i) / count)
		list.append(Column.new(at + out * rng.randf_range(1.2, 1.7), 1.2, rng.randf_range(1.2, 2.7), rng.randf() * TAU,
				Vector2(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.05, 0.05)), rng.randf_range(0.75, 1.0)))
		list.append(Column.new(at + out * rng.randf_range(3.4, 4.4), 1.6, 2.4 + pow(rng.randf(), 2.0) * 6.5, rng.randf() * TAU,
				Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.06, 0.06)), rng.randf_range(0.6, 0.85)))
	return list


## Far off on every side, in nines: alike, and none quite straight.
static func far_off(map: Rect2) -> Array[Column]:
	var list: Array[Column] = []
	var n: int = 0
	var z: float = map.end.y + 20.0
	while z > map.position.y - 60.0:
		for side: float in [-1.0, 1.0]:
			var k: int = n % 9
			n += 1
			list.append(Column.new(Vector3(side * (map.end.x + 17.0 + (k * 5 % 9) * 2.6), 0.0, z + side * 4.0), 3.0 + k % 3, 13.0 + (k * 4 % 9) * 2.6,
					k, Vector2((k * 7 % 9 - 4) * 0.022, (k * 4 % 9 - 4) * 0.022), 0.7))
		z -= 11.0
	var apart: float = maxf(15.0, map.size.x / 4.5)
	for k in 9:
		list.append(Column.new(Vector3((k - 4) * apart + (k * 2 % 9) - 4.0, 0.0, map.position.y - 42.0 - (k * 5 % 9) * 4.0), 5.0,
				20.0 + (k * 4 % 9) * 3.4, k, Vector2(0.03, (k * 7 % 9 - 4) * 0.02), 0.7))
	return list


## An outpost: a tall stone with a lit split, the block its eye is in, and
## eight smaller stones bowed in to it. split: what shows in its splits. light:
## what floats over it.
static func outpost(radius: float, height: float, eye: Vector3, stone: Material, split: Material, light: Material) -> Node3D:
	var root := Node3D.new()
	root.add_child(KitLook.part(KitLook.post(radius * 0.44, radius * 0.78, height * 1.05, SIDES), stone, Vector3.UP * height * 0.525,
			Vector3(0.0, 0.0, -0.04)))
	# The eye looks out of this, and the split goes down from it.
	root.add_child(KitLook.part(KitLook.box(Vector3(1.9, 2.1, eye.z - 0.35)), stone, Vector3(eye.x, eye.y, (eye.z - 0.35) * 0.5)))
	root.add_child(KitLook.part(KitLook.box(Vector3(0.3, eye.y - 1.4, 0.3)), split, Vector3(eye.x, (eye.y - 1.4) * 0.5 + 0.2, radius * 0.74)))
	for side: float in [-1.0, 1.0]:
		root.add_child(KitLook.part(KitLook.box(Vector3(0.3, height * 0.42, 0.34)), split, Vector3(side * radius * 0.55, height * 0.6, 0.0)))
	root.add_child(KitLook.part(KitLook.post(0.0, 0.5, 0.75, 4), light, Vector3.UP * (height + 1.35)))
	root.add_child(KitLook.part(KitLook.post(0.5, 0.0, 0.75, 4), light, Vector3.UP * (height + 0.6)))
	for i in 8:
		var turned: float = TAU * i / 8.0 + PI / 8.0
		var tall: float = height * (0.36 + 0.055 * (i * 5 % 8))
		var hand := Node3D.new()
		hand.rotation.y = -turned
		hand.position = Vector3(cos(turned), 0.0, sin(turned)) * radius * 1.08
		var lean := Node3D.new()
		lean.rotation.z = 0.3
		lean.add_child(KitLook.part(KitLook.post(radius * 0.1, radius * 0.25, tall, SIDES), stone, Vector3.UP * tall * 0.5))
		hand.add_child(lean)
		root.add_child(hand)
	return root


# --- Roshar, as he remembers it (P2-57) --------------------------------------------

## Rock in the colors of a place by day, in layers.
static func day_stone(tuning: KitPlaceTuning) -> ShaderMaterial:
	var material: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(tuning.rock_role), KitLook.PALETTE.color(tuning.rock_lit_role), 0.75)
	material.set_shader_parameter("shaded", true)
	material.set_shader_parameter("layers", tuning.layers)
	material.set_shader_parameter("mossy", tuning.mossy)
	material.set_shader_parameter("grass", KitLook.PALETTE.color(&"grass"))
	material.set_shader_parameter("crem", KitLook.PALETTE.color(&"crem"))
	return material


## A stack of flat stones, each a little farther from where the storms come
## from (the east) than the one under it. None is wider than the pillar.
static func stack(foot: Vector3, radius: float, height: float, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	var at: float = 0.0
	var count: int = maxi(3, roundi(height / 1.5))
	for i in count:
		var share: float = float(i) / count
		var tall: float = height / count
		var wide: float = radius * (1.0 - 0.34 * share) * rng.randf_range(0.8, 1.0)
		var off := Vector3(-(radius - wide) * rng.randf_range(0.5, 0.95), at, (radius - wide) * rng.randf_range(-0.6, 0.6))
		list.append(Column.new(foot + off, wide, tall + 0.02, rng.randf() * TAU, Vector2.ZERO, rng.randf_range(0.86, 1.08)))
		at += tall
	return list


## High ground: wide flat stones laid over each other, filling its block up to its top.
static func terrace(middle: Vector3, size: Vector3, height: float, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	var count: int = maxi(2, roundi(height / 1.1))
	for i in count:
		var last: bool = i == count - 1
		var in_by := Vector3(rng.randf_range(0.0, 0.5), 0.0, rng.randf_range(0.0, 0.5)) if not last else Vector3.ZERO
		var tall: float = height / count
		list.append(Transform3D(Basis().scaled(Vector3(size.x - in_by.x, tall + 0.01, size.z - in_by.z)),
				middle + Vector3(-in_by.x * 0.4, tall * (i + 0.5), rng.randf_range(-0.5, 0.5) * in_by.z)))
	return list


## Many blocks drawn at once.
static func blocks(list: Array[Transform3D], material: Material, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = KitLook.box(Vector3.ONE)
	many.instance_count = list.size()
	for i in list.size():
		var tone: float = rng.randf_range(0.88, 1.08)
		many.set_instance_transform(i, list[i])
		many.set_instance_color(i, Color(tone, tone, tone))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	return node


## Round the map: low boulders, worn round, with gaps between them.
static func boulders(from: Vector3, to: Vector3, out: Vector3, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	var count: int = maxi(1, roundi(from.distance_to(to) / 2.6))
	for i in count + 1:
		if rng.randf() < 0.18:
			continue
		var at: Vector3 = from.lerp(to, float(i) / count) + out * rng.randf_range(2.0, 3.2)
		var wide: float = rng.randf_range(1.1, 2.1)
		var tall: float = rng.randf_range(0.5, 1.3)
		list.append(Column.new(at, wide, tall, rng.randf() * TAU, Vector2.ZERO, rng.randf_range(0.8, 1.0)))
		list.append(Column.new(at + Vector3(-0.25, tall, 0.0), wide * 0.66, tall * 0.6, rng.randf() * TAU, Vector2.ZERO, rng.randf_range(0.9, 1.1)))
	return list


## Flat hills far off. The air takes them.
static func hills(map: Rect2, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	var middle: Vector2 = map.get_center()
	for k in 26:
		var round_it: float = TAU * k / 26.0 + rng.randf() * 0.15
		var off := Vector2(sin(round_it) * (map.size.x * 0.5 + rng.randf_range(34.0, 80.0)), -cos(round_it) * (map.size.y * 0.5 + rng.randf_range(30.0, 70.0)))
		var at := Vector3(middle.x + off.x, 0.0, middle.y + off.y)
		var wide: float = rng.randf_range(8.0, 17.0)
		var up: float = 0.0
		for i in rng.randi_range(2, 4):
			var tall: float = rng.randf_range(2.0, 5.0)
			list.append(Column.new(at + Vector3(-i * 0.8, up, 0.0), wide, tall, rng.randf() * TAU, Vector2.ZERO, rng.randf_range(0.8, 1.05)))
			up += tall
			wide *= rng.randf_range(0.6, 0.85)
	return list


## Tufts of blades on the ground, where nothing stands on it.
static func tufts(count: int, map: Rect2, free: Callable, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var angle: float = TAU * i / 5.0 + 0.3
		var side := Vector3(cos(angle), 0.0, sin(angle))
		var foot := Vector3(-side.z, 0.0, side.x) * 0.13 * (0.5 + 0.5 * float(i % 2))
		for at: Vector3 in [foot - side * 0.05, foot + side * 0.05, foot * 1.7 + Vector3.UP * (0.7 + 0.3 * float(i % 3) * 0.5)]:
			tool.set_color(Color.WHITE)
			tool.add_vertex(at)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = tool.commit()
	var places: Array[Transform3D] = []
	for i in count * 3:
		if places.size() >= count:
			break
		# In clumps: most of them stand near the one before.
		var at := Vector2(rng.randf_range(map.position.x - 6.0, map.end.x + 6.0), rng.randf_range(map.position.y - 6.0, map.end.y + 6.0))
		for k in 5:
			var by: Vector2 = at + Vector2(rng.randfn(0.0, 0.7), rng.randfn(0.0, 0.7))
			if free.call(Vector3(by.x, 0.0, by.y)):
				places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.35, 0.8)), Vector3(by.x, 0.0, by.y)))
	many.instance_count = places.size()
	for i in places.size():
		var tone: float = rng.randf()
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, Color(tone, tone, tone))
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/kit_grass.gdshader")
	material.set_shader_parameter("color", KitLook.PALETTE.color(&"grass"))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
