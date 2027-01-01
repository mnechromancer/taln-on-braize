class_name KitHitsTuning
extends Resource
## What a blow of his own looks like on the four-kit run (KitHits, P2-175, spec
## v2.86). Values live in data/tuning/kits/kit_hits_tuning.tres.

## Off: a thorn and a bolt are a thin line with a few sparks at its end, as before.
@export var on: bool = false

@export_group("What he shoots")
## How wide its line is, by what it is: thorn, thorn_full, bolt.
@export var wide: Dictionary[StringName, float] = {}
## How far back the line reaches, and how long it stays once it has struck.
@export_range(0.5, 40.0, 0.5, "suffix:m") var tail: float = 1.0
@export_range(0.02, 1.0, 0.01, "suffix:s") var fades: float = 0.02
## A bolt goes this far from side to side, once in this many metres, with so many that
## branch off, this long, and is there for so long.
@export_range(0.0, 2.0, 0.01, "suffix:m") var zag: float = 0.0
@export_range(0.5, 6.0, 0.1, "suffix:m") var zag_every: float = 0.5
@export_range(0, 6) var forks: int = 0
@export_range(0.0, 4.0, 0.1, "suffix:m") var fork_long: float = 0.0
@export_range(0.02, 1.0, 0.01, "suffix:s") var bolt_seconds: float = 0.02
## The thorn itself: as long as this, and this share of it wide.
@export_range(0.1, 3.0, 0.05, "suffix:m") var thorn_long: float = 0.1
@export_range(0.02, 0.5, 0.01) var thorn_thick: float = 0.02
## Its three leaves, in lengths of it, and how far it turns for each metre it goes.
@export_range(0.0, 1.0, 0.01) var thorn_leaf: float = 0.0
@export_range(0.0, 4.0, 0.1, "suffix:rad") var thorn_turns: float = 0.0
## A full one is so many times as big.
@export_range(1.0, 4.0, 0.1) var full_times: float = 1.0
## Light at his hand as it goes.
@export_range(0.0, 3.0, 0.05, "suffix:m") var hand: float = 0.0
## Where that hand is seen: beside him, and over the ground.
@export_range(0.0, 2.0, 0.05, "suffix:m") var hand_beside: float = 0.0
@export_range(0.0, 2.5, 0.05, "suffix:m") var hand_high: float = 0.0

@export_group("Where it strikes")
## How wide the light is there, by the blow.
@export var stars: Dictionary[StringName, float] = {}
@export_range(0.02, 1.0, 0.01, "suffix:s") var star_seconds: float = 0.02
## So many times as wide if they go down, and if a kit did it by itself.
@export_range(1.0, 4.0, 0.05) var down_times: float = 1.0
@export_range(0.0, 1.0, 0.05) var alone_times: float = 0.0
## And so much more for each step a kit hits harder, for so many steps (P2-183).
@export_range(0.0, 1.0, 0.01) var step_times: float = 0.0
@export_range(0, 9, 1) var steps_most: int = 0
## One blow shows it at so many of them at most.
@export_range(1, 20) var stars_most: int = 1
## So many bits fly on the way the blow went, this fast.
@export var bits: Dictionary[StringName, int] = {}
@export_range(0.0, 30.0, 0.5, "suffix:m/s") var bits_speed: float = 0.0
@export_range(1.0, 90.0, 1.0, "suffix:°") var bits_spread: float = 1.0

@export_group("What stays in them")
## A thorn is seen in whoever it struck for so long, while they are ill and up.
@export_range(0.0, 20.0, 0.5, "suffix:s") var stays: float = 0.0
@export_range(0.05, 2.0, 0.05, "suffix:m") var stays_long: float = 0.05

@export_group("His fist")
## The crescent: how far round it goes to each side, how much of its reach is empty inside,
## how it leans, by turns to one side and the other, and how far its end is up (below 0: down).
@export_range(10.0, 170.0, 1.0, "suffix:°") var arc: float = 10.0
@export_range(0.0, 0.95, 0.01) var arc_inside: float = 0.0
@export_range(0.0, 80.0, 1.0, "suffix:°") var arc_leans: float = 0.0
@export_range(-60.0, 60.0, 1.0, "suffix:°") var arc_up: float = 0.0
@export_range(0.2, 2.0, 0.01, "suffix:m") var arc_high: float = 0.2
## Seconds for the fist to go round, and until all of it is gone after that.
@export var arc_seconds: Vector2 = Vector2(0.01, 0.01)

@export_group("His spikes")
## Chips of stone that fly up where each one comes out, and how wide the ground breaks there.
@export_range(0, 30) var spike_chips: int = 0
@export_range(0.0, 4.0, 0.1, "suffix:m") var spike_breaks: float = 0.0

@export_group("What he raises and pushes")
## Dust for each metre of its foot as something comes up, as it slides, and as it stops hard;
## how fast it goes up each time (metres a second), how big a cloud is, and for how long.
@export var dust: Dictionary[StringName, float] = {}
@export var dust_up: Dictionary[StringName, float] = {}
@export var dust_wide: Vector2 = Vector2.ONE
@export_range(0.1, 4.0, 0.05, "suffix:s") var dust_seconds: float = 0.1
## How light it is: Braize's, and by day.
@export var dust_light: Vector2 = Vector2.ZERO
## A wall on its way leaves dust every so many metres, and the ground open behind it.
@export_range(0.2, 5.0, 0.1, "suffix:m") var slide_every: float = 0.2
@export_range(0.0, 1.0, 0.05) var slide_opens: float = 0.0
## Whoever it crushed: this much more shaking for each, up to so much.
@export var crush_shakes: Vector2 = Vector2.ZERO
## Bits that go in to a Cairn from the edge of where they hear it, all the time.
@export_range(0, 200) var draws: int = 0
## The smallest and the largest stone of it (m).
@export var draws_size: Vector2 = Vector2.ZERO
@export_range(0.0, 60.0, 0.5, "suffix:m/s²") var draws_in: float = 0.0
## Somebody who comes up for him: how high the light goes, and how wide it is.
@export var comes: Vector2 = Vector2.ZERO

@export_group("Whom his army goes for")
## The mark over the one his bolt has marked: how wide, and how high over the head.
@export_range(0.0, 3.0, 0.05, "suffix:m") var mark_wide: float = 0.0
@export_range(0.0, 3.0, 0.05, "suffix:m") var mark_over: float = 0.0
