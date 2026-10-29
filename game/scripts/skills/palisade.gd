class_name Palisade
extends SurgeBehavior
## Palisade, an Earthshaper Surge (Stoneward, Cohesion; P2-19 placeholder):
## three short stone walls on an arc around Taln through the placement point
## (the cursor, pulled in to distance), each across its own line from Taln,
## standing for the duration (Overcharge lengthens it). Its walls are their
## own kind with their own max, apart from Bulwark's.
##
## level_params keys: width, height, thickness (m), distance (m), arc_deg,
## duration (s), max (walls).

signal raised(walls: Array[StoneWall])

const KIND := &"palisade"
const WALLS := 3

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
	var center: Vector3 = placement_point(origin, direction, p.distance)
	var to: Vector3 = Vector3(center.x - origin.x, 0.0, center.z - origin.z)
	var reach: float = maxf(to.length(), 1.0)
	var along: Vector3 = to.normalized() if not to.is_zero_approx() else direction
	var raised_walls: Array[StoneWall] = []
	for k in WALLS:
		var angle: float = deg_to_rad(p.arc_deg) * (float(k) / (WALLS - 1) - 0.5)
		var dir: Vector3 = along.rotated(Vector3.UP, angle)
		var wall := StoneWall.new()
		wall.kind = KIND
		wall.size = Vector3(p.width, p.height, p.thickness)
		wall.yaw = atan2(dir.x, dir.z)
		wall.lifetime_left = p.duration * magnitude
		var at: Vector3 = origin + dir * reach
		at.y = structures.ground.get_surface_height_at(at.x, at.z)
		structures.add(wall, at, int(p.max))
		raised_walls.append(wall)
	_flash.show_at(center, reach * 0.5)
	raised.emit(raised_walls)
	return 0
