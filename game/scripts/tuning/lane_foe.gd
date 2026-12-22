class_name LaneFoe
extends Resource
## An enemy that joins the lane map's waves beside the walkers (P2-33, spec
## v1.27), and the setup that answers it. How many come and when is in
## LaneTuning.wave_plan; what each does to structures is on its SwarmType.
## Values live in data/tuning/lane_tuning.tres.

@export var type: SwarmType
## It starts this long after its wave, and its number walks out over spread seconds.
@export_range(0.0, 60.0, 0.5, "suffix:s") var lag: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var spread: float = 0.0
## What one of them takes off the Well when it gets there.
@export_range(0.0, 1000.0, 1.0) var well_damage: float = 0.0
## The setup that answers it: its bare spots are marked before the wave.
@export var answer: SetupSpot.Kind = SetupSpot.Kind.TOWER
