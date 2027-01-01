class_name KitRanksTuning
extends Resource
## How his army thinks (KitRanks; P2-162, spec v2.73).

## Off: as before, whoever is nearest, and nobody looks after himself.
@export var on: bool = true
@export_range(0.05, 5.0, 0.01, "suffix:s") var thinks_every: float = 0.05

@export_group("Whom they go for")
## So much farther off one of theirs counts for each soldier who goes for it already.
@export_range(0.0, 100.0, 0.1, "suffix:m") var crowded: float = 0.0
## A big one is the shields' first: so much nearer it counts for them, and so
## much farther for the hounds.
@export_range(0.0, 100.0, 0.1, "suffix:m") var big_shield: float = 0.0
@export_range(0.0, 100.0, 0.1, "suffix:m") var big_hound: float = 0.0

@export_group("What a sling throws at")
## A place where one of their stones comes down already is worth so much less.
@export_range(0.0, 100.0, 0.1, "suffix:m") var shot_near: float = 0.0
@export_range(0.0, 100.0, 0.1) var shot_less: float = 0.0
## What a big one, one who throws, and one near the Well are worth more.
@export_range(0.0, 100.0, 0.1) var shot_big: float = 0.0
@export_range(0.0, 100.0, 0.1) var shot_thrower: float = 0.0
@export_range(0.0, 100.0, 0.1) var shot_well: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:m") var near_well: float = 0.0

@export_group("Shields before him")
## From how far off one is somebody to step before, how far from him, and how
## far off they have to be from where he aims with another kit in his hand.
@export_range(0.0, 200.0, 0.5, "suffix:m") var cover_from: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var cover: float = 0.0
@export_range(0.0, 3.2, 0.01, "suffix:rad") var cover_lane: float = 0.0
## Those who guard the Well: a big one this near it, and how far they go before it.
@export_range(0.0, 200.0, 0.5, "suffix:m") var well_from: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var well_out: float = 0.0

@export_group("The badly hurt")
## Under this share of his Health one goes to a lantern, and stays until this one.
@export_range(0.0, 1.0, 0.01) var hurt: float = 0.0
@export_range(0.0, 1.0, 0.01) var whole: float = 0.0
## How far off a lantern may be, and how close to it they kneel.
@export_range(0.0, 200.0, 0.5, "suffix:m") var lamp: float = 0.0
## How far from its place for one that he has placed.
@export_range(0.0, 200.0, 0.5, "suffix:m") var lamp_placed: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var lamp_near: float = 0.0

@export_group("Out from under a stone")
## So long before it comes down they step aside, and so far past its ring.
@export_range(0.0, 10.0, 0.05, "suffix:s") var steps_at: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:m") var steps_past: float = 0.0

@export_group("What Toa'uma says")
## After how many of each he says something about it.
@export_range(0, 100, 1) var says_mended: int = 0
@export_range(0, 100, 1) var says_covered: int = 0
