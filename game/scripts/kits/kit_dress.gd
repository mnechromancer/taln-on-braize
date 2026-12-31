class_name KitDress
extends RefCounted
## The four-kit run's stones as nine-sided columns (Art Direction, The Nine:
## "repetition with drift"; spec v1.56). Shapes only: what stops him or the
## swarm is the plain stone each of these stands in for.

const SIDES := 9

## What a column is: a shaft, a block, a splinter as wide as a shaft at its foot, or half of a shaft.
enum Shape { SHAFT, BLOCK, SPIKE, HALF }


## A column's place: foot, radius, height, lean (radians), shade.
class Column:
	var at: Transform3D
	var shade: float
	var shape: Shape = Shape.SHAFT

	func _init(foot: Vector3, radius: float, height: float, turned: float, lean: Vector2, tone: float) -> void:
		at = Transform3D(Basis.from_euler(Vector3(lean.x, turned, lean.y)).scaled_local(Vector3(radius, height, radius)), foot)
		shade = tone


	## Another shape in the same place. wide, deep: these many times as much across and from front to back.
	func as_a(what: Shape, wide: float = 1.0, deep: float = 1.0) -> Column:
		shape = what
		at.basis = at.basis.scaled_local(Vector3(wide, 1.0, deep))
		return self


static func mesh_of(shape: Shape) -> Mesh:
	match shape:
		Shape.BLOCK:
			return _block()
		Shape.SPIKE:
			return _spike()
		Shape.HALF:
			return _half()
	return shaft()


