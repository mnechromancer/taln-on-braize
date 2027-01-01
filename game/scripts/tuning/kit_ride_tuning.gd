class_name KitRideTuning
extends Resource
## Up on a Thunderclast that walks (KitRide, P2-146, spec v2.60).

## false: it is a stone like any other to stand on, as before.
@export var on: bool = false

@export_group("Up there")
## So long until it throws him off, and for the last of that it shakes.
@export_range(0.5, 60.0, 0.1, "suffix:s") var holds: float = 0.5
@export_range(0.1, 10.0, 0.1, "suffix:s") var shakes: float = 0.1
## Whatever hurts it meanwhile hurts it so many times as much.
@export_range(1.0, 10.0, 0.05) var takes: float = 1.0
## He keeps so far from the edge of it, unless he leaves.
@export_range(0.0, 3.0, 0.05, "suffix:m") var edge: float = 0.0

@export_group("Getting there and off")
## Coming up through it from under the map hurts it, and throws him so fast onto it.
@export_range(0.0, 1000.0, 1.0) var through: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var through_up: float = 0.0
## It throws him off, unhurt: up, and away from its middle.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throws_up: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throws_out: float = 0.0
## One that runs into something with him on it: he goes on, over its front.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var flings_on: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var flings_up: float = 0.0

@export_group("What it does goes where he looks")
## It does its next thing so long after he got on, at the latest.
@export_range(0.0, 20.0, 0.1, "suffix:s") var hurries: float = 0.0
## What a stone it throws then does to each of theirs where it comes down, and
## how hard it pushes them.
@export_range(0.0, 1000.0, 1.0) var throw_damage: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throw_push: float = 0.0
## One that runs goes so far, and turns so far off its road for him.
@export_range(0.0, 100.0, 0.5, "suffix:m") var dash: float = 0.0
@export_range(0.0, 180.0, 1.0, "suffix:°") var turns_deg: float = 0.0
