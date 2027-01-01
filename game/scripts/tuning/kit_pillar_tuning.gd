class_name KitPillarTuning
extends Resource
## A pillar he brings down on the four-kit run (P2-66, spec v1.81): how fast he
## has to come into it, what it does to whoever it falls on, and how long it is
## gone. Values live in data/tuning/kits/kit_pillar_tuning.tres; the defaults
## here are deliberately zero.

## Off: no pillar falls on any map.
@export var on: bool = false
## How fast he comes into it, over the ground.
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var speed: float = 0.0
@export_group("Coming down")
@export_range(0.05, 5.0, 0.05, "suffix:s") var seconds: float = 0.05
## Whom it falls on: this far to each side of it at its foot, what it does to
## them, and to a Fortress or the Thunderclast.
@export_range(0.0, 10.0, 0.1, "suffix:m") var wide: float = 0.0
@export_range(0.0, 1000.0, 1.0) var damage: float = 0.0
@export_range(0.0, 1000.0, 1.0) var stone_damage: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var push: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var lift: float = 0.0
@export_group("Its pieces go on")
## This much farther along the ground, in so many seconds, this far to each side
## where they stop, and what they do to whoever they meet.
@export_range(0.0, 50.0, 0.5, "suffix:m") var rolls: float = 0.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var rolls_for: float = 0.05
@export_range(0.0, 20.0, 0.1, "suffix:m") var rolls_wide: float = 0.0
@export_range(0.0, 1000.0, 1.0) var rolls_damage: float = 0.0
@export_group("Afterwards")
## What is left standing, and how high it is.
@export_range(0.1, 5.0, 0.1, "suffix:m") var stump: float = 0.1
## So long it lies there, then it is gone into the ground and another grows, this fast.
@export_range(0.0, 600.0, 1.0, "suffix:s") var lies: float = 0.0
@export_range(0.05, 20.0, 0.05, "suffix:s") var grows: float = 0.05
## None grows while he is this near.
@export_range(0.0, 20.0, 0.5, "suffix:m") var room: float = 0.0
