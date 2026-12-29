class_name KitWell
extends Node3D
## The Well on the four-kit run (P2-41): what they go for. It shows how much of
## it is left; the run keeps the count. On Roshar a town stands there instead.

@export var run: KitRun
@export var radius: float = 5.0

var _water: MeshInstance3D
var _water_material: ShaderMaterial
var _light: OmniLight3D
## The whole pool as one light, facing up (Godot's AreaLight3D).
var _pool: AreaLight3D
var _flash: float = 0.0
## The houses, where the map has them (KitMapLayout.goal).
var town: KitTown


func _ready() -> void:
	if run.layout.goal != KitMapLayout.Goal.WELL:
		set_process(false)
		if run.layout.goal == KitMapLayout.Goal.TOWN:
			town = KitTown.new(run)
			add_child(town)
		return
	var honor: Color = KitLook.PALETTE.color(&"honor")
	var stone: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"ground_mid"), honor, 0.9)
	_water_material = ShaderMaterial.new()
	_water_material.shader = preload("res://shaders/kit_pool.gdshader")
	_water_material.set_shader_parameter("color", honor)
	_water_material.set_shader_parameter("theirs", KitLook.foe_light())
	_water_material.set_shader_parameter("wide", radius * 0.72)
	_water = KitLook.part(KitLook.post(radius * 0.72, radius * 0.72, 0.12, 24), _water_material, Vector3.UP * 0.1)
	add_child(_water)
	for i in 9:
		var angle: float = TAU * i / 9.0
		var tall: float = 0.9 + 0.5 * float(i % 3)
		add_child(KitLook.part(KitLook.box(Vector3(1.1, tall, 0.7)), stone,
				Vector3(sin(angle), 0.0, cos(angle)) * radius * 0.86 + Vector3.UP * tall * 0.5, Vector3(0.0, angle, 0.0)))
	_light = OmniLight3D.new()
	_light.light_color = honor
	_light.omni_range = 24.0
	_light.position.y = 3.0
	add_child(_light)
	_pool = AreaLight3D.new()
	_pool.light_color = honor
	_pool.area_size = Vector2.ONE * radius * 1.3
	_pool.area_range = 26.0
	_pool.area_normalize_energy = false
	_pool.rotation.x = PI / 2.0
	_pool.position.y = 0.2
	_pool.visible = false
	add_child(_pool)
	run.well_hit.connect(func(_amount: float) -> void: _flash = 1.0)


## The pool lights what stands round it from below, or the lamp over it does.
func show_pool(on: bool) -> void:
	if _pool:
		_pool.visible = on


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.5)
	var share: float = run.well_health / maxf(run.tuning.well_health, 1.0)
	_light.light_energy = (0.4 + 1.6 * share) * (0.3 if _pool.visible else 1.0)
	_pool.light_energy = 0.2 + 0.8 * share
	_water_material.set_shader_parameter("full", share)
	_water_material.set_shader_parameter("struck", _flash)
