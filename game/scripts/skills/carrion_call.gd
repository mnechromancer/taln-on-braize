class_name CarrionCall
extends SurgeBehavior
## Carrion Call, a Plaguebringer Surge (Ashynite, through Toa'uma; P2-19
## placeholder): a bare lure stone at the placement point. The swarm within
## pull_radius clumps on it instead of hunting Taln until it goes; it can't
## be broken. Overcharge lengthens its life. At most max at once.
##
## level_params keys: distance (m), pull_radius (m), body_radius (m), lifetime (s), max.

signal called(stone: LureStone)

@export var flash_color: Color = Color("#7FE3D6")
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
	var stone := LureStone.new()
	stone.pull_radius = p.pull_radius
	stone.body_radius = p.body_radius
	stone.lifetime_left = p.lifetime * magnitude
	var at: Vector3 = placement_point(origin, direction, p.distance)
	structures.add(stone, at, int(p.max))
	_flash.show_at(at, p.pull_radius)
	called.emit(stone)
	return 0
