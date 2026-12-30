class_name KitThiefTuning
extends Resource
## An elite that takes one of Taln's plates and comes back with it on the next
## run (KitThief, P2-163, spec v2.74). Values live in data/tuning/kits/kit_thief_tuning.tres.

## Off: nobody takes anything from him, and nobody comes back.
@export var on: bool = false
## Which of them have hands for it, and what each kind may be called (KitText.THIEVES).
@export var names: Dictionary[StringName, PackedStringArray] = {}
## A blow has to take so much for a plate to come loose.
@export_range(0.0, 60.0, 0.5) var least: float = 0.0

@export_group("Until it is brought down")
## How long the plate is on its way, from him to it or back, and how high it goes.
@export_range(0.05, 3.0, 0.05, "suffix:s") var flies: float = 0.5
@export_range(0.0, 10.0, 0.1, "suffix:m") var flies_high: float = 0.0
## What a blow takes off him, times this, while he wears that plate over the other: until he goes down.
@export_range(0.1, 1.0, 0.05) var takes: float = 1.0

@export_group("The next run")
## The so-manieth wave it comes with, beside whoever else does.
@export_range(1, 30) var with_wave: int = 1
## So much more Health for each run it got out of, and how many of those count.
@export_range(0.0, 2.0, 0.05) var tougher_each: float = 0.0
@export_range(1, 9) var times_most: int = 1
## It waits so much of the time others do before it leaps again.
@export_range(0.1, 1.0, 0.05) var hurry: float = 1.0

@export_group("It gets away")
## At the end of a run that he Holds: how long it ducks, how far and how high it leaps, and for how long.
@export_range(0.0, 3.0, 0.05, "suffix:s") var ducks: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var leaps_far: float = 0.0
@export_range(0.0, 30.0, 0.5, "suffix:m") var leaps_high: float = 0.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var leaps_for: float = 1.0
