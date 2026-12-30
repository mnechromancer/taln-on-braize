class_name KitWearTuning
extends Resource
## What blows take off Taln on the four-kit run (KitWear, P2-134, spec v2.48).
## Values live in data/tuning/kits/kit_wear_tuning.tres.

## Off: he looks the same however long he has been at it.
@export var on: bool = false
## After so much taken without going down, something comes off him: the first
## number for the first body of the model, the next for the next.
@export var after: Array[float] = []

## One of them may say something about it within so long, and so long after he is whole again.
@export_range(0.0, 60.0, 0.5, "suffix:s") var said_within: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var whole_after: float = 0.0

@export_group("What comes off")
## How fast it flies: away from whatever struck him, to the side it was on, up, and this share of his own way.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var out: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var aside: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var up: float = 0.0
@export_range(0.0, 1.0, 0.05) var along: float = 0.0
## How much it turns on the way (radians a second, at most).
@export_range(0.0, 30.0, 0.1) var turns: float = 0.0
## How much of its own color it has without light on it.
@export_range(0.0, 1.0, 0.05) var shows: float = 0.0
## How long it lies there, and how long it takes to be gone.
@export_range(0.0, 120.0, 0.5, "suffix:s") var lies: float = 0.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var goes: float = 1.0
## Dust where it was.
@export_range(0, 60) var dust: int = 0
