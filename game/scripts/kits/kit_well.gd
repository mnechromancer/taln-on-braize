class_name KitWell
extends Node3D
## The Well on the four-kit run (P2-41): what they go for. It shows how much of
## it is left; the run keeps the count.

@export var run: KitRun
@export var radius: float = 5.0

var _water: MeshInstance3D
var _water_material: StandardMaterial3D
var _light: OmniLight3D
var _flash: float = 0.0


func _ready() -> void:
	var honor: Color = KitLook.PALETTE.color(&"honor")
	var stone: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"ground_mid"), honor, 0.9)
	_water_material = KitLook.bright(honor, 0.85)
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
	run.well_hit.connect(func(_amount: float) -> void: _flash = 1.0)


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.5)
	var share: float = run.well_health / maxf(run.tuning.well_health, 1.0)
	_light.light_energy = 0.4 + 1.6 * share
	_water_material.albedo_color = KitLook.PALETTE.color(&"honor").lerp(KitLook.PALETTE.color(&"threat"), _flash)
	_water_material.albedo_color.a = 0.25 + 0.6 * share
