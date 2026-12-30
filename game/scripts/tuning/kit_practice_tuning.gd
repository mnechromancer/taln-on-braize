class_name KitPracticeTuning
extends Resource
## Practice on the four-kit run (P2-147, spec v2.61, KitPractice).

## False: the start screen has no such row.
@export var on: bool = true
## Whoever he picks comes on a road, about this far from him.
@export_range(5.0, 60.0, 0.5, "suffix:m") var far: float = 19.0
## And he begins this far from the Well for them, on a road.
@export_range(12.0, 100.0, 0.5, "suffix:m") var from_well: float = 34.0
## Seconds after the last of them before there are new ones.
@export_range(0.0, 20.0, 0.1, "suffix:s") var again: float = 2.2
## The same after a Fortress or a Thunderclast, whose fall takes longer.
@export_range(0.0, 30.0, 0.1, "suffix:s") var again_stone: float = 5.0
## He begins this far from one of those.
@export_range(5.0, 60.0, 0.5, "suffix:m") var stone_far: float = 24.0
## And a Thunderclast gets up by itself after so long.
@export_range(0.0, 200.0, 1.0, "suffix:s") var kneels: float = 25.0
## A Fortress and a Thunderclast have this many times what the run's tuning gives them, on
## every map: about what they have at his first stations (P2-152).
@export_range(0.05, 3.0, 0.05) var stones: float = 1.0
## This many times the Health they have at the start of a run.
@export_range(0.1, 10.0, 0.05) var tougher: float = 1.0
## So many of a kind at once, by its id. One of anybody else.
@export var many: Dictionary[StringName, int] = {}
## And so many walkers with them.
@export var walkers: Dictionary[StringName, int] = {}
## Who is in a crowd beside its walkers.
@export_range(0, 50, 1) var crowd_runners: int = 0
@export_range(0, 20, 1) var crowd_slingers: int = 0
@export_range(0, 10, 1) var crowd_brutes: int = 0
## A crowd is gone once there are no more than this many.
@export_range(0, 20, 1) var crowd_left: int = 0

@export_group("After a Well that closed")
## So often somebody has to have brought him down for the end screen to name them.
@export var due_downs: int = 1
