class_name KitLandmark
extends Node3D
## What stands far behind a map of Braize (P2-96, spec v2.10): something it was
## once, and nobody can say what (art/blender/kit_lands). It has nine lights.
## For every run he Holds there one of them goes out, and one comes back when
## the Well closes (MetaState.lights_out): how the place stands, without a word.
## Presentation only. KitPlace makes it from the map's KitLand.

const LIGHTS := 9
const MODEL: PackedScene = preload("res://art/models/kit_lands.glb")
const TUNING: KitLandmarkTuning = preload("res://data/tuning/kits/kit_landmark_tuning.tres")
const LIGHT := &"Land_Light"

## How many of its lights are out.
var out: int = 0

## A light's own materials, stone and light, from the first to go to the last.
var _parts: Array[Array] = []
## Where each of those is (its light's middle, in the landmark's own frame), and whether it goes round the map.
var _places: Array[Vector3] = []
var _round: bool = false
var _clock: float = 0.0
## Which one is on its way out (or back, below 0), and how long ago it began.
var _going: int = -1
var _back: bool = false


func _init(land: KitLand, map: Rect2) -> void:
	name = "Landmark"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = Vector3(map.get_center().x + land.landmark_at.x, 0.0, map.position.y - land.landmark_at.y)
	rotation.y = deg_to_rad(land.landmark_turn)
	scale = Vector3.ONE * land.landmark_size
	_round = land.landmark_round
	var from: Node = MODEL.instantiate()
	_add(from.find_child(land.landmark, true, false) as MeshInstance3D)
	for i in LIGHTS:
		# They don't go in a row: the place counts wrong.
		var which: int = i * 4 % LIGHTS + 1
		var part := from.find_child("%s_%d" % [land.landmark, which], true, false) as MeshInstance3D
		_parts.append(_add(part))
		_places.append(part.mesh.get_aabb().get_center())
	from.free()
	show_out(0)


func _add(part: MeshInstance3D) -> Array[ShaderMaterial]:
	var made: Array[ShaderMaterial] = []
	var mine := MeshInstance3D.new()
	mine.name = part.name
	mine.mesh = part.mesh
	mine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in part.mesh.get_surface_count():
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/kit_land.gdshader")
		material.set_shader_parameter("stone", KitLook.PALETTE.color(&"ground_mid"))
		material.set_shader_parameter("edge", KitLook.PALETTE.color(&"bone"))
		material.set_shader_parameter("seep", KitLook.PALETTE.color(&"well_glow"))
		material.set_shader_parameter("is_light", part.mesh.surface_get_material(i).resource_name == LIGHT)
		material.set_shader_parameter("foot", TUNING.foot)
		material.set_shader_parameter("air", TUNING.air)
		material.set_shader_parameter("shines", TUNING.shines)
		material.set_shader_parameter("falls", TUNING.falls)
		mine.set_surface_override_material(i, material)
		made.append(material)
	add_child(mine)
	return made


## So many of its lights are out, at once.
func show_out(many: int) -> void:
	out = clampi(many, 0, LIGHTS)
	_going = -1
	for i in LIGHTS:
		_light(i, 0.0 if i < out else 1.0, 0.0)
	set_process(false)


## One more goes out, or the last one that did comes back: false where there is none to.
func turn_one(back: bool) -> bool:
	if (out == 0) if back else (out == LIGHTS):
		return false
	show_out(out)
	_back = back
	_going = out - 1 if back else out
	out += -1 if back else 1
	_clock = 0.0
	set_process(true)
	return true


## Whether it is in this camera's view, so near its middle. 1 is right there.
func is_seen_by(camera: Camera3D, near: float) -> bool:
	var to: Vector3 = looks_at() - camera.global_position
	return to.normalized().dot(-camera.global_basis.z) >= near


## Whether it stands round him on all sides.
func is_round() -> bool:
	return _round


## The place on it that is looked at. One that goes round the map has as many as
## it has lights, from the first to go to the last; the first is up the map.
func looks_at(which: int = 0) -> Vector3:
	var high: Vector3 = Vector3.UP * TUNING.look_at_height * scale.y
	return global_transform * Vector3(_places[which].x, 0.0, _places[which].z) + high if _round else global_position + high


## Which one is on its way now, or -1.
func turning() -> int:
	return _going


func _process(delta: float) -> void:
	_clock += KitClock.real_delta(delta)
	var share: float = clampf((_clock - TUNING.waits) / TUNING.takes, 0.0, 1.0)
	# It flares, then it is gone. One that comes back just comes.
	var flares: float = 0.0 if _back else sin(PI * minf(share * 2.5, 1.0)) * TUNING.flare
	_light(_going, smoothstep(0.0, 1.0, share) if _back else 1.0 - smoothstep(0.35, 0.8, share), flares)
	if share >= 1.0:
		show_out(out)


func _light(which: int, lit: float, flares: float) -> void:
	for material: ShaderMaterial in _parts[which]:
		material.set_shader_parameter("lit", lit)
		material.set_shader_parameter("flare", flares)
