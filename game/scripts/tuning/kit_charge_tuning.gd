class_name KitChargeTuning
extends Resource
## What the Thunderclast that runs does on the four-kit run (P2-85, spec v1.99):
## how it picks a lane, runs down it, whom it throws aside, and how long it is
## stuck after what. Values live in data/tuning/kits/kit_charge_tuning.tres; the
## defaults here are deliberately zero.

@export_group("Before it runs")
## It waits so long between two runs.
@export_range(0.0, 60.0, 0.1, "suffix:s") var waits: float = 0.0
## It runs for whoever is so near it, and for him this often if he is one of them.
@export_range(0.0, 100.0, 0.5, "suffix:m") var sees: float = 0.0
@export_range(0.0, 1.0, 0.05) var for_him: float = 0.0
## The lane is on the ground this long, and follows whoever it is after for the
## first part of that.
@export_range(0.0, 10.0, 0.05, "suffix:s") var warns: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var follows: float = 0.0
@export_group("The lane")
@export_range(0.0, 20.0, 0.1, "suffix:m") var wide: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:m") var longest: float = 0.0
## No shorter than this, or it doesn't run that way.
@export_range(0.0, 50.0, 0.5, "suffix:m") var shortest: float = 0.0
## It goes this far past whoever it runs for.
@export_range(0.0, 50.0, 0.5, "suffix:m") var past: float = 0.0
## How far from where it lay it goes while it doesn't walk for the Well yet.
@export_range(0.0, 200.0, 0.5, "suffix:m") var from_home: float = 0.0
@export_group("Running")
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var speed: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:m/s²") var gets_going: float = 0.0
## What it does to him, to those of his and to its own, and how it throws them.
@export_range(0.0, 1000.0, 1.0) var damage: float = 0.0
@export_range(0.0, 1000.0, 1.0) var ally_damage: float = 0.0
@export_range(0.0, 1000.0, 1.0) var own_damage: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var throws_aside: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var throws_up: float = 0.0
@export_group("Stuck")
## So long after a run into nothing, into high ground, and into something of his:
## a wall, a pillar, or him coming the other way.
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck_ledge: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck_met: float = 0.0
## What a hit on it counts for then.
@export_range(1.0, 5.0, 0.05) var takes: float = 1.0
## What his wall does to it, and he does, thrown at it so fast at least while it
## runs at him: this many times what his landing would.
@export_range(0.0, 1000.0, 1.0) var wall_damage: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var head_on_speed: float = 0.0
@export_range(0.0, 10.0, 0.05) var head_on: float = 0.0
@export_group("On its way to the Well")
## It walks this share as fast as the other one and runs a piece of the road this
## often, so far (times the map's walk_pace), and is stuck for so long.
@export_range(0.0, 2.0, 0.05) var walks: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var waits_walking: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var dash: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck_walking: float = 0.0
