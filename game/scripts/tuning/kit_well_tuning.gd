class_name KitWellTuning
extends Resource
## How the Well looks on the four-kit run (KitWell, P2-140, spec v2.54). Values live in
## data/tuning/kits/kit_well_tuning.tres.

## Off: nine plain blocks round the pool, whatever is left of it.
@export var on: bool = false

@export_group("One of the nine goes dark")
## It burns in their light for so long, and is dark after so much longer.
@export_range(0.0, 5.0, 0.05, "suffix:s") var burns: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var fades: float = 0.0
## It leans so much farther out from then on and stands so much lower, after so long.
@export_range(0.0, 60.0, 0.5, "suffix:°") var leans: float = 0.0
@export_range(0.0, 2.0, 0.05, "suffix:m") var sinks: float = 0.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var gives: float = 1.0
@export_range(0, 60, 1) var dust: int = 0
@export_range(0.0, 2.0, 0.05) var shake: float = 0.0
## The next one goes that long after it at the earliest.
@export_range(0.0, 5.0, 0.05, "suffix:s") var gap: float = 0.0
## He hears it that long after the blow, or both would be one sound.
@export_range(0.0, 2.0, 0.05, "suffix:s") var heard_after: float = 0.0

@export_group("The stones")
## That much of the ground's color, with the light in it and without: dark, so that the light shows.
@export_range(0.0, 1.0, 0.05) var own: float = 0.0
@export_range(0.0, 1.0, 0.05) var own_dark: float = 0.0
## And how much of the lamp's light on it comes back, with the light in it and without.
@export_range(0.0, 1.0, 0.05) var takes: float = 0.0
@export_range(0.0, 1.0, 0.05) var takes_dark: float = 0.0
## One in his way is cut down to so high.
@export_range(0.0, 5.0, 0.1, "suffix:m") var foot: float = 0.0
## How much light is in the ones that still have it, and how fast it goes up them.
@export_range(0.0, 1.0, 0.05) var lit: float = 0.0
@export_range(0.0, 5.0, 0.1) var beat: float = 0.0
