class_name KitAnswerTuning
extends Resource
## How many of them come by how his last runs went (KitAnswer, P2-159, spec v2.70).

## false: as many as ever, whatever he does.
@export var on: bool = false
## A run went well if he Held it with at least so much left in the Well (a share)
## and didn't go down more often than this.
@export_range(0.0, 1.0, 0.01) var well_from: float = 1.0
@export_range(0, 20, 1) var downs_most: int = 0
## After each one so many times as many come, and after so many in a row it stays
## like that.
@export_range(1.0, 3.0, 0.01) var grows: float = 1.0
@export_range(0, 20, 1) var steps_most: int = 0
## And in free play so many steps fewer than the first time, at most.
@export_range(0, 20, 1) var steps_least: int = 0
## Held with less than this in the Well: one step fewer.
@export_range(0.0, 1.0, 0.01) var well_under: float = 0.0
## So many steps fewer after a Well that closed, or one where they were as many as
## the first time.
@export_range(0, 20, 1) var closed_takes: int = 0
## They say something about it once this wave is on its way.
@export_range(1, 60, 1) var says_at_wave: int = 1