## Two metres wide and deep, one high, on its foot, its upper edges worn.
static func _block() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	const FOOT: Array[Vector3] = [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	const TOP: Array[Vector3] = [Vector3(-0.97, 1, -0.93), Vector3(0.95, 0.985, -0.96), Vector3(0.96, 1, 0.94), Vector3(-0.94, 0.98, 0.96)]
	for k in 4:
		var j: int = (k + 1) % 4
		for at: Vector3 in [FOOT[k], FOOT[j], TOP[j], FOOT[k], TOP[j], TOP[k]]:
			tool.add_vertex(at)
	for at: Vector3 in [TOP[0], TOP[1], TOP[2], TOP[0], TOP[2], TOP[3]]:
		tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


static func _spike() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	const ROUND := 6
	var foot: PackedVector3Array = []
	var waist: PackedVector3Array = []
	for k in ROUND:
		var out := Vector3(cos(TAU * k / ROUND), 0.0, sin(TAU * k / ROUND))
		foot.append(out)
		waist.append(out * (0.62 + 0.1 * (k % 2)) + Vector3.UP * (0.42 + 0.07 * (k % 3)))
	var tip := Vector3(0.12, 1.0, -0.08)
	for k in ROUND:
		var j: int = (k + 1) % ROUND
		for at: Vector3 in [foot[k], foot[j], waist[j], foot[k], waist[j], waist[k], waist[k], waist[j], tip]:
			tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


## The half of a shaft on the side of +x, flat where the other half was.
static func _half() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	const ROUND := 5
	var foot: PackedVector3Array = []
	var top: PackedVector3Array = []
	for k in ROUND + 1:
		var a: float = -PI * 0.5 + PI * k / ROUND
		foot.append(Vector3(cos(a), 0.0, sin(a)))
		top.append(Vector3(cos(a) * 0.96, 1.0 - 0.02 * (k * 2 % 3), sin(a) * 0.96))
	for k in ROUND + 1:
		var j: int = (k + 1) % (ROUND + 1)
		for at: Vector3 in [foot[k], foot[j], top[j], foot[k], top[j], top[k]]:
			tool.add_vertex(at)
	for k in range(1, ROUND):
		for at: Vector3 in [top[0], top[k], top[k + 1]]:
			tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


static func shaft() -> ArrayMesh:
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


## Many columns of one shape drawn at once.
static func columns(list: Array[Column], material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = shaft() if list.is_empty() else mesh_of(list[0].shape)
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


## A stone of a ring that turns (KitRingStone), round its own middle: nine blocks
## side by side and a post at each end. Nothing of it is higher than it is.
static func ring_stone(long: float, high: float, thick: float, number: int) -> Array[Column]:
	var list: Array[Column] = []
	for i in SIDES:
		var n: int = (i * 4 + number * 5) % SIDES
		var out: float = 0.07 * ((i * 7 + number) % 3)
		list.append(block(Vector3(long * ((i + 0.5) / SIDES - 0.5), 0.0, 0.0), Vector3(long / SIDES - 0.06, high - 0.05 - 0.045 * n, thick - out), 0.0, Vector2.ZERO, 0.8 + 0.035 * n))
	for side: float in [-1.0, 1.0]:
		list.append(Column.new(Vector3(side * (long * 0.5 - 0.25), 0.0, 0.0), thick * 0.5 + 0.22, high - 0.02, number * 0.4 + side, Vector2.ZERO, 1.02))
	return list


# --- one map of Braize and no other (KitLand, P2-96) -----------------------------------

## A block on its foot, this wide, high and deep, turned (radians) and leaning.
static func block(foot: Vector3, size: Vector3, turned: float, lean: Vector2, tone: float) -> Column:
	return Column.new(foot, 1.0, size.y, turned, lean, tone).as_a(Shape.BLOCK, size.x * 0.5, size.z * 0.5)


## A pillar as the stones of its map are. Shafts only: it can come down (KitFallen).
static func pillar_of(rock: KitLand.Rock, foot: Vector3, radius: float, height: float, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	match rock:
		KitLand.Rock.HALVES:
			# Two that were one, and dark between them.
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var off := Vector3(side * radius * (0.56 if i == 0 else 0.48), 0.0, (i - 1) * radius * 0.56 if i > 0 else 0.0)
					if i > 0:
						off.z = radius * (0.5 if i == 1 else -0.5)
					list.append(Column.new(foot + off, radius * (0.42 if i == 0 else 0.36), height * [1.0, 0.82, 0.66][i] * (1.0 if side > 0.0 else 0.93),
							rng.randf() * TAU, Vector2(0.0, -side * 0.03), rng.randf_range(0.85, 1.08)))
		KitLand.Rock.RANKS, KitLand.Rock.STROKES:
			# Nine, side by side, and somebody could have put them there.
			for i in 9:
				var off := Vector3(i % 3 - 1, 0.0, i / 3 - 1) * radius * 0.52
				list.append(Column.new(foot + off, radius * 0.3, height * (1.0 - 0.05 * (i * 4 % 9)), 0.2 * (i % 2), Vector2.ZERO, rng.randf_range(0.86, 1.08)))
		KitLand.Rock.TERRACES, KitLand.Rock.STAIRS, KitLand.Rock.FINS:
			# One in another, each higher.
			for i in 4:
				list.append(Column.new(foot + Vector3(rng.randf_range(-0.05, 0.05), 0.0, rng.randf_range(-0.05, 0.05)) * radius, radius * [0.98, 0.84, 0.7, 0.56][i],
						height * [0.22, 0.46, 0.72, 1.0][i], 0.35 * i, Vector2.ZERO, rng.randf_range(0.86, 1.08)))
		KitLand.Rock.NEEDLES:
			for i in 6:
				var turned: float = TAU * i / 5.0 + foot.x
				var off: float = radius * 0.62 if i > 0 else 0.0
				list.append(Column.new(foot + Vector3(cos(turned), 0.0, sin(turned)) * off, radius * (0.32 if i > 0 else 0.62), height * [1.0, 0.86, 0.38, 0.7, 0.52, 0.94][i],
						rng.randf() * TAU, Vector2(-sin(turned), cos(turned)) * (0.05 if i > 0 else 0.0), rng.randf_range(0.85, 1.1)))
		KitLand.Rock.LINING:
			# Drums, one on another, and no two quite in line.
			for i in 5:
				var turned: float = foot.x + i * 2.4
				list.append(Column.new(foot + Vector3(cos(turned) * 0.09, height * (0.2 * i + 0.012), sin(turned) * 0.09) * Vector3(radius, 1.0, radius),
						radius * (0.97 - 0.09 * (i % 2)), height * 0.188, turned, Vector2.ZERO, rng.randf_range(0.82, 1.1)))
		KitLand.Rock.MILLS:
			# Flat round stones, a wide one and a narrow one in turn, nine of them.
			for i in 9:
				var turned: float = foot.x + i * 2.4
				var off: float = 0.05 * radius * (i % 3)
				list.append(Column.new(foot + Vector3(cos(turned) * off, height * i / 9.0, sin(turned) * off), radius * (0.98 if i % 2 == 0 else 0.66), height / 9.0 - 0.02,
						turned, Vector2.ZERO, rng.randf_range(0.8, 1.1)))
		_:
			return pillar(foot, radius, height, rng)
	return list


## High ground: columns as everywhere, or slabs on their edges, side by side. None is higher than its block.
static func ledge_of(rock: KitLand.Rock, middle: Vector3, size: Vector3, height: float, rng: RandomNumberGenerator) -> Array[Column]:
	if rock not in [KitLand.Rock.FINS, KitLand.Rock.TERRACES, KitLand.Rock.STAIRS, KitLand.Rock.STROKES, KitLand.Rock.LINING, KitLand.Rock.MILLS]:
		return ledge(middle, size, height, rng)
	var list: Array[Column] = []
	var along_x: bool = size.x >= size.z
	var long: float = maxf(size.x, size.z)
	var wide: float = {KitLand.Rock.FINS: 1.5, KitLand.Rock.STROKES: 1.1, KitLand.Rock.LINING: 5.2}.get(rock, 3.4)
	var count: int = maxi(2, roundi(long / wide))
	for i in count:
		var at: float = long * ((i + 0.5) / count - 0.5)
		var out: float = rng.randf_range(0.0, 0.16)
		var each := Vector3(long / count - 0.05, height - rng.randf_range(0.0, 0.22), minf(size.x, size.z) - out)
		var foot: Vector3 = middle + (Vector3(at, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, at))
		list.append(block(foot, each if along_x else Vector3(each.z, each.y, each.x), 0.0, Vector2.ZERO, rng.randf_range(0.8, 1.12)))
	return list


## Along the map's edge, from here to there; out points away from the map.
static func edge_of(rock: KitLand.Rock, from: Vector3, to: Vector3, out: Vector3, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	var long: float = from.distance_to(to)
	var along: Vector3 = (to - from).normalized()
	var facing: float = atan2(-along.z, along.x)
	var every: Callable = func(apart: float) -> int: return maxi(1, roundi(long / apart))
	match rock:
		KitLand.Rock.NEEDLES:
			# Splinters that bend in over him.
			for i in int(every.call(2.1)) + 1:
				var at: Vector3 = from.lerp(to, float(i) / int(every.call(2.1)))
				var turned: float = rng.randf() * TAU
				list.append(Column.new(at + out * rng.randf_range(1.1, 1.8), rng.randf_range(0.7, 1.15), rng.randf_range(1.4, 4.0), turned,
						_toward(-out, rng.randf_range(0.0, 0.2), turned), rng.randf_range(0.75, 1.0)).as_a(Shape.SPIKE))
				if i % 2 == 0:
					list.append(Column.new(at + out * rng.randf_range(4.2, 6.0), rng.randf_range(1.2, 2.0), 6.0 + pow(rng.randf(), 2.0) * 13.0, turned,
							_toward(-out, rng.randf_range(0.12, 0.3), turned), rng.randf_range(0.6, 0.85)).as_a(Shape.SPIKE))
		KitLand.Rock.FINS:
			# Slabs on their edges, with their narrow sides to him.
			for i in int(every.call(3.2)) + 1:
				var at: Vector3 = from.lerp(to, float(i) / int(every.call(3.2)))
				var tall: float = 2.2 + (i * 4 % 9) * 0.62
				list.append(block(at + out * (3.0 + rng.randf() * 0.5), Vector3(0.75, tall, 4.2), facing + rng.randf_range(-0.05, 0.05),
						_toward(along, rng.randf_range(-0.03, 0.06), facing), rng.randf_range(0.7, 0.95)))
				list.append(block(at + along * 1.6 + out * 1.7, Vector3(2.5, rng.randf_range(0.5, 1.2), 1.0), facing, Vector2.ZERO, rng.randf_range(0.75, 1.0)))
		KitLand.Rock.STUBS:
			# Broken off low, row behind row, so he sees far.
			for row in 5:
				var apart: float = 2.0 + row * 0.35
				for i in int(every.call(apart)) + 1:
					if (i * 7 + row * 3) % 11 == 0:
						continue
					var at: Vector3 = from.lerp(to, clampf((i + 0.5 * (row % 2)) / int(every.call(apart)), 0.0, 1.0))
					list.append(Column.new(at + out * (1.3 + row * 2.5), rng.randf_range(0.6, 0.85), maxf(0.35, 1.25 - row * 0.2) * rng.randf_range(0.7, 1.15), rng.randf() * TAU,
							Vector2.ZERO, rng.randf_range(0.72, 1.0)))
		KitLand.Rock.HALVES:
			# Every one of them is two now.
			for i in int(every.call(3.0)) + 1:
				var at: Vector3 = from.lerp(to, float(i) / int(every.call(3.0)))
				var turned: float = rng.randf() * TAU
				var tall: float = rng.randf_range(1.6, 3.2)
				for side: float in [0.0, PI]:
					var off := Vector3(cos(turned + side), 0.0, -sin(turned + side))
					list.append(Column.new(at + out * 1.9 + off * 0.24, 1.15, tall * rng.randf_range(0.72, 1.0), turned + side, _toward(off, rng.randf_range(0.02, 0.12), turned + side), rng.randf_range(0.75, 1.0)).as_a(Shape.HALF))
				if i % 2 == 1:
					tall = 4.0 + pow(rng.randf(), 1.5) * 8.0
					for side: float in [0.0, PI]:
						var off := Vector3(cos(turned + side), 0.0, -sin(turned + side))
						list.append(Column.new(at + out * 5.0 + off * 0.5, 1.9, tall * rng.randf_range(0.7, 1.0), turned + side, _toward(off, rng.randf_range(0.03, 0.14), turned + side), rng.randf_range(0.6, 0.85)).as_a(Shape.HALF))
		KitLand.Rock.TERRACES:
			# Up on every side, a step as high as he is and more.
			for row in 3:
				var count: int = every.call(6.4 + row * 1.3)
				for i in count:
					var at: Vector3 = from.lerp(to, (i + 0.5) / count)
					list.append(block(at + out * (2.4 + row * 3.3), Vector3(long / count + 0.1, [1.7, 4.1, 7.4][row] + rng.randf_range(-0.35, 0.35), 3.7), facing, Vector2.ZERO,
							rng.randf_range(0.72, 0.98) - row * 0.06))
		KitLand.Rock.STAIRS:
			# Steps that go up for nine and begin again.
			for i in int(every.call(2.7)) + 1:
				var at: Vector3 = from.lerp(to, float(i) / int(every.call(2.7)))
				var up: int = i % 9
				list.append(block(at + out * 2.3, Vector3(2.75, 0.8 + up * 0.72, 2.6), facing, Vector2.ZERO, rng.randf_range(0.74, 1.0)))
				list.append(block(at + out * 5.6, Vector3(2.8, 7.4 - up * 0.5, 3.6), facing, Vector2.ZERO, rng.randf_range(0.6, 0.82)))
		KitLand.Rock.RANKS:
			# Lined up. One of them is gone here and there.
			for row in 4:
				var count: int = every.call(2.5)
				for i in count + 1:
					if (i * 5 + row * 7) % 17 == 0:
						continue
					list.append(Column.new(from.lerp(to, float(i) / count) + out * (1.7 + row * 2.3), 0.52, 3.5 + 0.12 * (i * 4 % 9) + row * 0.7, facing,
							_toward(along, 0.05, facing), rng.randf_range(0.8, 1.0) - row * 0.06))
		KitLand.Rock.STROKES:
			# Nine and one across, nine and one across.
			var i: int = 0
			var gone: float = 0.6
			while gone < long:
				var n: int = i % 10
				i += 1
				var at: Vector3 = from + along * gone + out * 1.9
				if n == 9:
					var back: Vector3 = at - along * 11.6 + out * 0.6
					list.append(block(back + Vector3.UP * 0.4, Vector3(0.8, 11.4, 0.55), facing, _toward(along, 1.17, facing), rng.randf_range(0.85, 1.05)))
					gone += 2.2
					continue
				list.append(block(at, Vector3(0.78, 4.6 + 0.3 * (n * 4 % 9) * 0.6, 1.1), facing + rng.randf_range(-0.06, 0.06), _toward(along, rng.randf_range(-0.04, 0.04), facing), rng.randf_range(0.76, 1.0)))
				gone += 1.35
		KitLand.Rock.LINING:
			# Two rows of what it was lined with, laid as walls are. Some have fallen in, some are gone.
			var count: int = every.call(4.6)
			for row in 3:
				for i in count:
					var at: Vector3 = from.lerp(to, (i + (0.5 if row % 2 == 0 else 0.98)) / count)
					var n: int = i * 7 + row * 5
					if row > 0 and n % 9 in [1, 4, 5]:
						continue
					var tips: float = 0.16 if row == 2 and n % 9 == 7 else 0.0
					list.append(block(at + out * (2.3 + row * 0.5) + Vector3.UP * row * 1.62, Vector3(long / count - 0.1, 1.58, 2.6), facing + rng.randf_range(-0.03, 0.03),
							_toward(-out, tips, facing), rng.randf_range(0.76, 1.02)))
				# And behind them the ground that fell in on it.
				list.append(block(from.lerp(to, rng.randf()) + out * (6.4 + row * 2.2), Vector3(5.0, 2.0 + row, 4.4), rng.randf() * TAU, _toward(out, rng.randf_range(0.1, 0.4), 0.0), rng.randf_range(0.6, 0.8)))
		KitLand.Rock.MILLS:
			# In piles, and some have rolled off and stand on their edges.
			for i in int(every.call(4.4)) + 1:
				var at: Vector3 = from.lerp(to, float(i) / int(every.call(4.4)))
				var up: float = 0.0
				for k in 1 + (i * 4 % 9) / 2:
					var tall: float = rng.randf_range(0.7, 0.95)
					list.append(Column.new(at + out * (3.0 + rng.randf_range(-0.15, 0.15)) + along * rng.randf_range(-0.2, 0.2) + Vector3.UP * up, 2.05 - 0.1 * k, tall,
							rng.randf() * TAU, Vector2.ZERO, rng.randf_range(0.72, 1.0)))
					up += tall + 0.03
				if i % 3 == 1:
					# Its middle is where a pile's foot would be, and it stands a little out of the upright.
					var over: Vector3 = along if i % 2 == 0 else out
					list.append(Column.new(at + along * 2.2 + out * 6.2 + Vector3.UP * 2.7 - over * 0.45, 2.8, 0.95, facing,
							_toward(over, PI * 0.5 - rng.randf_range(0.05, 0.25), facing), rng.randf_range(0.62, 0.85)))
		_:
			return edge(from, to, out, rng)
	return list


## Far off on both sides, as the map's own stones are. A landmark stands behind it.
static func far_of(rock: KitLand.Rock, map: Rect2) -> Array[Column]:
	var list: Array[Column] = []
	if rock == KitLand.Rock.LINING:
		# That one goes all the way round (KitLand.landmark_round).
		return list
	var n: int = 0
	var z: float = map.end.y + 20.0
	while z > map.position.y - 46.0:
		for side: float in [-1.0, 1.0]:
			var k: int = n % 9
			n += 1
			var at := Vector3(side * (map.end.x + 19.0 + (k * 5 % 9) * 2.8), 0.0, z + side * 4.0)
			var tall: float = 13.0 + (k * 4 % 9) * 2.6
			var into := Vector3(-side, 0.0, 0.0)
			match rock:
				KitLand.Rock.NEEDLES:
					list.append(Column.new(at, 2.6 + k % 3 * 0.6, tall * 1.25, k, _toward(into, 0.14 + 0.02 * (k * 7 % 9), k), 0.66).as_a(Shape.SPIKE))
				KitLand.Rock.FINS:
					list.append(block(at, Vector3(12.0, tall, 1.8), 0.0, _toward(Vector3.FORWARD, (k * 7 % 9 - 4) * 0.012, 0.0), 0.66))
				KitLand.Rock.STUBS:
					if k % 3 == 0:
						list.append(Column.new(at + Vector3(side * 16.0, 0.0, 0.0), 5.0 + k % 4, 1.6 + (k * 4 % 9) * 0.3, k, Vector2.ZERO, 0.62))
				KitLand.Rock.HALVES:
					for half: float in [0.0, PI]:
						var turned: float = k * 0.9 + half
						var off := Vector3(cos(turned), 0.0, -sin(turned))
						list.append(Column.new(at + off * 0.9, 3.0 + k % 3, tall * (1.0 if half == 0.0 else 0.86), turned, _toward(off, 0.07, turned), 0.66).as_a(Shape.HALF))
				KitLand.Rock.TERRACES:
					for row in 3:
						list.append(block(Vector3(side * (map.end.x + 18.0 + row * 9.0), 0.0, z), Vector3(9.6, 11.0 + row * 5.4 + (k * 4 % 9) * 0.18, 11.4), 0.0, Vector2.ZERO, 0.7 - row * 0.06))
				KitLand.Rock.STAIRS:
					list.append(block(Vector3(side * (map.end.x + 20.0), 0.0, z), Vector3(11.0, 5.0 + (n / 2 % 9) * 3.1, 11.4), 0.0, Vector2.ZERO, 0.66))
				KitLand.Rock.RANKS:
					for i in 3:
						list.append(Column.new(Vector3(side * (map.end.x + 15.0 + i * 5.0), 0.0, z - i * 0.4), 1.15, 9.5 + i * 1.6, 0.0, _toward(Vector3.FORWARD, 0.04, 0.0), 0.7 - i * 0.05))
				KitLand.Rock.MILLS:
					# Piles as high as towers, no two of their stones quite over each other.
					if k % 2 == 0:
						for i in 5:
							list.append(Column.new(at + Vector3(sin(k + i * 2.4) * 0.8, i * tall * 0.2, cos(k + i * 2.4) * 0.8), (6.4 - i * 0.5) * (1.0 if i % 2 == 0 else 0.84), tall * 0.19, i * 0.7, Vector2.ZERO, 0.7 - 0.02 * i))
				KitLand.Rock.STROKES:
					list.append(block(Vector3(side * (map.end.x + 18.0), 0.0, z), Vector3(3.0, tall * 1.1, 1.9), 0.0, _toward(Vector3.FORWARD, (k * 7 % 9 - 4) * 0.012, 0.0), 0.66))
				_:
					list.append(Column.new(at, 3.0 + k % 3, tall, k, Vector2((k * 7 % 9 - 4) * 0.022, (k * 4 % 9 - 4) * 0.022), 0.7))
		z -= 11.0
	return list


## So much of a lean (radians) toward there, as Column wants it for one that is turned so far.
## What has come off this rock and lies on the ground here (P2-175): a few pieces of it, the
## biggest in the middle, none as high as his knee.
static func loose_of(rock: KitLand.Rock, middle: Vector3, size: float, rng: RandomNumberGenerator) -> Array[Column]:
	var list: Array[Column] = []
	var turned: float = rng.randf() * TAU
	for i in rng.randi_range(2, 5):
		var near: float = 1.0 if i == 0 else rng.randf_range(0.35, 0.75)
		var off := Vector3(cos(turned + i * 2.2), 0.0, sin(turned + i * 2.2)) * (0.0 if i == 0 else rng.randf_range(0.45, 1.3)) * size
		var at: Vector3 = middle + off + Vector3.DOWN * 0.04
		# Broken not so long ago: lighter than what it came off.
		var tone: float = rng.randf_range(1.2, 1.75)
		var way: float = rng.randf() * TAU
		# Somewhat out of true, every one of them.
		var lean := Vector2(rng.randf_range(-0.22, 0.22), rng.randf_range(-0.22, 0.22))
		match rock:
			KitLand.Rock.NEEDLES, KitLand.Rock.STROKES:
				# Points broken off, lying down.
				list.append(Column.new(at, size * 0.16 * near, size * 1.5 * near, way, _toward(Vector3(cos(way), 0.0, sin(way)), 1.42, way), tone).as_a(Shape.SPIKE))
			KitLand.Rock.FINS:
				list.append(Column.new(at, size * 0.5 * near, size * 0.42 * near, turned + 0.3 * lean.x, lean, tone).as_a(Shape.BLOCK, 0.2, 1.0))
			KitLand.Rock.TERRACES, KitLand.Rock.STAIRS, KitLand.Rock.RANKS:
				# Flat pieces, one on another.
				list.append(Column.new(at, size * 0.48 * near, size * 0.16 * near, way, lean * 0.6, tone).as_a(Shape.BLOCK, 1.0, 0.7))
			KitLand.Rock.HALVES:
				list.append(Column.new(at, size * 0.42 * near, size * 0.4 * near, way, lean, tone).as_a(Shape.HALF))
			KitLand.Rock.MILLS, KitLand.Rock.LINING:
				list.append(Column.new(at, size * 0.45 * near, size * 0.2 * near, way, lean * 0.7, tone))
			_:
				list.append(Column.new(at, size * 0.3 * near, size * rng.randf_range(0.3, 0.6) * near, way, lean, tone))
	return list


static func _toward(way: Vector3, lean: float, turned: float) -> Vector2:
	var own: Vector3 = way.rotated(Vector3.UP, -turned)
	return Vector2(own.z, -own.x) * lean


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
