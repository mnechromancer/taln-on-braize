class_name FigureModel
extends RefCounted
## A figure read out of an imported model, the way FigurePictures wants it
## (P2-44): triangles facing -Z, each with an ink and a body part. The build
## scripts (art/blender/common/figures.py) say in a model's extras where its
## joints are and which way it faces, in vertex alpha which part a face belongs
## to, and in vertex red, green and blue which of Taln's marks it is.

## What an ink is to the light, as kit_card.gdshader reads it.
enum Kind { PLAIN, JOINT, SCAR, CRACK, HALF_LIT, LIT }

const PARTS := 15.0
const HALF_LIT_BELOW := 0.45

var corners := PackedVector3Array()
var inks := PackedByteArray()
var parts := PackedByteArray()
var joints := PackedFloat32Array()
## The highest number among its inks.
var last_ink: int = 0

var _worn: Callable
var _tints: Dictionary[String, Color] = {}


## worn: what a material of the model shows as here, from its color and how much it shines by itself.
## tints: colors for materials of these names, whatever the rest is worn as.
static func read(scene: PackedScene, nodes: PackedStringArray, pictures: FigurePictures, worn: Callable = Callable(),
		tints: Dictionary[String, Color] = {}) -> FigureModel:
	var out := FigureModel.new()
	out._worn = worn
	out._tints = tints
	var root: Node = scene.instantiate()
	var front: float = -1.0
	for called: String in nodes:
		var node: MeshInstance3D = root.get_node(called)
		var extras: Dictionary = node.get_meta("extras", {})
		if out.joints.is_empty():
			out.joints = PackedFloat32Array(extras["joints"] as Array)
			front = extras["front"]
		for i in node.mesh.get_surface_count():
			out._take(node.mesh.surface_get_arrays(i), node.mesh.surface_get_material(i) as BaseMaterial3D, node.position, front > 0.0, pictures)
	root.free()
	return out


func hip() -> float:
	return joints[0]


func _take(arrays: Array, material: BaseMaterial3D, at: Vector3, turned: bool, pictures: FigurePictures) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var own: float = 0.0
	if material.emission_enabled:
		var light: Color = material.emission.srgb_to_linear()
		own = maxf(light.r, maxf(light.g, light.b)) * material.emission_energy_multiplier
	var shows: Color = material.albedo_color
	if _tints.has(material.resource_name):
		shows = _tints[material.resource_name]
	elif _worn.is_valid():
		shows = _worn.call(material.albedo_color, own)
	var numbers: Dictionary[int, int] = {}
	var way := Vector3(-1.0, 1.0, -1.0) if turned else Vector3.ONE
	for i in range(0, order.size(), 3):
		# Godot winds triangles the other way round; which side is out is worked out from the eye.
		for k in 3:
			corners.append((points[order[i + k]] + at) * way)
		var color: Color = colors[order[i]]
		var kind: int = _kind(own, color)
		if not numbers.has(kind):
			numbers[kind] = pictures.add_ink(shows, kind, kind >= Kind.HALF_LIT)
			last_ink = maxi(last_ink, numbers[kind])
		inks.append(numbers[kind])
		parts.append(roundi(PARTS - color.a * PARTS))


static func _kind(own: float, mask: Color) -> int:
	if own > 0.0:
		return Kind.HALF_LIT if own < HALF_LIT_BELOW else Kind.LIT
	if mask.r > 0.5 and mask.g > 0.5:
		return Kind.PLAIN
	return Kind.JOINT if mask.r > 0.5 else Kind.SCAR if mask.g > 0.5 else Kind.CRACK if mask.b > 0.5 else Kind.PLAIN
