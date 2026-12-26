class_name KitUnitTuning
extends Resource
## One kind of whoever fights beside Taln on the four-kit run (P2-41).
## Values live in data/tuning/kits/; the defaults here are zero.

@export_group("Who")
@export_range(0.0, 10000.0, 0.01) var cost: float = 0.0
## Raised at once.
@export_range(0, 1000, 1) var count: int = 0
## Its row in the line, 0 in front.
@export_range(0, 1000, 1) var row: int = 0
## How many of it, against the others, an army should have.
@export_range(0, 1000, 1) var share: int = 0

@export_group("Body")
@export_range(0.0, 10000.0, 0.01) var hp: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var speed: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var height: float = 0.0
## They go for it from this near.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var pull: float = 0.0
@export var climbs: bool = false

@export_group("Blow")
@export_range(0.0, 10000.0, 0.01) var damage: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var interval: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var reach: float = 0.0
## How far from its place it goes after someone.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var roam: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var push: float = 0.0
@export var throws: bool = false
@export_range(0.0, 1000.0, 0.01, "suffix:m") var throw_radius: float = 0.0
