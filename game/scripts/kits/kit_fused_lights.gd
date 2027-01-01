class_name KitFusedLights
extends Node3D
## A Fused that is down leaves its lights to him (P2-174, spec v2.85): they jump up where
## it fell, each in the color of what put it out, hang there for a moment, and go to him
## wherever he is. It only shows; nobody asks it anything.

## One that has got to him.
signal came(color: Color)

const CHEST := 1.2
## Closer than that it is his.
const NEAR := 0.9
## None is under way for longer.
const LONGEST := 4.0

class Light:
	var node: MeshInstance3D
	var tail: Trail3D
	var going: Vector3
	var waits: float
	var since: float = 0.0
	var color: Color

var run: KitRun
var tuning: KitFusedTuning
var all: Array[Light] = []
## How many have come one after the other, for the pitch.
var _in_a_row: int = 0


func _init(of: KitRun, by: KitFusedTuning) -> void:
	name = "KitFusedLights"
	run = of
	tuning = by
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## `wide`: how big they are; 0: as big as a Fused's.
func rise(from: Vector3, colors: Array[Color], wide: float = 0.0) -> void:
	if all.is_empty():
		_in_a_row = 0
	if wide <= 0.0:
		wide = tuning.home_wide
	for i in colors.size():
		var light := Light.new()
		light.color = colors[i]
		light.node = KitLook.bit(KitLook.Bit.ORB, light.color, wide)
		light.tail = KitLook.trail(light.color, wide * 0.5, 0.35)
		light.node.position = from
		light.tail.position = from
		add_child(light.node)
		add_child(light.tail)
		var way: float = TAU * i / colors.size() + 0.7
		light.going = Vector3(sin(way) * tuning.home_apart, tuning.home_up, cos(way) * tuning.home_apart)
		light.waits = tuning.home_waits + i * tuning.home_next
		light.tail.emitting = true
		all.append(light)


func clear() -> void:
	for light in all:
		light.node.queue_free()
		light.tail.queue_free()
	all.clear()


func _process(delta: float) -> void:
	if all.is_empty():
		return
	var to: Vector3 = KitLook.seen(run.taln()) + Vector3.UP * CHEST
	for light: Light in all.duplicate():
		light.since += delta
		var at: Vector3 = light.node.position
		if light.since < light.waits:
			# Up, slower and slower.
			light.going *= exp(-delta * 5.0)
			at += light.going * delta
		else:
			var gone: float = light.since - light.waits
			var fast: float = (tuning.home_speed + tuning.home_faster * gone) * delta
			at = at.move_toward(to, fast)
			if at.distance_to(to) < NEAR or gone > LONGEST:
				_is_his(light, to)
				continue
		light.node.position = at
		light.tail.position = at


func _is_his(light: Light, at: Vector3) -> void:
	all.erase(light)
	light.node.queue_free()
	light.tail.queue_free()
	run.fx.puff(at, 9, light.color, 5.0, 0.18, 0.5)
	run.sounds.tell(&"light_back", KitSounds.up(_in_a_row))
	_in_a_row += 1
	came.emit(light.color)
	if all.is_empty():
		run.fx.ring(Vector3(at.x, at.y - CHEST + 0.1, at.z), tuning.home_ring, light.color, 0.45)
