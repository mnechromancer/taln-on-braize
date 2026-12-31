class_name KitFusedTuning
extends Resource
## The Fused of the Desolations on Roshar (P2-173, spec v2.84; KitFused).

@export_group("Their lights")
## While one is lit: how many times its damage a blow does, and how much of its
## Health it gets back in a second with all of them lit.
@export var lit_share: float = 0.4
@export var heals: float = 0.035
## Seconds without a light after a blow with something it hasn't met: it doesn't
## heal then.
@export var heals_after: float = 1.6
## With none left: for how long, how many times a blow's damage, and how fast it
## gets them back afterwards, one after the other, one fewer each time.
@export var open: float = 8.0
@export var open_hurt: float = 2.4
@export var fewest: int = 2
## Seconds between two lights that go out: one long blow is one light.
@export var apart: float = 0.25

@export_group("Its lights go to him")
## Once it is down: up so fast and so far apart, there for so long and each so much longer
## than the one before, then to him, faster and faster; and the ring round him at the end.
@export var home_wide: float = 0.6
@export var home_up: float = 0.0
@export var home_apart: float = 0.0
@export var home_waits: float = 0.0
@export var home_next: float = 0.0
@export var home_speed: float = 1.0
@export var home_faster: float = 0.0
@export var home_ring: float = 0.0
## How often in a run he is told that it knows that one, and that he may.
@export var again_said: int = 3
@export var again_every: float = 2.5
## He is told of one from so near.
@export var met_near: float = 46.0
@export var toll: float = 30.0

@export_group("Skater")
## How far from him it goes round, and how fast it comes round (radians a second).
@export var skate_ring: float = 13.0
@export var skate_turn: float = 0.75
@export var dash_every: float = 3.6
@export var dash_from: float = 6.0
@export var dash_to: float = 30.0
@export var dash_warns: float = 0.95
@export var dash_follows: float = 0.6
@export var dash_past: float = 9.0
@export var dash_speed: float = 27.0
@export var dash_wide: float = 2.0
@export var dash_taln: float = 24.0
@export var dash_others: float = 45.0
@export var dash_blocks: float = 55.0
@export var dash_throws: float = 9.0
## Stuck in a wall of his, or in a stone.
@export var crashed: float = 2.6
@export var crashed_hurt: float = 1.8

@export_group("Diver")
@export var dive_every: float = 5.0
@export var dive_from: float = 3.0
@export var dive_to: float = 40.0
@export var dive_ducks: float = 0.45
@export var dive_deep: float = 3.4
@export var dive_speed: float = 13.0
@export var dive_least: float = 0.7
@export var comes_warns: float = 0.95
@export var comes_follows: float = 0.5
@export var comes_radius: float = 3.2
@export var comes_taln: float = 28.0
@export var comes_others: float = 55.0
@export var comes_throws: float = 13.0
@export var dazed: float = 1.3
## He is down there with it, this near: he throws it out.
@export var grab_near: float = 4.2
@export var grabbed: float = 3.2

@export_group("Lifter")
@export var hangs: float = 5.6
@export var hangs_off: float = 9.0
@export var lift_every: float = 6.5
@export var lift_from: float = 24.0
@export var lift_warns: float = 1.05
@export var lift_follows: float = 0.55
@export var lift_radius: float = 4.6
@export var lift_taln: float = 12.0
@export var lift_others: float = 40.0
@export var lift_throws: float = 19.0
## After one it has to come down for so long.
@export var stands: float = 4.2
@export var rises: float = 7.0
