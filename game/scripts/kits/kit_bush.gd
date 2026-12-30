class_name KitBush
extends Structure
## What has grown on a map where he went down (P2-94). Once he is Plaguebringer
## they go for it, and it bursts and makes whoever is near ill.

var plague: PlagueKit


func _init() -> void:
	kind = &"kit_bush"
	lifetime_left = INF


func _ready() -> void:
	var color: Color = KitLook.kit_color(&"plague")
	add_child(KitRemains.piece(&"Bush", color))
	var pods: MeshInstance3D = KitRemains.piece(&"Pods")
	pods.material_override = KitLook.glow(color, color.lerp(Color.WHITE, 0.4))
	add_child(pods)
	scale = Vector3.ONE * KitRemains.tuning.bush_size


func _act(_delta: float) -> void:
	if pull_radius <= 0.0 and plague.owned:
		pull_radius = KitRemains.tuning.bush_pull
		body_radius = 0.5
		max_hp = 1.0
		hp = 1.0


func crumble(by_swarm: bool) -> void:
	if not _gone and by_swarm:
		plague.husk_bursts(global_position, KitRemains.tuning.bush_radius)
	super.crumble(by_swarm)
