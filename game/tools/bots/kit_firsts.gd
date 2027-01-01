class_name KitFirsts
extends Node
## Which shader is seen for the first time in the middle of a four-kit run (P2-185), on what
## kind of mesh: a graphics card gets each of those ready as it is first drawn, and the
## picture stands still for it. Whatever it prints belongs into KitWarm.MARKS. It looks at
## the run from outside and changes nothing. What was there in an earlier run counts as
## seen, as it does for a player.

const EVERY := 6
## What is there by now belongs to the beginning.
const BEGINS := 0.5

static var _seen: Dictionary[String, bool] = {}

var run: KitRun
var late: Array[String] = []
var _ticks: int = 0


func set_up(of: KitRun) -> void:
	run = of


func _physics_process(_delta: float) -> void:
	_ticks += 1
	if _ticks % EVERY != 1:
		return
	var at: float = Cycle.director().play_time
	for node: Node in run.find_children("*", "GeometryInstance3D", true, false):
		for look in _looks(node as GeometryInstance3D):
			if _seen.has(look):
				continue
			_seen[look] = true
			if at > BEGINS and _ticks > 1:
				late.append("%.0f s %s (%s in %s)" % [at, look, node.name, node.get_parent().name])


## "shader format" of each surface.
static func _looks(node: GeometryInstance3D) -> Array[String]:
	var out: Array[String] = []
	var mesh: Mesh = null
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	elif node is CPUParticles3D:
		mesh = (node as CPUParticles3D).mesh
	if mesh == null:
		return out
	for i in mesh.get_surface_count():
		var look: Material = node.material_override
		if look == null and node is MeshInstance3D:
			look = (node as MeshInstance3D).get_active_material(i)
		if look == null:
			look = mesh.surface_get_material(i)
		if look is ShaderMaterial and (look as ShaderMaterial).shader:
			var format: int = (mesh as ArrayMesh).surface_get_format(i) & 0xFFFFF if mesh is ArrayMesh else -1
			out.append("%s %d" % [(look as ShaderMaterial).shader.resource_path.get_file(), format])
	return out


func line() -> String:
	return "      seen first in the middle of it: %s" % ("nothing" if late.is_empty() else ", ".join(late))
