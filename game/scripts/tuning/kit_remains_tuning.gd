class_name KitRemainsTuning
extends Resource
## What he leaves on a map of Braize and finds there again (P2-94, spec v2.08).
## Values live in data/tuning/kits/kit_remains_tuning.tres; the defaults here
## are deliberately zero.

## Off: every run finds its map as it was made, and nothing is kept.
@export var on: bool = false
## Nothing lies this near where he starts, and nothing big this near the Well.
@export_range(0.0, 50.0, 0.5, "suffix:m") var off_start: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var off_well: float = 0.0

@export_group("Walls")
## So many of his walls stay, with at least so many stones left at the end.
@export_range(0, 9, 1) var walls_most: int = 0
@export_range(1, 15, 1) var wall_least: int = 1
## One of them comes up again for this share of a new one's stone.
@export_range(0.0, 1.0, 0.05) var wall_share: float = 1.0
## He means one when he looks this near one of its stones.
@export_range(0.0, 10.0, 0.1, "suffix:m") var wall_find: float = 0.0

@export_group("Soldiers")
@export_range(0, 9, 1) var soldiers_most: int = 0
## They get up once he has been this near for so long, with this share of their Health.
@export_range(0.0, 50.0, 0.5, "suffix:m") var wake_near: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var wake_seconds: float = 0.0
@export_range(0.0, 1.0, 0.05) var wake_share: float = 0.0

@export_group("The bush")
## They go for it from this far once he is Plaguebringer, and it makes everybody
## this near ill.
@export_range(0.0, 50.0, 0.5, "suffix:m") var bush_pull: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var bush_radius: float = 0.0
@export_range(0.1, 5.0, 0.05) var bush_size: float = 1.0

@export_group("The Thunderclast's stones")
@export_range(0, 9, 1) var heaps_most: int = 0
## How wide one is, and how far it lies from a road, from another one, and from
## where one of their stones stands.
@export_range(0.0, 10.0, 0.1, "suffix:m") var heap_radius: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var heap_height: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m") var heap_off_road: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m") var heap_apart: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m") var heap_off_stones: float = 0.0
## Earthshaper finds so much stone in one, once a run, this near.
@export_range(0.0, 100.0, 0.5) var heap_stone: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m") var heap_near: float = 0.0

@export_group("What they say")
## This near something he left they may say something about it, so often a run.
@export_range(0.0, 50.0, 0.5, "suffix:m") var talk_near: float = 0.0
@export_range(0, 20, 1) var talks_most: int = 0
## With so many memories given up he doesn't know his own work again.
@export_range(0, 20, 1) var far_given: int = 0
