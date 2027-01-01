class_name KitPairTuning
extends Resource
## What two of his kits do together once he has picked it (P2-182, spec v2.93, KitPair).
## Values live in data/tuning/kits/kit_pair_tuning.tres; the defaults here are
## deliberately zero.

@export var on: bool = false

@export_group("Meteor and Plaguebringer")
## He leaves a cloud where he lands at least that fast, and not again for so long.
@export var sown_from: float = 0.0
@export var sown_rest: float = 0.0
@export var sown_radius: float = 0.0
@export var sown_seconds: float = 0.0

@export_group("Meteor and Earthshaper")
## Whoever is between him and a wall or tower of his when he lands that fast: so far off at
## most, and so many degrees to either side of the way there.
@export var anvil_from: float = 0.0
@export var anvil_reach: float = 0.0
@export_range(0.0, 90.0, 1.0) var anvil_wide: float = 0.0
@export var anvil_damage: float = 0.0
@export var anvil_push: float = 0.0
@export var anvil_lift: float = 0.0
## How many stones one sees a line to, and how wide it is, in metres.
@export var anvil_shows: int = 0
@export var anvil_streak: float = 0.0

@export_group("Meteor and Summoner")
## So many struck by one landing, and hounds come to him, never more of them at once.
@export_range(0, 99, 1) var levy_hits: int = 0
@export_range(0, 9, 1) var levy_hounds: int = 0
@export var levy_seconds: float = 0.0
@export_range(0, 30, 1) var levy_most: int = 0

@export_group("Plaguebringer and Earthshaper")
## How near somebody has to come to a stone of a wall, or past a tower's side, to fall sick.
@export var moss_near: float = 0.0
@export var moss_every: float = 0.0

@export_group("Plaguebringer and Summoner")
## The motes he gets from each who bursts.
@export var gleans: float = 0.0
## How big the light is that goes from one of them to him, in metres.
@export var glean_wide: float = 0.4

@export_group("Earthshaper and Summoner")
## Those who stand by each new tower: how many of which sort, how far from it, how long.
@export var garrison: Dictionary[StringName, int] = {}
@export var garrison_off: float = 0.0
@export var garrison_seconds: float = 0.0
