class_name LaneGuard
extends Node3D
## What strikes from an outpost or a standing breaker (P2-33, spec v1.25).
## Every interval it marks the ground under the nearest construct within
## range, or under Taln when no construct is, and strikes the mark after a
## wind-up: whoever still stands in it is hit. So constructs draw its fire
## while they stand, and Taln alone in range can step out of the mark. It
## leaves him alone in the air and above lane level. Unseen but for its marks.

signal struck_taln(damage: float)

const FLASH_ROLE := &"threat"
const FLASH_TIME := 0.2
const MARK_ALPHA := 0.9

var tuning: LaneTuning

var _cooldown: float = 0.0
var _windup: float = 0.0
var _mark := Vector3.INF
var _ring: FlashRing


func _ready() -> void:
	_ring = FlashRing.new()
	_ring.color = Color(LaneOutpost.PALETTE.color(FLASH_ROLE), MARK_ALPHA)
	add_child(_ring)


## Forgets its mark and waits a full interval.
func rest() -> void:
	_mark = Vector3.INF
	_windup = 0.0
	_cooldown = tuning.guard_interval


func is_marking() -> bool:
	return _mark != Vector3.INF


func tick(delta: float, allies: Array[AllyConstruct], taln: Taln) -> void:
	if is_marking():
		_windup -= delta
		if _windup <= 0.0:
			_strike(allies, taln)
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	_mark = _pick(allies, taln)
	if not is_marking():
		return
	_windup = tuning.guard_windup
	_ring.time = tuning.guard_windup
	_ring.show_at(_mark, tuning.guard_burst_radius)


func _pick(allies: Array[AllyConstruct], taln: Taln) -> Vector3:
	var best := Vector3.INF
	var best_gap: float = tuning.guard_range
	for ally in allies:
		var gap: float = _gap(global_position, ally.global_position)
		if gap <= best_gap:
			best_gap = gap
			best = ally.global_position
	if best == Vector3.INF and _can_hit(taln) and _gap(global_position, taln.global_position) <= tuning.guard_range:
		best = taln.global_position
	return best


func _strike(allies: Array[AllyConstruct], taln: Taln) -> void:
	var at: Vector3 = _mark
	rest()
	_ring.time = FLASH_TIME
	_ring.show_at(at, tuning.guard_burst_radius)
	for ally in allies:
		if _gap(at, ally.global_position) <= tuning.guard_burst_radius:
			ally.take_damage(tuning.guard_damage_ally)
	if _can_hit(taln) and _gap(at, taln.global_position) <= tuning.guard_burst_radius:
		var taken: float = taln.health.damage(tuning.guard_damage_taln, Damage.Type.KINETIC)
		if taken > 0.0:
			struck_taln.emit(taken)


func _can_hit(taln: Taln) -> bool:
	return not taln.airborne and not taln.frozen and taln.global_position.y <= tuning.aggro_height


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
