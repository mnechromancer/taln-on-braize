class_name MendStone
extends SurgeBehavior
## Mend Stone, an Earthshaper Surge (Stoneward, Cohesion; P2-19 placeholder):
## every standing structure regains hp Health (up to its max) and stands
## seconds longer. Refused, spending nothing, when nothing stands.
## Overcharge scales both.
##
## level_params keys: hp, seconds (s).

signal mended(count: int)

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time


func is_ready() -> bool:
	var structures: Structures = taln.loadout.structures
	return super.is_ready() and structures != null and not structures.standing().is_empty()


func _fire(_origin: Vector3, _direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	var structures: Structures = taln.loadout.structures
	if structures == null:
		return 0
	var p: Dictionary = params()
	var standing: Array[Structure] = structures.standing()
	for structure: Structure in standing:
		if structure.max_hp > 0.0:
			structure.hp = minf(structure.hp + p.hp * magnitude, structure.max_hp)
		structure.lifetime_left += p.seconds * magnitude
		_flash.show_at(structure.global_position, 1.0)
	mended.emit(standing.size())
	return 0
