class_name KitHusk
extends Structure
## What Plaguebringer leaves behind when he leaps (P2-41): they go for it, and
## it bursts and makes them ill.

var plague: PlagueKit
## Left as he went under the map (KitKnack.DECOY), not as he leapt.
var by_way: bool = false


func _init() -> void:
	kind = &"kit_husk"


func _ready() -> void:
	var color: Color = KitLook.kit_color(&"plague")
	var material: ShaderMaterial = KitLook.stone(color, color, 0.5)
	add_child(KitLook.part(KitLook.post(0.25, 0.42, 1.5, 6), material, Vector3.UP * 0.75))
	add_child(KitLook.part(KitLook.ball(0.24), material, Vector3.UP * 1.7))


func crumble(by_swarm: bool) -> void:
	if not _gone:
		plague.husk_bursts(global_position, plague.tuning.husk_radius, by_way)
	super.crumble(by_swarm)
