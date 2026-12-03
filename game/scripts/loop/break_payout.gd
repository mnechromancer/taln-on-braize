class_name BreakPayout
extends Node
## A break's payoff (Design Doc §12, spec v1.12 #1): a kit calls open() at the
## moment of its break, with where and how far it reached. Kills inside that
## radius during the next break_window seconds count toward it; when the
## window closes, one bonus mote worth
##   break_bonus_per_kill × kills × min(kills ÷ break_crowd_ref, break_crowd_cap)
## drops at the break's centre, beside the kills' own motes. Bigger crowds pay
## more than linearly. Only Aspects with shared_loop get a payout; for the
## others open() still counts (telemetry) but drops nothing.

signal closed(at: Vector3, kills: int, bonus: float)

const TUNING: LoopTuning = preload("res://data/tuning/loop_tuning.tres")

var swarm: SwarmServer
var motes: MoteServer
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
				motes.spawn(b.at, bonus)
			closed.emit(b.at, b.kills, bonus)


func _on_enemy_died(_type_id: StringName, position: Vector3, rewarded: bool) -> void:
	if not rewarded:
		return
	for b: Dictionary in _open:
		if Vector2(position.x - b.at.x, position.z - b.at.z).length() <= b.radius + 0.5:
			b.kills += 1
			return
