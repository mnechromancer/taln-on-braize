class_name LaneGuard
extends Node3D
## What strikes from an outpost or a standing breaker (P2-33, spec v1.25).
## Every interval it marks the ground under the nearest construct within
## range, or under Taln when no construct is, and strikes the mark after a
## wind-up: whoever still stands in it is hit. So constructs draw its fire
## while they stand, and Taln alone in range can step out of the mark. It
## leaves him alone in the air and above lane level. While it marks, the
## circle fills and a line runs to it from the top of what strikes (v1.26).

signal struck_taln(damage: float)
## It marked the ground there; the strike follows in guard_windup.
signal marked(at: Vector3)

const FLASH_ROLE := &"threat"
const FLASH_TIME := 0.2
const MARK_ALPHA := 0.9
const FILL_ALPHA := 0.55
const FILL_LIFT := 0.06
const LINE_WIDTH := 0.14

var tuning: LaneTuning
## How high the line starts.
var muzzle: float = 0.0

var _cooldown: float = 0.0
var _windup: float = 0.0
var _mark := Vector3.INF
var _ring: FlashRing
var _fill: MeshInstance3D
var _line: MeshInstance3D


func _ready() -> void:
	_ring = FlashRing.new()
	_ring.color = Color(LaneOutpost.PALETTE.color(FLASH_ROLE), MARK_ALPHA)
	add_child(_ring)
	_fill = _add_mark(SkillBehavior.build_ring_mesh(0.0, 1.0, 32), FILL_ALPHA)
	var beam := BoxMesh.new()
	beam.size = Vector3(LINE_WIDTH, LINE_WIDTH, 1.0)
	_line = _add_mark(beam, MARK_ALPHA)


func _add_mark(mesh: Mesh, alpha: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.top_level = true
	node.visible = false
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = SetupSpot.bright(FLASH_ROLE)
	material.albedo_color.a = alpha
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Drawn after PixelView's outline pass, as FlashRing is.
	material.render_priority = 1
	node.material_override = material
	add_child(node)
	return node


## The circle fills as the strike comes; the line says where it comes from.
func _show_mark() -> void:
	_fill.visible = is_marking()
	_line.visible = is_marking()
	if not is_marking():
		return
	var share: float = clampf(1.0 - _windup / maxf(tuning.guard_windup, 0.01), 0.02, 1.0)
	var radius: float = tuning.guard_burst_radius * share
	_fill.global_transform = Transform3D(Basis.from_scale(Vector3(radius, 1.0, radius)), _mark + Vector3.UP * FILL_LIFT)
	var from: Vector3 = global_position + Vector3.UP * muzzle
	var along: Vector3 = _mark - from
	if along.length() > 0.1:
		var up: Vector3 = Vector3.RIGHT if absf(along.normalized().y) > 0.99 else Vector3.UP
		_line.global_transform = Transform3D(Basis.looking_at(along, up) * Basis.from_scale(Vector3(1.0, 1.0, along.length())),
				from + along * 0.5)


## Forgets its mark and waits a full interval.
func rest() -> void:
	_mark = Vector3.INF
	_windup = 0.0
	_cooldown = tuning.guard_interval
	_show_mark()


func is_marking() -> bool:
	return _mark != Vector3.INF


func tick(delta: float, allies: Array[AllyConstruct], taln: Taln) -> void:
	if is_marking():
		_windup -= delta
		if _windup <= 0.0:
			_strike(allies, taln)
		_show_mark()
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
	_show_mark()
	marked.emit(_mark)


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


## Whether it would strike Taln now: he is in reach and no construct is.
func threatens(allies: Array[AllyConstruct], taln: Taln) -> bool:
	if not _can_hit(taln) or _gap(global_position, taln.global_position) > tuning.guard_range:
		return false
	for ally in allies:
		if _gap(global_position, ally.global_position) <= tuning.guard_range:
			return false
	return true


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
