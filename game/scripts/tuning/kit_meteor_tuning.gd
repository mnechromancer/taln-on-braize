class_name KitMeteorTuning
extends Resource
## Meteor on the four-kit run (P2-41, spec v1.54). His speed is the weapon:
## what he does goes by its square. Values live in
## data/tuning/kits/kit_meteor_tuning.tres; the defaults here are zero.

@export_group("Speed")
## A blow at this speed: speed² × damage_share; it reaches radius_base + speed × radius_share.
@export_range(0.0, 1.0, 0.001) var damage_share: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var radius_base: float = 0.0
@export_range(0.0, 2.0, 0.005) var radius_share: float = 0.0
## How much of it one of Braize's stones feels.
@export_range(0.0, 10.0, 0.05) var stone_mult: float = 0.0
## Running into them this much faster than a run: this share of a blow.
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var trample_over: float = 0.0
@export_range(0.0, 2.0, 0.01) var trample_share: float = 0.0

@export_group("Strike")
@export_range(0.0, 100.0, 0.5) var strike_damage: float = 0.0
## Added per m/s he has.
@export_range(0.0, 10.0, 0.05) var strike_speed_damage: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var strike_reach: float = 0.0
@export_range(0.0, 10.0, 0.01, "suffix:s") var strike_interval: float = 0.0
@export_range(0.0, 100.0, 0.5) var strike_stone_damage: float = 0.0

@export_group("Throw")
## His energy: a leap's worth, what he still has, and this much a second wound up.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var leap_speed: float = 0.0
@export_range(0.0, 5000.0, 10.0) var wind_per_second: float = 0.0
@export_range(0.0, 10.0, 0.01, "suffix:s") var wind_after: float = 0.0
@export_range(0.0, 2.0, 0.01) var apex_share: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var apex_least: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var apex_most: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m") var shortest: float = 0.0

@export_group("Landing")
## He slides on with this share of his speed.
@export_range(0.0, 1.0, 0.01) var keep: float = 0.0
## Pressed again this soon after he lands, he keeps this much more of it.
@export_range(0.0, 2.0, 0.01, "suffix:s") var clean_window: float = 0.0
@export_range(0.0, 1.0, 0.01) var clean_keep: float = 0.0
## So many times in a run it is said in words that he did, then only shown.
@export_range(0, 20) var kept_said: int = 0
@export_range(0.0, 100.0, 0.5) var push_base: float = 0.0
@export_range(0.0, 10.0, 0.01) var push_share: float = 0.0
@export_range(0.0, 1.0, 0.005, "suffix:s") var stop_most: float = 0.0

@export_group("Coming off a stone")
## Faster than a run by this he bounces; slower he stops.
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var bounce_over: float = 0.0
@export_range(0.0, 3.0, 0.01) var bounce_keep: float = 0.0
@export_range(0.0, 3.0, 0.01) var bounce_edge_keep: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var bounce_up: float = 0.0
@export_range(0.0, 2.0, 0.01) var bounce_up_share: float = 0.0
## The throw's button down as he hits: he hangs there, at this pace, this long at most.
@export_range(0.0, 1.0, 0.01) var catch_pace: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var catch_seconds: float = 0.0
@export_range(0.0, 3.0, 0.01) var catch_keep: float = 0.0
## Off his own wall he goes this much faster, and it flies the other way.
@export_range(0.0, 3.0, 0.01) var bank_keep: float = 0.0

@export_group("Cairn")
@export_range(0.0, 60.0, 0.1, "suffix:s") var cairn_cooldown: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var cairn_seconds: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var cairn_range: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var cairn_pull: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var cairn_burst_radius: float = 0.0
@export_range(0.0, 5.0, 0.05) var cairn_burst_share: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var cairn_up: float = 0.0
@export_range(0.0, 2.0, 0.01) var cairn_up_share: float = 0.0
@export_range(0.0, 2.0, 0.01) var cairn_along_share: float = 0.0

@export_group("Out of the ground")
## A drop with Shift held goes in at full speed and comes out with this much more.
@export_range(0.0, 5.0, 0.05) var breach_damage: float = 0.0
@export_range(0.0, 5.0, 0.05) var breach_radius: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var breach_up: float = 0.0

@export_group("On its own")
## A stone falls on the crowd that matters most near him.
@export_range(0.0, 60.0, 0.1, "suffix:s") var auto_interval: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var auto_range: float = 0.0
@export_range(0.0, 1000.0, 0.5) var auto_damage: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var auto_radius: float = 0.0
## How hard it throws them aside and up.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var auto_push: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var auto_lift: float = 0.0
