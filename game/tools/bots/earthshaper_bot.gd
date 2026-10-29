class_name EarthshaperBot
extends SliceBot
## Plays the Earthshaper on the slice (P2-20) through its free cursor: puts
## the cursor where it wants stone, then presses the Surge.
## - Sentinel (Surge 2) on the pack when at least min_pack are within
##   tower_trigger of it;
## - Bulwark (Surge 1) across the nearest enemy's way in when one is within
##   wall_trigger;
## - Warden (Surge 3) on the pack every rally_every seconds (the first cast
##   calls it, later ones move its rally point).

@export var min_pack: int = 6
@export var tower_trigger: float = 10.0
@export var wall_trigger: float = 6.0
@export var rally_every: float = 6.0

var _rally_left: float = 0.0


func _act_kit(nearest: Vector3, nearest_dist: float, delta: float) -> void:
	_rally_left -= delta
	var centroid: Vector3 = swarm.get_alive_centroid()
	if nearest_dist < wall_trigger and _aim_at((taln.global_position + nearest) * 0.5) and _cast(0):
		return
	if centroid != Vector3.INF and _flat(centroid - taln.global_position).length() < tower_trigger \
			and swarm.query_count_in_radius(centroid, tower_trigger) >= min_pack and _aim_at(centroid) and _cast(1):
		return
	if centroid != Vector3.INF and _rally_left <= 0.0 and _aim_at(centroid) and _cast(2):
		_rally_left = rally_every


## Pins the cursor (or, without one, turns the camera) toward point. Always true.
func _aim_at(point: Vector3) -> bool:
	if camera_rig.has_free_cursor():
		camera_rig.set_cursor_world(point)
	else:
		_face(point)
	return true
