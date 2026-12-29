class_name KitRamTuning
extends KitClastTuning
## How the body of the Thunderclast that runs moves (P2-85, spec v1.99), and how
## big it is. What it does is KitChargeTuning's.

## What stands in the way of a blow, and of him.
@export_range(0.5, 10.0, 0.1, "suffix:m") var radius: float = 0.5
@export_range(1.0, 20.0, 0.1, "suffix:m") var height: float = 1.0
## The model is drawn this many times its size.
@export_range(0.1, 5.0, 0.01) var big: float = 1.0
## How fast it turns on the spot.
@export_range(0.0, 20.0, 0.1, "suffix:rad/s") var turns: float = 0.0
@export_group("On its feet")
## Metres to a whole cycle of its legs, walking and running, and how high a foot goes then.
@export_range(0.5, 40.0, 0.1, "suffix:m") var walk_cycle: float = 0.5
@export_range(0.5, 40.0, 0.1, "suffix:m") var run_cycle: float = 0.5
@export_range(0.0, 5.0, 0.05, "suffix:m") var run_high: float = 0.0
## From this speed on it runs.
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var runs_from: float = 0.0
## Running: how far down it goes, its front farther than the rest, and how its body rocks.
@export_range(0.0, 3.0, 0.05, "suffix:m") var run_low: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:rad") var run_down: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:rad") var run_rocks: float = 0.0
@export_group("About to run")
## It leans back so far, its front down so far, and scrapes so often.
@export_range(0.0, 3.0, 0.05, "suffix:m") var wind_back: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:rad") var wind_down: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:Hz") var scrapes: float = 0.0
@export_group("Stuck")
## Its front in the ground: so far tipped, so far down, and how hard it pulls to get out.
@export_range(0.0, 1.5, 0.01, "suffix:rad") var stuck_tips: float = 0.0
@export_range(0.0, 3.0, 0.05, "suffix:m") var stuck_down: float = 0.0
@export_range(0.0, 0.5, 0.01, "suffix:rad") var stuck_pulls: float = 0.0
