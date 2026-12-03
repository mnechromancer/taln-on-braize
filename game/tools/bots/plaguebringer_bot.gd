class_name PlaguebringerBot
extends SliceBot
## Plays the Plaguebringer on the slice (P2-20): Spore Burst (Surge 1) when
## at least min_uninfected uninfected enemies are near the aim; Fade (Surge 2)
## when seen with something close, or (P2-25) when Health is under
## fade_health with something within threat_radius; a wide kite to let the disease work;
## Draws only while already seen (a Draw is heard). A later Surge on the
## third binding (Carrion Call, Spore Cloud) goes off when a pack is near
## and Spore Burst is cooling down. When that binding holds the Bloom (P2-30)
## it waits instead for at least min_bloom infected enemies within its reach.

@export var min_uninfected: int = 4
@export var burst_trigger: float = 8.0
@export var fade_trigger: float = 4.0
@export_range(0.0, 1.0, 0.05) var fade_health: float = 0.5
@export var min_bloom: int = 12


func _ready() -> void:
	super._ready()
	kite_radius = 15.0


func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	var seen: bool = awareness != null and awareness.enabled and awareness.state == Awareness.State.SEEN
	var hurt: bool = taln.health.current < taln.health.tuning.max_health * fade_health
	if ((seen and nearest_dist < fade_trigger) or (hurt and nearest_dist < threat_radius)) and _cast(1):
		return
	var bloom: Bloom = taln.loadout.get_surge_behavior(2) as Bloom
	if bloom and bloom.is_ready() and _infected_near(taln.global_position, bloom.params().reach) >= min_bloom \
			and _cast(2):
		return
	if nearest == Vector3.INF or nearest_dist > burst_trigger:
		return
	_face(nearest)
	var burst: SurgeBehavior = taln.loadout.get_surge_behavior(0)
	if burst == null or not burst.is_ready():
		if bloom == null:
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
