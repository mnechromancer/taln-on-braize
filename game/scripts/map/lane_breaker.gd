class_name LaneBreaker
extends Node3D
## The breaker on the lane map as a thing that stands there (spec v1.50 #4):
## the Shelf's model behind the ring Taln holds. Before it there was only the
## ring and a thin beacon. It leans further with each third of its hold gone,
## shakes as one goes, and at the end tips over and goes into the ground.
## Presentation only: no collision, and the hold is the map's.

const MODEL: PackedScene = preload("res://art/models/shelf_breaker.glb")
const BODY_ROLE := &"ground_mid"
## The Shelf's breaker at this size fits between the ring and the lane's end,
## its middle this far behind the ring's.
const SIZE := 0.55
const BEHIND := 6.6
## Each third of the hold gone tips it this much further back (radians), and
## the fall this much more.
const LEAN := 0.07
const FALL_LEAN := 0.5
## How far it shakes from side to side (m), and how fast.
const SHAKE := 0.22
const SHAKE_RATE := 34.0

var site: BreakerSite
## Thirds of its hold gone.
var thirds: int = 0

var _body: Node3D
var _lean: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	# Posed every frame while it moves, so the engine's own smoothing would only smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body = MODEL.instantiate()
	_body.name = "Body"
	_body.scale = Vector3.ONE * SIZE
	_body.position.z = -BEHIND
	add_child(_body)
	var skin: StandardMaterial3D = SetupSpot.bright(BODY_ROLE)
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in piece.mesh.get_surface_count():
			var source: Material = piece.mesh.surface_get_material(i)
			var seam: bool = source != null and StringName(source.resource_name) == BreakerSite.SEAM_MATERIAL
			piece.set_surface_override_material(i, site.state_material() if seam else skin)


func _process(delta: float) -> void:
	_time += delta


## A new cycle: it stands whole.
func reset() -> void:
	thirds = 0
	_lean = 0.0
	pose(0.0, 0.0, 0.0)


## Shaken by strength (0 to 1), and gone by a share (0 to 1) of depth meters.
func pose(strength: float, gone: float, depth: float) -> void:
	_lean = lerpf(_lean, thirds * LEAN, 0.2)
	_body.position = Vector3(sin(_time * SHAKE_RATE) * SHAKE * strength, -depth * gone, -BEHIND)
	_body.rotation.x = -_lean - FALL_LEAN * gone
	visible = gone < 1.0


## How far it has gone into the ground (m).
func sunk() -> float:
	return -_body.position.y
