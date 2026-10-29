class_name Skyfall
extends SurgeBehavior
## Skyfall, a Meteor Surge (Stoneward, Tension; P2-19 placeholder): the
## ground throws Taln straight up, apex meters (Overcharge and Long Arc go
## higher), drifting a little along the aim. He comes down at the speed the
## height gives him, which is what Impact and Aftershock want. From the
## ground only.
##
## level_params keys: apex (m), drift (m/s).

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func is_ready() -> bool:
	return super.is_ready() and taln.is_on_floor() and not taln.airborne


## The throw for this level along direction, at magnitude.
func launch_velocity(direction: Vector3, magnitude: float) -> Vector3:
	var p: Dictionary = params()
	var apex: float = p.apex * magnitude * taln.loadout.launch_mult
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	return flat * p.drift + Vector3.UP * sqrt(2.0 * taln.tuning.gravity * apex)


func _fire(origin: Vector3, direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	if taln.airborne:
		return 0
	taln.launch(launch_velocity(direction, magnitude))
	_flash.show_at(origin, 1.0)
	return 0
