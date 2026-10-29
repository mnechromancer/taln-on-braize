class_name PlaguebringerBot
extends SliceBot
## Plays the Plaguebringer on the slice (P2-20): Spore Burst (Surge 1) when
## at least min_uninfected uninfected enemies are near the aim; Fade (Surge 2)
## when seen with something close; a wide kite to let the disease work;
## Draws only while already seen (a Draw is heard). A later Surge on the
## third binding (Carrion Call, Spore Cloud) goes off when a pack is near
## and Spore Burst is cooling down.

@export var min_uninfected: int = 4
@export var burst_trigger: float = 8.0
@export var fade_trigger: float = 4.0


func _ready() -> void:
	super._ready()
	kite_radius = 15.0


func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	var seen: bool = awareness != null and awareness.enabled and awareness.state == Awareness.State.SEEN
	if seen and nearest_dist < fade_trigger and _cast(1):
		return
	if nearest == Vector3.INF or nearest_dist > burst_trigger:
		return
	_face(nearest)
	var burst: SurgeBehavior = taln.loadout.get_surge_behavior(0)
	if burst == null or not burst.is_ready():
		_cast(2)
		return
	var uninfected: int = swarm.query_count_in_radius(nearest, 4.0) - _infected_near(nearest, 4.0)
	if uninfected >= min_uninfected:
		_cast(0)


func _wants_draw() -> bool:
	var seen: bool = awareness == null or not awareness.enabled or awareness.state == Awareness.State.SEEN
	return seen and super._wants_draw()


func _infected_near(at: Vector3, radius: float) -> int:
	var count: int = 0
	for slot in swarm.get_capacity():
		if swarm.is_enemy_alive(slot) and swarm.is_enemy_infected(slot) \
				and _flat(swarm.get_enemy_position(slot) - at).length() <= radius:
			count += 1
	return count
