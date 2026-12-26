class_name KitTowerTuning
extends Resource
## One kind of Earthshaper's towers on the four-kit run (P2-41).
## Values live in data/tuning/kits/; the defaults here are zero.

@export_group("Tower")
@export_range(0.0, 10000.0, 0.01) var cost: float = 0.0
@export_range(0.0, 10000.0, 0.01) var hp: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var height: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var reach: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var interval: float = 0.0
@export_range(0.0, 10000.0, 0.01) var damage: float = 0.0
## How wide its blow is.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var width: float = 0.0
## They go at this pace, for this long.
@export_range(0.0, 20.0, 0.01) var slow: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var slow_seconds: float = 0.0
