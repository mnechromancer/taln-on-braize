class_name SpringStone
extends SurgeBehavior
## Spring Stone, a Meteor Surge (Stoneward, Cohesion; P2-19 placeholder):
## raises a temporary launch pad distance meters along the aim (at the
## cursor, if there is one), aimed to throw whoever steps on it throw meters
## farther along the aim on an arc apex high. It stands for its lifetime
## (Overcharge lengthens it); at most max at once.
##
## level_params keys: distance (m), throw (m), apex (m), lifetime (s), max.

signal raised(pad: TempLaunchPad)

@export var launch_tuning: LaunchTuning
@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func _aim_range() -> float:
	return params().distance


func _fire(origin: Vector3, direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	var structures: Structures = taln.loadout.structures
	if structures == null:
		return 0
	var p: Dictionary = params()
	var at: Vector3 = placement_point(origin, direction, p.distance)
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	var target: Vector3 = at + flat * p.throw
	target.y = structures.ground.get_surface_height_at(target.x, target.z)
	var pad := TempLaunchPad.new()
	pad.tuning = launch_tuning
	pad.target = target
	pad.apex = p.apex
	pad.lifetime_left = p.lifetime * magnitude
	structures.add(pad, at, int(p.max))
	_flash.show_at(at, launch_tuning.pad_radius)
	raised.emit(pad)
	return 0
