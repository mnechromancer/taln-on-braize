class_name TalnModel
extends MeshInstance3D
## Taln's model drawn the pixel way (P3-04). Taln is a light source (Art
## Direction, Lighting): his own light sits inside him, so it never falls on
## his armour, and the imported flat materials would leave him near black.
## Each surface is redrawn with taln_body.gdshader, which like the ground
## shows an unlit base colour and adds stepped, dithered light on top: his
## base is his own palette colour at self_light, so he is always the brightest
## thing around him; glowing surfaces (the vessel's seep) show their full
## colour. The same shader carries Agony's ember, set per instance by
## AgonyBody; the gem is ToaumaGem's.

const SHADER: Shader = preload("res://shaders/taln_body.gdshader")

## His unlit value, as a share of each plate's palette colour.
@export_range(0.0, 1.0, 0.01) var self_light: float = 0.0


func _ready() -> void:
	for i in mesh.get_surface_count():
		var source: StandardMaterial3D = mesh.surface_get_material(i) as StandardMaterial3D
		if source == null:
			continue
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.resource_name = source.resource_name
		var color: Color = source.albedo_color
		material.set_shader_parameter(&"albedo", color)
		material.set_shader_parameter(&"base", color if source.emission_enabled else color * self_light)
		set_surface_override_material(i, material)
