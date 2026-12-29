class_name KitTown
extends Node3D
## What they go for on Roshar (P2-57): not a Well but a few houses with a wall
## before them, low and with their backs to the east. A light goes out in a
## window for every tenth of it that is lost. It only shows: the run keeps the count.

const LIGHTS := 10
## Where each house stands from the middle, how big it is (x wide, y high, z deep).
const HOUSES: Array[Array] = [
	[Vector3(-7.5, 0, 6.5), Vector3(5.5, 2.6, 4.0)], [Vector3(0.5, 0, 8.0), Vector3(6.0, 3.4, 4.5)],
	[Vector3(8.0, 0, 6.0), Vector3(5.0, 2.4, 4.0)], [Vector3(-12.5, 0, 2.0), Vector3(3.6, 2.2, 3.6)], [Vector3(13.0, 0, 1.5), Vector3(4.0, 2.5, 3.4)],
]

var run: KitRun
var windows: Array[MeshInstance3D] = []
var folk: KitTownsfolk
var _lit: ShaderMaterial
var _out: ShaderMaterial
var _flash: float = 0.0


func _init(of: KitRun) -> void:
	name = "KitTown"
	run = of


func _ready() -> void:
	var tuning: KitPlaceTuning = run.layout.place
	var walls: ShaderMaterial = KitDress.day_stone(tuning)
	walls.set_shader_parameter("shaded", false)
	walls.set_shader_parameter("mossy", 0.0)
	var roofs: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"crem"), KitLook.PALETTE.color(&"cloth"), 0.8)
	_lit = KitLook.glow(KitLook.PALETTE.color(&"honor"))
	_out = KitLook.stone(KitLook.PALETTE.color(&"storm"), KitLook.PALETTE.color(&"storm"))
	for house: Array in HOUSES:
		var at: Vector3 = house[0]
		var size: Vector3 = house[1]
		add_child(KitLook.part(KitLook.box(size), walls, at + Vector3.UP * size.y * 0.5))
		# One long roof that starts at the ground on the side the storms come from.
		var roof := PrismMesh.new()
		roof.size = Vector3(size.x + 1.8, 1.5, size.z + 0.8)
		roof.left_to_right = 0.18
		add_child(_shaded(KitLook.part(roof, roofs, at + Vector3(0.4, size.y + 0.72, 0.0))))
		for side: float in [-1.0, 1.0]:
			if windows.size() < LIGHTS:
				var window: MeshInstance3D = KitLook.part(KitLook.box(Vector3(0.55, 0.7, 0.12)), _lit, at + Vector3(side * size.x * 0.27, size.y * 0.52, -size.z * 0.5 - 0.03))
				add_child(window)
				windows.append(window)
		add_child(KitLook.part(KitLook.box(Vector3(0.9, 1.5, 0.1)), _out, at + Vector3(0.0, 0.75, -size.z * 0.5 - 0.02)))
	# The wall before them, with the way in where they get to.
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var x: float = side * (4.4 + i * 4.1)
			add_child(_shaded(KitLook.part(KitLook.box(Vector3(3.9, 1.5 - i * 0.2, 1.1)), walls, Vector3(x, 0.72 - i * 0.1, -2.2 + i * i * 0.5), Vector3(0.0, -side * 0.12 * i, 0.0))))
		add_child(_shaded(KitLook.part(KitLook.box(Vector3(0.9, 3.4, 0.9)), walls, Vector3(side * 2.1, 1.7, -2.3))))
	add_child(_shaded(KitLook.part(KitLook.box(Vector3(5.6, 0.5, 0.8)), roofs, Vector3(0.0, 3.6, -2.3))))
	# The three houses on the street; the others have a wall before their doors.
	var doors: Array[Vector3] = []
	for house: Array in HOUSES.slice(0, 3):
		doors.append((house[0] as Vector3) + Vector3.FORWARD * (house[1] as Vector3).z * 0.5)
	folk = KitTownsfolk.new(run, doors)
	add_child(folk)
	run.well_hit.connect(func(_amount: float) -> void: _flash = 1.0)


static func _shaded(node: MeshInstance3D) -> MeshInstance3D:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return node


func lights_on() -> int:
	return ceili(run.well_health / maxf(run.tuning.well_health, 1.0) * LIGHTS)


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.5)
	var on: int = lights_on()
	for i in windows.size():
		var lit: bool = i < on and not (i == on - 1 and _flash > 0.0 and fposmod(_flash, 0.3) < 0.15)
		windows[i].material_override = _lit if lit else _out
