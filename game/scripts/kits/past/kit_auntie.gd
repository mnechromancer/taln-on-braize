class_name KitAuntie
extends Node3D
## Auntie (P2-62): six legs, a back of flat stones with grass between them, and
## on it a floor of planks with everything they own. Her parts come from
## art/blender/auntie, each with its origin at its joint, and are posed here.
## One can stand on her. Where she goes is KitWalk's.

const BODY: PackedScene = preload("res://art/models/auntie.glb")
## Three legs swing while three stand: a front and a back one with the middle one across.
const FIRST: Array[StringName] = [&"L1", &"R2", &"L3"]
const LEGS: Array[StringName] = [&"L1", &"R1", &"L2", &"R2", &"L3", &"R3"]
## Metres she goes on each step of three legs.
const STRIDE := 1.9
const TURN := 0.8
## Half of what one can stand on: her back with the floor on it.
const DECK := Vector3(4.4, 4.7, 8.4)
## How near her middle somebody behind her is hidden by her.
const WIDE := 4.4

var parts: Dictionary[StringName, MeshInstance3D] = {}
var rest: Dictionary[StringName, Vector3] = {}
var figures: KitFigures
var riders: KitPeople

var _looks: Array[ShaderMaterial] = []
var _body: AnimatableBody3D
var _walked: float = 0.0
var _pace: float = 0.0
var _shy: float = 0.0
var _shies: bool = false
var _calls: float = 0.0
var _clock: float = 0.0
var _placed: bool = false


func _init(of: KitFigures = null) -> void:
	name = "KitAuntie"
	figures = of


func _ready() -> void:
	var model: Node3D = BODY.instantiate()
	add_child(model)
	# She is made looking toward +Z, and goes toward -Z.
	model.rotation.y = PI
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parts[part.name] = part
		rest[part.name] = part.position
		for i in part.mesh.get_surface_count():
			var own := part.mesh.surface_get_material(i) as BaseMaterial3D
			var look: ShaderMaterial = KitLook.stone(own.albedo_color, own.albedo_color.lightened(0.12))
			look.set_shader_parameter("shaded", false)
			look.set_shader_parameter("eye_room", KitLook.sides.eye_room)
			look.set_shader_parameter("him_room", 0.0)
			part.set_surface_override_material(i, look)
			_looks.append(look)
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.collision_layer = KitRun.WALL_LAYER
	_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = DECK
	shape.shape = box
	shape.position.y = DECK.y * 0.5
	_body.add_child(shape)
	add_child(_body)
	riders = KitPeople.crowd(figures, KitWalk.RIDERS, [&"old", &"child", &"robe"] as Array[StringName])
	parts[&"Load"].add_child(riders)
	var floor_at: float = 0.02
	for i in KitWalk.RIDERS:
		riders.stands(i, Vector3((i % 3 - 1) * 1.05, floor_at, (i / 3) * 0.95 - 1.4), i * 2.4, KitPeople.Doing.SITS)


func show_riders(many: int) -> void:
	riders.only(many)


## She lifts her head and her feelers.
func calls() -> void:
	_calls = 1.0


func go_to(at: Vector3, ahead: Vector3, pace: float, shies: bool, delta: float) -> void:
	var to: float = atan2(-ahead.x, -ahead.z)
	rotation.y = to if not _placed else rotate_toward(rotation.y, to, TURN * delta)
	_placed = true
	global_position = at
	_pace = pace
	_shies = shies
	_walked += pace * delta


func _process(delta: float) -> void:
	KitLook.make_room(_looks, global_position, WIDE, delta)
	_clock += delta
	_calls = maxf(0.0, _calls - delta * 0.5)
	_shy = move_toward(_shy, 1.0 if _shies else 0.0, delta * 1.5)
	var going: float = clampf(_pace / 1.5, 0.0, 1.0)
	var step: float = _walked / STRIDE
	var breath: float = sin(_clock * 1.1)
	var body: MeshInstance3D = parts[&"Body"]
	body.position = rest[&"Body"] + Vector3(0.0, absf(sin(step * PI)) * 0.10 * going + breath * 0.03 - _shy * 0.12, -_shy * 0.25)
	body.rotation = Vector3(sin(step * TAU) * 0.012 * going - _shy * 0.03, 0.0, sin(step * PI) * 0.03 * going)
	var head: MeshInstance3D = parts[&"Head"]
	# Low while she walks, as if she looked for something; up when she calls; in when she is afraid.
	var call: float = sin(minf(1.0, _calls * 1.4) * PI)
	head.rotation = Vector3(0.10 * going + sin(step * PI + 0.6) * 0.05 * going - call * 0.45 + breath * 0.02 - _shy * 0.16,
			sin(_clock * 0.37) * 0.16 * (1.0 - _shy) + sin(step * PI) * 0.06 * going, 0.0)
	head.position = rest[&"Head"] + Vector3(0.0, 0.0, -_shy * 0.45)
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var feeler: MeshInstance3D = parts[&"FeelerR" if i == 0 else &"FeelerL"]
		feeler.rotation = Vector3(sin(_clock * 1.7 + i * 1.3) * 0.16 - call * 0.5 + _shy * 0.5, sin(_clock * 1.1 + i) * 0.14 + side * _shy * 0.5, 0.0)
	var load_: MeshInstance3D = parts[&"Load"]
	load_.rotation = Vector3(0.0, 0.0, -sin(step * PI) * 0.02 * going)
	for leg in LEGS:
		_leg(leg, step, going)


## Round and round: half of a turn on the ground going back, half in the air going ahead.
func _leg(leg: StringName, step: float, going: float) -> void:
	var share: float = fposmod(step * 0.5 + (0.0 if leg in FIRST else 0.5), 1.0)
	var swings: bool = share >= 0.5
	var through: float = (share - 0.5) * 2.0 if swings else share * 2.0
	# From before her to behind her while it stands, and back again.
	var reach: float = (lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, through)) if swings else lerpf(1.0, -1.0, through)) * going
	var lift: float = sin(through * PI) * going if swings else 0.0
	var side: float = 1.0 if leg.begins_with("L") else -1.0
	parts[StringName("Leg" + leg)].rotation = Vector3(-reach * 0.30, 0.0, side * lift * 0.34)
	parts[StringName("Foot" + leg)].rotation = Vector3(reach * 0.12 + lift * 0.35, 0.0, -side * lift * 0.30)
