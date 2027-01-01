class_name KitMomentTuning
extends Resource
## What a run is remembered by (P2-139, spec v2.53, KitMoment). Values live in
## data/tuning/kits/kit_moment_tuning.tres.

## Off: nothing is filmed.
@export var on: bool = false

@export_group("Film")
## One picture of it, in pixels, and how many of them there are in a row and in all.
@export var cell: Vector2i = Vector2i.ONE
@export_range(1, 16, 1) var in_a_row: int = 1
@export_range(1, 64, 1) var frames: int = 1
## So many a second are taken, and so many shown: fewer is slower than it was.
@export_range(1.0, 60.0, 1.0) var taken: float = 1.0
@export_range(1.0, 60.0, 1.0) var shown: float = 1.0
## Its last picture stays for that long before it begins again.
@export_range(0.0, 5.0, 0.1, "suffix:s") var rests: float = 0.0
## It goes on for that long after the blow.
@export_range(0.0, 5.0, 0.1, "suffix:s") var after: float = 0.0
## A Fortress takes longer to come down.
@export_range(0.0, 5.0, 0.1, "suffix:s") var after_fort: float = 0.0
## One with fewer pictures than this is none.
@export_range(1, 64, 1) var least: int = 1
## A picture with so many lines gives one pixel of the film for one of its own; twice as
## many, one for two by two.
@export_range(100, 2000, 10) var lines: int = 100
## How far down the picture its middle is, where he isn't in it.
@export_range(0.0, 1.0, 0.01) var low: float = 0.5
## How fast it goes after him, a second.
@export_range(0.0, 30.0, 0.5) var follows: float = 0.0

@export_group("What counts")
## What each kind of blow is worth for each of them it struck, and how many it has to strike.
@export var worth: Dictionary[StringName, float] = {}
@export var many: Dictionary[StringName, int] = {}
## A Fortress that falls is worth as much as so many under a landing.
@export_range(0.0, 100.0, 0.5) var fort: float = 0.0
## It is a film only from as near as that, and its middle is so high.
@export_range(0.0, 200.0, 1.0, "suffix:m") var fort_near: float = 0.0
@export_range(0.0, 20.0, 0.5, "suffix:m") var fort_middle: float = 0.0
