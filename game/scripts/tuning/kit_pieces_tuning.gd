class_name KitPiecesTuning
extends Resource
## How whoever falls breaks apart (KitPieces; P2-167, spec v2.78).

## Off: whoever falls is gone, as before.
@export var on: bool = true
## Bodies that lie broken at once; after that the oldest goes.
@export_range(1, 400, 1) var many: int = 1
## How long the pieces are there, and how much of that they take to go.
@export_range(0.1, 6.0, 0.05, "suffix:s") var seconds: float = 0.1
@export_range(0.05, 3.0, 0.05, "suffix:s") var goes: float = 0.05
@export_range(1.0, 60.0, 0.5, "suffix:m/s²") var gravity: float = 1.0
## How much of the blow each piece takes along, and at most how fast that is.
@export_range(0.0, 2.0, 0.05) var takes: float = 0.0
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var takes_most: float = 0.0
## Apart from each other and up, whatever struck.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var apart: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var up: float = 0.0
## How much of its fall a piece comes up again with.
@export_range(0.0, 0.9, 0.05) var bounces: float = 0.0
## Turns a second at most.
@export_range(0.0, 10.0, 0.1) var spins: float = 0.0
## How long their light is still in them, and how long they are white.
@export_range(0.0, 3.0, 0.05, "suffix:s") var light_lasts: float = 0.0
@export_range(0.0, 0.5, 0.01, "suffix:s") var flash: float = 0.0
