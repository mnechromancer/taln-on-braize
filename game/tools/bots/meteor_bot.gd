class_name MeteorBot
extends SliceBot
## Plays Meteor on the slice (P2-20): Heaves (Surge 1) at the pack when one
## is within heave_trigger and Taln is on the ground, putting the cursor on it
## first (Heave aims at the cursor), so Impact lands in the crowd; kites
## wider than the default bot. Any later Surges it took (Skyfall, Spring
## Stone) go off the same way when something is close.

@export var heave_trigger: float = 9.0
@export var min_pack: int = 4


func _ready() -> void:
	super._ready()
	kite_radius = 14.0


func _act_kit(nearest: Vector3, nearest_dist: float, _delta: float) -> void:
	if taln.airborne or nearest == Vector3.INF or nearest_dist > heave_trigger:
		return
	if swarm.query_count_in_radius(nearest, 4.0) < min_pack:
		return
	_face(nearest)
	camera_rig.set_cursor_world(nearest)
	for index in Loadout.SURGE_ACTIONS.size():
		if _cast(index):
			return
