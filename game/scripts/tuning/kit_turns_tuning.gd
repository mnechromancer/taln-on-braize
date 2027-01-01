class_name KitTurnsTuning
extends Resource
## The rings of stone that turn round the Well (KitTurns, P2-142, spec v2.56).
## Where they are and when they go is in the map's layout (KitRing).

## They shake for so long before they go on, with teeth where a way will be shut.
@export_range(0.0, 20.0, 0.1, "suffix:s") var warns: float = 0.0
## From one place to the next.
@export_range(0.1, 20.0, 0.1, "suffix:s") var seconds: float = 0.1

@export_group("Once it is his")
## It goes when so many of theirs are in its gaps, says so for so long, and then
## not again for a while; the first time a little after its Fortress fell.
@export_range(1, 100, 1) var his_many: int = 1
@export_range(0.0, 20.0, 0.1, "suffix:s") var his_warns: float = 0.0
@export_range(0.0, 120.0, 0.5, "suffix:s") var his_rest: float = 0.0
@export_range(0.0, 120.0, 0.5, "suffix:s") var his_first: float = 0.0

@export_group("Who stands in its way")
## What the end of a stone does to one of theirs, once each time it goes.
@export_range(0.0, 500.0, 1.0) var crush: float = 0.0
@export_range(0.0, 100.0, 0.5) var push: float = 0.0
@export_range(0.0, 100.0, 0.5) var lift: float = 0.0
## He is thrown ahead of it (m/s), and up.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throws: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var throws_up: float = 0.0

@export_group("How it looks")
## How much light is in the cracks of a ring that stands, that is about to go
## and goes, and of one that is his.
@export_range(0.0, 5.0, 0.05) var glow: float = 0.0
@export_range(0.0, 5.0, 0.05) var glow_going: float = 0.0
@export_range(0.0, 5.0, 0.05) var glow_his: float = 0.0
## How far it shakes before it goes (m).
@export_range(0.0, 1.0, 0.01, "suffix:m") var trembles: float = 0.0
## The share of its slabs with a light in the crack round them.
@export_range(0.0, 1.0, 0.01) var veins: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var falls: float = 0.0
