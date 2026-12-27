class_name KitAutoTuning
extends Resource
## How the kits he has put away choose, and how they stay out of his way
## (P2-50, spec v1.65). What each does and how often is in its own tuning.

@export_group("What he sees")
## Half as wide as the strip he aims along is at his feet, and what each metre adds.
@export_range(0.0, 20.0, 0.05, "suffix:m") var lane_half: float = 0.0
@export_range(0.0, 2.0, 0.01) var lane_spread: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:m") var lane_far: float = 0.0
## So long after a shot, whoever is in front of him is still his.
@export_range(0.0, 60.0, 0.1, "suffix:s") var aim_seconds: float = 0.0
## Where his camera stands: this far behind him, this far to either side.
@export_range(0.0, 30.0, 0.1, "suffix:m") var camera_back: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var camera_half: float = 0.0
## No wall in front of him nearer than this: with a kit that shoots, and with another.
@export_range(0.0, 100.0, 0.5, "suffix:m") var clear_shooting: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var clear_else: float = 0.0
## Behind him, for whoever comes at his back.
@export_range(0.0, 100.0, 0.5, "suffix:m") var back_range: float = 0.0
## This near he counts as beset.
@export_range(0.0, 100.0, 0.5, "suffix:m") var close: float = 0.0

@export_group("Whom they go for")
## Everybody counts 1. More for each of these, and less for whoever he shoots at.
@export_range(0.0, 100.0, 0.1) var worth_near_well: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:m") var well_range: float = 0.0
@export_range(0.0, 100.0, 0.1) var worth_behind: float = 0.0
@export_range(0.0, 100.0, 0.1) var worth_close: float = 0.0
@export_range(0.0, 100.0, 0.1) var worth_thrower: float = 0.0
@export_range(0.0, 100.0, 0.1) var worth_big: float = 0.0
@export_range(0.0, 100.0, 0.1) var less_aimed_at: float = 0.0
## A stone or spores wait for a crowd worth more than this together.
@export_range(0.0, 1000.0, 0.5) var least_worth: float = 0.0

@export_group("His army beside him")
## With another kit in his hand they walk this far to either side of him.
@export_range(0.0, 30.0, 0.1, "suffix:m") var flank: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var flank_gap: float = 0.0
## Nearer than this in front of him, they keep out of the strip he aims along.
@export_range(0.0, 100.0, 0.5, "suffix:m") var keep_out: float = 0.0
## They step this far out of a blow's circle.
@export_range(0.0, 30.0, 0.1, "suffix:m") var dodge: float = 0.0
