class_name EarthshaperBot
extends SliceBot
## Plays the Earthshaper on the slice (P2-20) through its free cursor: puts
## the cursor where it wants stone, then presses the Surge.
## - Collapse (the break; P2-30) first, once any standing structure has at
##   least break_crowd enemies on it;
## - Bulwark (Set) across the nearest enemy's way in when one is within
##   wall_trigger;
## - Sentinel, when it has taken it from a breaker and it found a button
##   (it left the kit for the pool, spec v1.16 #4), on the pack when at
##   least min_pack are within tower_trigger of it;
## - Spring Stone (Move), away from the pack, when hurt with a crowd close.
## Surges are found by what they are, not by button.

@export var min_pack: int = 6
@export var tower_trigger: float = 10.0
@export var wall_trigger: float = 6.0
@export var break_crowd: int = 8
## Spring Stone goes down when at least this many are within wall_trigger and Health is under retreat_health.
@export var flee_crowd: int = 6


func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	var centroid: Vector3 = swarm.get_alive_centroid()
	var collapse := taln.loadout.get_behavior(&"collapse") as Collapse
	if collapse and collapse.targets().any(func(s: Structure) -> bool: return collapse.crowd_at(s) >= break_crowd) \
			and _cast_named(&"collapse"):
		return
	var hurt: bool = taln.health.current < taln.health.tuning.max_health * retreat_health
	if hurt and nearest != Vector3.INF and swarm.query_count_in_radius(taln.global_position, wall_trigger) >= flee_crowd \
			and _aim_at(taln.global_position * 2.0 - nearest) and _cast_named(&"spring_stone"):
		return
	if nearest_dist < wall_trigger and _aim_at((taln.global_position + nearest) * 0.5) and _cast_named(&"bulwark"):
		return
	if centroid != Vector3.INF and _flat(centroid - taln.global_position).length() < tower_trigger \
			and swarm.query_count_in_radius(centroid, tower_trigger) >= min_pack and _aim_at(centroid) \
			and _cast_named(&"sentinel"):
		return


## Taps the button the Surge is bound to. False when it isn't owned, found
## no button, or isn't ready.
func _cast_named(id: StringName) -> bool:
	for index in taln.loadout.surge_bindings.size():
		var bound: SkillDef = taln.loadout.surge_bindings[index]
		if bound and bound.id == id:
			return _cast(index)
	return false


## Pins the cursor (or, without one, turns the camera) toward point. Always true.
func _aim_at(point: Vector3) -> bool:
	if camera_rig.has_free_cursor():
		camera_rig.set_cursor_world(point)
	else:
		_face(point)
	return true
