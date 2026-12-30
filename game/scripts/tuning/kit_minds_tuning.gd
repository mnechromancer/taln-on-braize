class_name KitMindsTuning
extends Resource
## What the crowd does about Taln himself (KitMinds, P2-161, spec v2.72).

## false: whoever is near goes straight at him, and that is all, as before.
@export var on: bool = false
## They look round so often.
@export_range(0.02, 2.0, 0.01, "suffix:s") var thinks_every: float = 0.1
## None of it for somebody who stands higher than this: they can't touch him there.
@export_range(0.0, 20.0, 0.1, "suffix:m") var too_high: float = 2.0

@export_group("Close in")
## So many at once go right up to him; whoever is closer than bites does anyway.
@export_range(0, 50, 1) var first: int = 99
@export_range(0.0, 10.0, 0.1, "suffix:m") var bites: float = 0.0
## The others stand round him this far off, so many in a ring, the next ring this much
## farther out. Whoever is farther from him than sees doesn't care about him.
@export_range(0.0, 20.0, 0.1, "suffix:m") var waits: float = 4.0
@export_range(1, 60, 1) var in_a_ring: int = 12
@export_range(0.0, 10.0, 0.1, "suffix:m") var next_ring: float = 1.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var sees: float = 9.0
## The ring is told in so many sides, and one with more than so many on it sends some
## over to the next: this far round, in radians.
@export_range(3, 24, 1) var sides: int = 8
@export_range(0, 20, 1) var crowded: int = 2
@export_range(0.0, 3.0, 0.05) var goes_round: float = 0.7

@export_group("Jump")
## From this station on (0 is the first), and in every other run. -1: never.
@export_range(-1, 20, 1) var jumps_from: int = -1
## One of those round him crouches so often, a share sooner for each step of KitAnswer.
@export_range(0.1, 60.0, 0.1, "suffix:s") var jump_every: float = 3.0
@export_range(0.1, 1.0, 0.01) var jump_quicker: float = 1.0
## So many of them at once.
@export_range(1, 20, 1) var jump_at_once: int = 1
## From this far off, and no farther.
@export_range(0.0, 20.0, 0.1, "suffix:m") var jump_least: float = 2.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var jump_most: float = 7.0
## Behind the camera only one in so many tries (a share).
@export_range(0.0, 1.0, 0.01) var jump_unseen: float = 0.2
## How long it crouches, how long its ring still goes with him, and how much of his
## way it reckons with.
@export_range(0.0, 5.0, 0.01, "suffix:s") var crouch: float = 0.5
@export_range(0.0, 5.0, 0.01, "suffix:s") var crouch_follows: float = 0.25
@export_range(0.0, 2.0, 0.01) var jump_leads: float = 0.5
@export_range(0.05, 5.0, 0.01, "suffix:s") var jump_seconds: float = 0.4
@export_range(0.0, 10.0, 0.1, "suffix:m") var jump_height: float = 1.5
## What it strikes where it comes down, and what that takes off him and off what is his.
@export_range(0.1, 10.0, 0.05, "suffix:m") var jump_radius: float = 1.0
@export_range(0.0, 100.0, 0.5) var jump_taln: float = 0.0
@export_range(0.0, 500.0, 0.5) var jump_others: float = 0.0
## Then it is down for so long, and a blow counts so many times.
@export_range(0.0, 10.0, 0.05, "suffix:s") var open: float = 0.8
@export_range(1.0, 10.0, 0.1) var open_hurt: float = 1.0

@export_group("Pack")
## From this station on, and in every other run. -1: never.
@export_range(-1, 20, 1) var pack_from: int = -1
## Not before this wave, and then so often some runners turn round for him.
@export_range(1, 60, 1) var pack_wave: int = 1
@export_range(1.0, 300.0, 0.5, "suffix:s") var pack_every: float = 20.0
## So many, from between these; fewer than the least of them don't.
@export_range(1, 40, 1) var pack_most: int = 4
@export_range(1, 40, 1) var pack_least: int = 3
@export_range(0.0, 100.0, 0.5, "suffix:m") var pack_near: float = 10.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var pack_far: float = 30.0
## They give up after so long. Side by side they run this far apart.
@export_range(0.0, 60.0, 0.5, "suffix:s") var pack_seconds: float = 8.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var pack_apart: float = 1.4

@export_group("Throw")
## From this station on, and in every other run. -1: never.
@export_range(-1, 20, 1) var leads_from: int = -1
## A stone for him comes down where he will be if he goes on like that: this share of
## the way, and no more than so far.
@export_range(0.0, 2.0, 0.01) var throw_leads: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var throw_leads_most: float = 0.0

@export_group("Talk")
## They say something about it once so many have stood round him for so long, from so
## many jumps that hit him on, and from so many packs on.
@export_range(1, 60, 1) var says_round: int = 8
@export_range(0.0, 60.0, 0.5, "suffix:s") var says_after: float = 4.0
@export_range(1, 20, 1) var says_hits: int = 1
@export_range(1, 20, 1) var says_packs: int = 1
