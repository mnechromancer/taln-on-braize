class_name Collapse
extends SurgeBehavior
## Collapse, the Earthshaper's break (Design Doc §12, P2-30): he brings the
## stone down. On the press every standing structure he raised falls at
## once, striking everything around it for Kinetic damage, and is gone (a
## wall's ground opens again as when it crumbles). Each burst reaches past
## the stone by radius, plus growth for every enemy attacking or crowding it
## (within crowd_margin of the stone), up to max_growth: a crowded tower
## comes down wider than a lonely one. Overcharge scales damage and reach.
## Each fall opens a break (BreakPayout) at the stone, as far as its burst.
## Nothing standing, nothing to press: it isn't ready.
##
## level_params keys: damage, radius (m), growth (m per enemy), max_growth (m),
## crowd_margin (m).

## One structure came down: where, how many crowded it, how far and how many it struck.
signal fell(structure: Structure, crowd: int, radius: float, hits: int)
## The press: how many structures fell, and everything they struck.
signal collapsed(count: int, hits: int)

## Kinds that aren't stone to bring down (a launch pad throws Taln, it isn't a lure).
@export var spared_kinds: Array[StringName] = [&"spring_stone"]
@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0
## The fall's look (placeholder): how long the stone takes to go down.
@export_range(0.05, 2.0, 0.01, "suffix:s") var fall_time: float = 0.35
@export var dust_color: Color = Color("#C9B48A")


## The structures a press would bring down, oldest first.
func targets() -> Array[Structure]:
	var structures: Structures = taln.loadout.structures if taln else null
	if structures == null:
		return []
	return structures.standing().filter(func(s: Structure) -> bool: return not spared_kinds.has(s.kind))


func is_ready() -> bool:
	return super() and not targets().is_empty()


## How many enemies attack or crowd structure: those within its reach plus crowd_margin.
func crowd_at(structure: Structure) -> int:
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null:
		return 0
	return swarm.query_count_in_radius(structure.global_position, structure.reach() + params().crowd_margin)


## The burst's radius for a structure with crowd enemies on it, at magnitude.
func burst_radius(structure: Structure, crowd: int, magnitude: float = 1.0) -> float:
	var p: Dictionary = params()
	return (structure.reach() + p.radius + minf(p.growth * crowd, p.max_growth)) * magnitude


func _fire(_origin: Vector3, _direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	var swarm: SwarmServer = taln.loadout.swarm
	var fallen: Array[Structure] = targets()
	if swarm == null or fallen.is_empty():
		return 0
	var damage: float = params().damage * magnitude
	var total: int = 0
	for structure: Structure in fallen:
		var at: Vector3 = structure.global_position
		var crowd: int = crowd_at(structure)
		var radius: float = burst_radius(structure, crowd, magnitude)
		# Opened first: the kills land on the swarm's next step, inside the window.
		if taln.loadout.breaks:
			taln.loadout.breaks.open(at, radius)
		var hits: int = swarm.apply_damage_in_radius(at, radius, damage, Damage.Type.KINETIC)
		total += hits
		_show_fall(structure, radius)
		structure.crumble(false)
		fell.emit(structure, crowd, radius, hits)
	collapsed.emit(fallen.size(), total)
	return total


func _show_fall(structure: Structure, radius: float) -> void:
	var fall := CollapseFall.new()
	fall.fall_time = fall_time
	fall.flash_time = flash_time
	fall.ring_color = flash_color
	fall.dust_color = dust_color
	add_child(fall)
	fall.start(structure, radius)
