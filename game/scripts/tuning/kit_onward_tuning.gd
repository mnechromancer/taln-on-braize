class_name KitOnwardTuning
extends Resource
## A free run that goes on until the Well closes (KitOnward, P2-144, spec v2.58).
## Times count from when a Thunderclast has come down.

## false takes the choice off the start screen.
@export var on: bool = false

@export_group("Between two of them")
## The next wave comes after so long.
@export_range(0.0, 120.0, 0.5, "suffix:s") var rests: float = 0.0
## What is left of it goes into the ground then, and takes so long.
@export_range(0.0, 60.0, 0.5, "suffix:s") var sinks_after: float = 0.0
@export_range(0.1, 20.0, 0.1, "suffix:s") var sinks_in: float = 0.1
## The first Fortress comes up then, the others each so long after the one before.
@export_range(0.0, 60.0, 0.5, "suffix:s") var stands_after: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stands_apart: float = 0.0
## And the next Thunderclast.
@export_range(0.0, 60.0, 0.5, "suffix:s") var clast_after: float = 0.0
## How long one takes from under the ground until it stands.
@export_range(0.1, 20.0, 0.1, "suffix:s") var rises_in: float = 0.1
## Whoever is where one comes up is thrown: up, and away from its middle.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throws_up: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throws_out: float = 0.0
## So many of the Well's nine stones come back after the first, over so many
## seconds, and so many fewer after each one more.
@export_range(0, 9, 1) var well_back: int = 0
@export_range(0, 9, 1) var well_back_less: int = 0
@export_range(0.1, 60.0, 0.5, "suffix:s") var well_back_in: float = 0.1

@export_group("Harder each time")
## The first wave after a fall is as big and as strong as the one of this number
## is in any run, and as so many later for each one more that fell.
@export_range(1, 60, 1) var wave_again: int = 1
@export_range(0, 60, 1) var wave_more: int = 0
## Fortresses and Thunderclast have this much more than the time before (a share).
@export_range(0.0, 5.0, 0.01) var stones_grow: float = 0.0
## And so many more come, against the time before (a share).
@export_range(0.0, 5.0, 0.01) var crowd_grows: float = 0.0
## A kit can go so many steps farther than in another run, each time.
@export_range(0, 10, 1) var steps_more: int = 0
## Which Thunderclasts take turns (KitClast.of), after the map's own.
@export var kinds: Array[StringName] = []
