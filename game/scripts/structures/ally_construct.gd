class_name AllyConstruct
extends Structure
## A stone construct the Well sends down a lane (P2-33, spec v1.23): Taln's
## side of the wave. It walks its waypoints to the lane's breaker; with an
## enemy inside engage_radius it closes and strikes toward it every interval:
## a cone strike_angle wide and strike_radius long. A lure with Health: the swarm near it
## attacks it. It never times out. Graybox: a box in the Well's colour.

const KIND := &"ally"
const PALETTE: Palette = preload("res://data/art/palette.tres")
const HEIGHT := 1.1
const WIDTH := 0.6
## How close it stands to what it strikes, as a share of its strike radius.
const STAND_OFF := 0.7

var damage: float = 0.0
var interval: float = 1.0
var strike_radius: float = 0.0
var strike_angle: float = 0.0
var engage_radius: float = 0.0
var speed: float = 0.0
## Where it walks, in order; it holds at the last.
var waypoints: Array[Vector3] = []
## The lane it was sent down.
var lane: Region
## Its place in the line, across the lane (m).
var across: float = 0.0
## Its rank, 0 the front one.
var rank: int = 0
var stop_distance: float = 0.5

var _cooldown: float = 0.0
var _next: int = 0


func _init() -> void:
	kind = KIND
	lure_group = GROUP_CONSTRUCT
	counted = false
	lifetime_left = INF


func _ready() -> void:
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(WIDTH, HEIGHT, WIDTH)
	body.mesh = mesh
	body.position.y = HEIGHT * 0.5
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = PALETTE.color(&"honor")
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)


## Whether it has reached its last waypoint.
func arrived() -> bool:
	return _next >= waypoints.size()


## New orders: it walks points from the first.
func march(points: Array[Vector3]) -> void:
	waypoints = points
	_next = 0


func _act(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var foe: Vector3 = swarm.find_nearest(global_position, engage_radius) if swarm else Vector3.INF
	if foe != Vector3.INF:
		var gap: float = Vector2(foe.x - global_position.x, foe.z - global_position.z).length()
		if gap > strike_radius * STAND_OFF:
			_walk_to(foe, delta)
		if gap <= strike_radius and _cooldown <= 0.0:
			# A blow at the one it faces, not a ring: a crowd can swamp it.
			var toward := Vector3(foe.x - global_position.x, 0.0, foe.z - global_position.z).normalized()
			striking.emit()
			var hits: int = swarm.apply_damage_in_cone(global_position, toward, strike_angle, strike_radius, damage,
					Damage.Type.KINETIC)
			_cooldown = interval
			struck.emit(hits, damage * hits)
		return
	if risen and risen.is_walking():
		_meet_risen(delta)
		return
	while _next < waypoints.size() \
			and Vector2(waypoints[_next].x - global_position.x, waypoints[_next].z - global_position.z).length() <= stop_distance:
		_next += 1
	if _next < waypoints.size():
		_walk_to(waypoints[_next], delta)


## With no swarm near, a breaker that walks is what it goes for (spec v1.45).
func _meet_risen(delta: float) -> void:
	if not risen.is_reached(global_position, strike_radius):
		_walk_to(risen.stand_for(across), delta)
	elif _cooldown <= 0.0:
		_cooldown = interval
		risen.strike(damage * risen.tuning.risen_ally_share, RisenBreaker.BY_CONSTRUCT)


func _walk_to(point: Vector3, delta: float) -> void:
	var to := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if to.length() < 0.01:
		return
	var next: Vector3 = global_position + to.normalized() * minf(speed * delta, to.length())
	if ground and ground.is_blocked_at(next.x, next.z):
		return
	if ground:
		next.y = ground.get_surface_height_at(next.x, next.z)
	global_position = next
	rotation.y = atan2(-to.x, -to.z)
