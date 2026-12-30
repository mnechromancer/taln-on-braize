class_name KitDark
extends Node
## A station where he can't see his hands (P2-56, spec v1.71): it tells the
## picture what there is light round, and his map whom to show. He has some
## light himself; the Well, a lantern of his, a tower and their own stones have
## theirs, and for a moment so has the place he lands on hard. What shines in a
## strong color can be seen from anywhere: their eyes, the light in a Fortress,
## whoever is ill.

class Flash:
	var at: Vector3
	var radius: float
	var left: float

const TALL := Vector3.UP

var run: KitRun
var lights: PackedVector4Array = []
## How much of the dark has gone off again, 0 to 1 (KitMarch, at the very end).
var lift: float = 0.0

var _station: KitStation
var _flashes: Array[Flash] = []
var _view: PixelView


func _init(of: KitRun) -> void:
	name = "KitDark"
	run = of
	_station = run.story.by(KitStation.Rule.SIGHT)


func _ready() -> void:
	# After the camera has moved.
	process_priority = 500
	for node: Node in run.find_children("*", "PixelView", true, false):
		_view = node as PixelView
	run.landed_hard.connect(_on_landed_hard)
	_gather()


func _exit_tree() -> void:
	if is_instance_valid(_view):
		_view.set_light()


func _on_landed_hard(at: Vector3, speed: float, _hits: int) -> void:
	var flash := Flash.new()
	flash.at = at + TALL
	flash.radius = run.meteor().radius_at(speed) * _station.sight_landing
	flash.left = _station.sight_landing_seconds
	_flashes.append(flash)


func _process(delta: float) -> void:
	for flash in _flashes:
		flash.left -= KitClock.real_delta(delta)
	_flashes = _flashes.filter(func(flash: Flash) -> bool: return flash.left > 0.0)
	_gather()
	if _view:
		_view.set_dark(lights, lerpf(_station.dark, 1.0, maxf(lift, run.camera().lifted_share * _station.dark_goes)), _station.dark_edges)


## Every light there is, the nearest to him first.
func _gather() -> void:
	var me: Vector3 = run.taln().global_position
	var all: Array[Vector4] = [_light(run.well_at(), _station.sight_well)]
	for flash in _flashes:
		all.append(_light(flash.at, flash.radius * minf(1.0, 2.0 * flash.left / _station.sight_landing_seconds)))
	for unit in run.units():
		if unit.sort == &"lantern":
			all.append(_light(unit.global_position, _station.sight_lantern))
	for tower: Structure in run.structures().of_kind(&"kit_tower"):
		all.append(_light(tower.global_position, _station.sight_tower))
	for stone in run.all_stones():
		if not stone.is_down:
			all.append(_light(stone.global_position, _station.sight_stone))
	all.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		return Vector3(a.x, a.y, a.z).distance_to(me) - a.w < Vector3(b.x, b.y, b.z).distance_to(me) - b.w)
	lights.clear()
	lights.append(_light(me, _station.sight))
	for one in all.slice(0, PixelView.MOST_LIGHTS - 1):
		lights.append(one)


static func _light(at: Vector3, radius: float) -> Vector4:
	return Vector4(at.x, at.y + 1.0, at.z, radius)


## Whether there is light on whoever stands here.
func sees(at: Vector3) -> bool:
	if lift > 0.5:
		return true
	for one in lights:
		if Vector2(at.x - one.x, at.z - one.z).length() < one.w * 0.85:
			return true
	return false
