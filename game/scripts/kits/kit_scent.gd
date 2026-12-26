class_name KitScent
extends Structure
## What draws them to Taln on the four-kit run (P2-41): they go for the Well,
## and for him once he is near. Nobody smells him under the map, high in the
## air, down, or while his husk stands.

var run: KitRun
var range_m: float = 0.0
## Seconds they still go for something else.
var hidden_left: float = 0.0


func _init() -> void:
	kind = &"kit_scent"
	lure_group = GROUP_TALN
	lifetime_left = INF
	counted = false


func _physics_process(delta: float) -> void:
	hidden_left = maxf(0.0, hidden_left - delta)
	var him: KitTaln = run.taln()
	global_position = him.global_position
	pull_radius = range_m if him.in_reach() and hidden_left <= 0.0 and him.global_position.y < 4.0 else 0.0
