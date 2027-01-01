class_name KitFeelTuning
extends Resource
## What he feels of each blow of his own on the four-kit run (KitFeel, P2-148, spec
## v2.62). Values live in data/tuning/kits/kit_feel_tuning.tres.

## Off: only a landing, a wall and what falls shake the view, as before.
@export var on: bool = false

@export_group("The view and the controller shake")
## For the first one it strikes, and more for each one after that (0 to 1 is all there is).
@export var shakes: Dictionary[StringName, float] = {}
@export var each: Dictionary[StringName, float] = {}
## No blow adds more than this.
@export_range(0.0, 1.0, 0.01) var most: float = 0.0
## Nor do they shake the view harder than this together.
@export_range(0.0, 1.0, 0.01) var top: float = 0.0
## A blow so far from him isn't felt any more.
@export_range(1.0, 200.0, 1.0, "suffix:m") var far: float = 1.0

@export_group("Everything stands still for a moment")
@export var stops: Dictionary[StringName, float] = {}

@export_group("The mark in the middle")
## Four strokes round it say that he struck somebody, for so long.
@export_range(0.0, 1.0, 0.01, "suffix:s") var marks: float = 0.0
## And so long if somebody went down.
@export_range(0.0, 1.0, 0.01, "suffix:s") var marks_down: float = 0.0
