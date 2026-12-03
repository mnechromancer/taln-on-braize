class_name EarthshaperBot
extends SliceBot
## Plays the Earthshaper on the slice (P2-20) through its free cursor: puts
## the cursor where it wants stone, then presses the Surge.
## - Sentinel (Surge 2) on the pack when at least min_pack are within
##   tower_trigger of it;
## - Bulwark (Surge 1) across the nearest enemy's way in when one is within
##   wall_trigger;
## - Collapse (Surge 3, the break; P2-30) first, once any standing structure
##   has at least break_crowd enemies on it.

@export var min_pack: int = 6
@export var tower_trigger: float = 10.0
@export var wall_trigger: float = 6.0
@export var break_crowd: int = 8


func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	var centroid: Vector3 = swarm.get_alive_centroid()
	var collapse := taln.loadout.get_surge_behavior(2) as Collapse
	if collapse and collapse.targets().any(func(s: Structure) -> bool: return collapse.crowd_at(s) >= break_crowd) \
			and _cast(2):
		return
	if nearest_dist < wall_trigger and _aim_at((taln.global_position + nearest) * 0.5) and _cast(0):
		return
	if centroid != Vector3.INF and _flat(centroid - taln.global_position).length() < tower_trigger \
			and swarm.query_count_in_radius(centroid, tower_trigger) >= min_pack and _aim_at(centroid) and _cast(1):
		return


## Pins the cursor (or, without one, turns the camera) toward point. Always true.
func _aim_at(point: Vector3) -> bool:
	if camera_rig.has_free_cursor():
		camera_rig.set_cursor_world(point)
	else:
		_face(point)
	return true
