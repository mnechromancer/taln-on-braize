class_name KitCloud
extends Node3D
## A cloud of spores (P2-41): whoever walks in falls ill and goes slower.

const EVERY := 0.2
const FLOOR := 0.3

var plague: PlagueKit
## By his own hand (Kit.art), or 0.
var art: int = 0
var radius: float = 0.0
var left: float = 0.0
## Left by whoever burst (KitKnack.CLOUDS).
var is_small: bool = false
## Whose doing it is that somebody falls ill in it (KitWorth), or its kind's.
var worth_as: StringName = &""
var _next: float = 0.0
var _bits: CPUParticles3D
var _floor: MeshInstance3D


func _ready() -> void:
	var color: Color = KitLook.kit_color(&"plague")
	var ring := KitLook.ring(0.96, color, 0.5, Vector3.UP * 0.05)
	ring.scale = Vector3(radius, 1.0, radius)
	add_child(ring)
	# The ground under it, so one sees where it begins.
	_floor = KitLook.ring(0.02, color, FLOOR, Vector3.UP * 0.04)
	_floor.scale = ring.scale
	add_child(_floor)
	_bits = CPUParticles3D.new()
	_bits.mesh = KitLook.card()
	_bits.material_override = KitLook.bit_look(KitLook.Bit.WISP, color)
	_bits.scale_amount_min = 0.4
	_bits.scale_amount_max = 1.1
	_bits.amount = 20 if is_small else 48
	_bits.lifetime = 1.6
	# It is there at once.
	_bits.preprocess = 0.8
	_bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bits.emission_sphere_radius = radius * 0.85
	_bits.direction = Vector3.UP
	_bits.initial_velocity_min = 0.2
	_bits.initial_velocity_max = 0.7
	_bits.gravity = Vector3.ZERO
	_bits.position.y = 0.6
	add_child(_bits)


func _physics_process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		_bits.emitting = false
		_floor.visible = false
		if left < -1.6:
			queue_free()
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	plague.art = art
	for slot: int in plague.near(global_position, radius):
		if plague.swarm.infect_enemy(slot, 1):
			plague.run.worth.add(worth_as if worth_as != &"" else KitTree.key(plague.id, KitKnack.CLOUDS if is_small else PlagueKit.SPORES))
		plague.swarm.slow_enemy(slot, plague.tuning.spore_slow, EVERY * 2.0)
	plague.art = 0
	for tower: KitTower in plague.run.towers_near(global_position, radius + 0.8):
		if tower.foul_left <= 0.0:
			plague.run.combo(&"foul", tower.global_position)
		tower.foul_left = 14.0
