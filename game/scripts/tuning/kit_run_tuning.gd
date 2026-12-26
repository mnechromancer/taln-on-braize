class_name KitRunTuning
extends Resource
## The four-kit run (P2-41, spec v1.54): its waves, its stones, the Well, and
## how the kits come in. Values live in data/tuning/kits/kit_run_tuning.tres;
## the defaults here are deliberately zero.

@export_group("Waves")
@export_range(0.0, 60.0, 0.5, "suffix:s") var first_wave: float = 0.0
@export_range(0.0, 120.0, 0.5, "suffix:s") var wave_interval: float = 0.0
## Walkers down each road: this many, more every wave, up to a most.
@export_range(0.0, 100.0, 0.5) var walkers: float = 0.0
@export_range(0.0, 10.0, 0.05) var walkers_per_wave: float = 0.0
@export_range(0, 200, 1) var walkers_most: int = 0
## Runners come every second wave, on the busier road, from this one on.
@export_range(0, 100, 1) var runners_from: int = 0
@export_range(0.0, 100.0, 0.5) var runners: float = 0.0
@export_range(0.0, 10.0, 0.05) var runners_per_wave: float = 0.0
## Slingers from this wave on (two of every three), and two at a time from that one.
@export_range(0, 100, 1) var slingers_from: int = 0
@export_range(0, 100, 1) var slingers_pair_from: int = 0
## A brute every third wave from this one on, and on both roads from that one.
@export_range(0, 100, 1) var brutes_from: int = 0
@export_range(0, 100, 1) var brutes_both_from: int = 0
## Each wave has this much more Health than the one before (a share).
@export_range(0.0, 1.0, 0.005) var tougher_per_wave: float = 0.0
## Most of them alive at once: past it a wave waits.
@export_range(0, 2000, 1) var most_alive: int = 0
## How near they come before they go for Taln.
@export_range(0.0, 100.0, 0.5, "suffix:m") var taln_pull: float = 0.0

@export_group("The Well")
@export_range(0.0, 1000.0, 1.0) var well_health: float = 0.0
## Who comes this near is gone, and costs the Well this much.
@export_range(0.0, 50.0, 0.5, "suffix:m") var well_radius: float = 0.0
@export_range(0.0, 100.0, 0.5) var well_cost: float = 0.0
@export_range(0.0, 100.0, 0.5) var well_cost_big: float = 0.0
## Mass from which one counts as big, there and for the kits.
@export_range(0.0, 100.0, 0.5) var big_mass: float = 0.0

@export_group("Guards")
## The Well's own: this many a road with every wave, up to a most.
@export_range(0, 20, 1) var guards: int = 0
@export_range(0, 50, 1) var guards_most: int = 0

@export_group("Outposts")
@export_range(0.0, 100000.0, 10.0) var outpost_health: float = 0.0
@export_range(0.0, 60.0, 0.05, "suffix:s") var outpost_throw_interval: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:m") var outpost_range: float = 0.0
@export_range(0.0, 1000.0, 0.5) var outpost_stone_damage: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var outpost_stone_radius: float = 0.0

@export_group("The breaker")
@export_range(0.0, 100000.0, 10.0) var breaker_health: float = 0.0
## Outposts and breaker have this many times as much when he starts with all four kits.
@export_range(1.0, 10.0, 0.1) var everything_health: float = 1.0
## It strikes the ground: every so often, sooner once it walks, after a warning.
@export_range(0.0, 60.0, 0.1, "suffix:s") var slam_interval: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var slam_interval_walking: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var slam_warning: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var slam_range: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var slam_radius: float = 0.0
@export_range(0.0, 1000.0, 0.5) var slam_damage: float = 0.0
@export_range(0.0, 1000.0, 0.5) var slam_ally_damage: float = 0.0
## It gets up at this share of its Health and walks to the Well at this speed.
@export_range(0.0, 1.0, 0.01) var rises_at: float = 0.0
@export_range(0.0, 20.0, 0.05, "suffix:m/s") var walk_speed: float = 0.0
## What stands in its way while it walks loses this much a second.
@export_range(0.0, 1000.0, 1.0, "suffix:/s") var tread_damage: float = 0.0

@export_group("Slingers' stones")
@export_range(0.0, 1000.0, 0.5) var sling_damage: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var sling_radius: float = 0.0

@export_group("How the kits come in")
## Light (one a kill, more for a big one) for the next ability: the first
## costs this much, each one after this much more, up to a most.
@export_range(0.0, 1000.0, 1.0) var light_first: float = 0.0
@export_range(0.0, 1000.0, 1.0) var light_more: float = 0.0
@export_range(0.0, 1000.0, 1.0) var light_most: float = 0.0
@export_range(0.0, 100.0, 0.5) var light_big: float = 0.0
## Nothing new this soon after the last new thing (seconds of play).
@export_range(0.0, 600.0, 1.0, "suffix:s") var quiet: float = 0.0
## Nor another kit this soon after the last one.
@export_range(0.0, 600.0, 1.0, "suffix:s") var kit_gap: float = 0.0
## And after this long without an outpost down he gets one anyway.
@export_range(0.0, 900.0, 5.0, "suffix:s") var kit_latest: float = 0.0
## A kit's step up: this much harder (a share), this many at most.
@export_range(0.0, 5.0, 0.05) var step_power: float = 0.0
@export_range(0, 20, 1) var steps_most: int = 0
