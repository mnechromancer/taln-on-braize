class_name CommanderCollapse
extends Node3D
## The Doomhunter's break on the shared loop (Design Doc §12, P2-30): a
## commander holds a crowd together around it, and when it is killed that
## crowd collapses with it. Every enemy within the fallen commander's aura
## takes Kinetic damage, more the more it held there, and a break opens at
## the commander's spot over the aura's reach, so the collapse's kills pay
## through BreakPayout and drop their own motes on the spot.
##
## A child of Rend's scene: Rend is both Doomhunter Aspects' starting
## Weapon, so the passive rides on it without taking a slot. It only acts
## when the cycle's Aspect is listed in the tuning and on the shared loop.
##
## Any rewarded commander death counts (Rend, Lunge, a bargain, blight Taln
## spread): every kill in a run is Taln's doing, while deaths that aren't
## kills (expiry, despawn, kill_in_radius) don't collapse anything.

signal collapsed(at: Vector3, radius: float, held: int, hits: int)

@export var tuning: CollapseTuning
@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 2.0, 0.01, "suffix:s") var flash_time: float = 0.0

var _swarm: SwarmServer
## Aura radius by commander type id.
var _auras: Dictionary[StringName, float] = {}

@onready var _behavior: SkillBehavior = get_parent()
@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time
	for type: SwarmType in tuning.commanders:
		_auras[type.id] = type.commander_radius


## Whether this cycle's Aspect carries the collapse.
func is_active() -> bool:
	var taln: Taln = _behavior.taln
	var aspect: AspectDef = taln.aspect if taln and taln.aspect else Cycle.director().aspect()
	return aspect.shared_loop and tuning.aspects.has(aspect.id)


## Damage a collapse deals for a held crowd of held enemies.
func damage_for(held: int) -> float:
	return minf(tuning.damage_base + tuning.damage_per_held * held, tuning.damage_max)


func _physics_process(_delta: float) -> void:
	# The station hands the Loadout its swarm after Taln's starting skills are in.
	var swarm: SwarmServer = _behavior.taln.loadout.swarm if _behavior.taln else null
	if swarm == _swarm:
		return
	if _swarm and _swarm.enemy_died.is_connected(_on_enemy_died):
		_swarm.enemy_died.disconnect(_on_enemy_died)
	_swarm = swarm
	if _swarm:
		_swarm.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(type_id: StringName, at: Vector3, rewarded: bool) -> void:
	if not rewarded or not _auras.has(type_id) or not is_active():
		return
	collapse(at, _auras[type_id] * tuning.radius_mult)


## Collapses the crowd within radius of at. Returns how many it hit.
func collapse(at: Vector3, radius: float) -> int:
	var held: int = _swarm.query_count_in_radius(at, radius)
	var breaks: BreakPayout = _behavior.taln.loadout.breaks
	if breaks:
		breaks.open(at, radius)
	var hits: int = 0
	if held > 0:
		hits = _swarm.apply_damage_in_radius(at, radius, damage_for(held), Damage.Type.KINETIC)
	_flash.show_at(at, radius)
	collapsed.emit(at, radius, held, hits)
	return hits
