class_name BreakPayout
extends Node
## A break's payoff (Design Doc §12, spec v1.12 #1): a kit calls open() at the
## moment of its break, with where and how far it reached. Kills inside that
## radius during the next break_window seconds count toward it; when the
## window closes, one bonus mote worth
##   break_bonus_per_kill × kills × min(kills ÷ break_crowd_ref, break_crowd_cap)
## drops at the break's centre, beside the kills' own motes (or just beyond
## Taln's pickup radius when the centre is inside it, see bonus_drop_at). Bigger crowds pay
## more than linearly. Only Aspects with shared_loop get a payout; for the
## others open() still counts (telemetry) but drops nothing.

signal closed(at: Vector3, kills: int, bonus: float)

const TUNING: LoopTuning = preload("res://data/tuning/loop_tuning.tres")
## The bonus mote's tag, so its income (and its loss) is logged apart from
## kills (spec v1.19 #2). Past SwarmType.MoteTag's values.
const MOTE_TAG: int = 16

var swarm: SwarmServer
var motes: MoteServer
## Taln, so a bonus isn't dropped where he collects it unseen (set by the station).
var taln: Node3D
## The cycle's Aspect pays out (set by the station).
var pays: bool = false

var _open: Array[Dictionary] = []


func _ready() -> void:
	swarm.enemy_died.connect(_on_enemy_died)


## Starts counting a break at at, reaching radius. Several can be open at once.
func open(at: Vector3, radius: float) -> void:
	_open.append({"at": at, "radius": radius, "left": TUNING.break_window, "kills": 0})


## The bonus for kills in one break.
static func bonus_for(kills: int) -> float:
	var crowd: float = minf(float(kills) / TUNING.break_crowd_ref, TUNING.break_crowd_cap)
	return TUNING.break_bonus_per_kill * kills * crowd


func _physics_process(delta: float) -> void:
	for i in range(_open.size() - 1, -1, -1):
		var b: Dictionary = _open[i]
		b.left -= delta
		if b.left <= 0.0:
			_open.remove_at(i)
			var bonus: float = bonus_for(b.kills) if pays else 0.0
			if bonus > 0.0 and motes:
				motes.spawn(bonus_drop_at(b.at), bonus, MOTE_TAG)
			closed.emit(b.at, b.kills, bonus)


## Where a break's bonus drops: its centre, unless that is inside Taln's pickup
## radius, where it moves out to that radius + break_bonus_clearance, along the
## line from Taln through the centre (or ahead of him when it is at his feet).
func bonus_drop_at(at: Vector3) -> Vector3:
	if taln == null or motes == null or motes.tuning == null:
		return at
	var reach: float = motes.tuning.pickup_radius
	var away := Vector3(at.x - taln.global_position.x, 0.0, at.z - taln.global_position.z)
	if away.length() >= reach:
		return at
	if away.length() < 0.01:
		away = -taln.global_basis.z
		away.y = 0.0
		if away.length() < 0.01:
			away = Vector3.FORWARD
	var drop: Vector3 = taln.global_position + away.normalized() * (reach + TUNING.break_bonus_clearance)
	drop.y = at.y
	return drop


func _on_enemy_died(_type_id: StringName, position: Vector3, rewarded: bool) -> void:
	if not rewarded:
		return
	for b: Dictionary in _open:
		if Vector2(position.x - b.at.x, position.z - b.at.z).length() <= b.radius + 0.5:
			b.kills += 1
			return
