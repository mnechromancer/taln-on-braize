class_name EnvDressing
extends Node3D
## Puts the pixel render's environment materials (braize_flat.gdshader, P3-02)
## on imported art (P3-03). A .glb arrives with flat palette materials named
## by role (Env_GroundBase, Env_WellGlow); on ready, every mesh under this node
## has each surface whose material is named in `materials` overridden with the
## mapped one. Names not in the map (Breaker_Seam, which the BreakerSite
## recolours) are left alone. The builder fills the map.

@export var materials: Dictionary[StringName, Material] = {}


func _ready() -> void:
	apply(self)


func apply(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source: Material = mesh_instance.mesh.surface_get_material(i)
			if source != null and materials.has(StringName(source.resource_name)):
				mesh_instance.set_surface_override_material(i, materials[StringName(source.resource_name)])
