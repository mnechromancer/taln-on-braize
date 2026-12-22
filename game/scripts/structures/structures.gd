class_name Structures
extends Node3D
## The station's standing structures (P2-11): every Structure a skill raises
## is a child here. Each physics frame it hands the swarm the lures among
## them (set_lures) and routes the swarm's hits back (lure_contacted). A
## kind's count is capped: raising one past its max crumbles the oldest.

signal raised(structure: Structure)
signal lost(structure: Structure, by_swarm: bool)
## A structure struck enemies.
signal struck(kind: StringName, hits: int, damage: float)

@export var taln: Taln
@export var swarm: SwarmServer
@export var ground: StationGround
@export var motes: MoteServer

## A bargain's multiplier on every structure's Health (P2-16) and lifetime (P2-19).
var hp_mult: float = 1.0
var lifetime_mult: float = 1.0

## The lures handed to the swarm last frame, by index.
var _lured: Array[Structure] = []
var _gather_left: float = 0.0


func _ready() -> void:
	swarm.lure_contacted.connect(_on_lure_contacted)


func _physics_process(delta: float) -> void:
	_gather(delta)
	var positions := PackedVector3Array()
	var pulls := PackedFloat32Array()
	var bodies := PackedFloat32Array()
	var groups := PackedInt32Array()
	_lured.clear()
	for structure: Structure in standing():
		if structure.pull_radius <= 0.0 and structure.body_radius <= 0.0:
			continue
		positions.append(structure.global_position)
		pulls.append(structure.pull_radius)
		bodies.append(structure.body_radius)
		groups.append(structure.lure_group)
		_lured.append(structure)
	swarm.set_lures(positions, pulls, bodies)
	swarm.set_lure_groups(groups)


## The Aspect's mote gathering (P2-22): every structure_mote_interval, each
## standing structure sends the motes around it to Taln.
func _gather(delta: float) -> void:
	var aspect: AspectDef = taln.aspect if taln else null
	if motes == null or aspect == null or aspect.structure_mote_radius <= 0.0:
		return
	_gather_left -= delta
	if _gather_left > 0.0:
		return
	_gather_left += aspect.structure_mote_interval
	for structure: Structure in standing():
		motes.attract_in_radius(structure.global_position, aspect.structure_mote_radius)


## Adds structure at at; the oldest of its kind crumbles if max_count are
## already standing. Returns it.
func add(structure: Structure, at: Vector3, max_count: int) -> Structure:
	var same: Array[Structure] = of_kind(structure.kind)
	while max_count > 0 and same.size() >= max_count:
		same.pop_front().crumble(false)
	structure.taln = taln
	structure.swarm = swarm
	structure.ground = ground
	structure.max_hp *= hp_mult
	structure.hp = structure.max_hp
	structure.lifetime_left *= lifetime_mult
	structure.position = at
	structure.crumbled.connect(_on_crumbled)
	structure.struck.connect(func(hits: int, damage: float) -> void: struck.emit(structure.kind, hits, damage))
	add_child(structure)
	raised.emit(structure)
	return structure


## Every structure still standing, oldest first.
func standing() -> Array[Structure]:
	var out: Array[Structure] = []
	for node: Node in get_children():
		if node is Structure and not (node as Structure)._gone:
			out.append(node)
	return out


func of_kind(kind: StringName) -> Array[Structure]:
	return standing().filter(func(s: Structure) -> bool: return s.kind == kind)


func count(kind: StringName) -> int:
	return of_kind(kind).size()


## Everything down at once (a new cycle).
func clear_all() -> void:
	for structure in standing():
		structure.crumble(false)
	swarm.set_lures(PackedVector3Array(), PackedFloat32Array(), PackedFloat32Array())
	_lured.clear()


func _on_lure_contacted(index: int, damage: float) -> void:
	if index >= 0 and index < _lured.size() and is_instance_valid(_lured[index]):
		_lured[index].take_damage(damage)


func _on_crumbled(structure: Structure, by_swarm: bool) -> void:
	lost.emit(structure, by_swarm)
