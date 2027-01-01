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
## Who is near the Well (P2-61): counted this far out. He is told once they would
## take so much off it, all together, and he is farther away than this, not
## sooner than so long after the last time.
@export_range(0.0, 200.0, 1.0, "suffix:m") var watch_range: float = 0.0
@export_range(0.0, 100.0, 0.5) var watch_cost: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:m") var watch_far: float = 0.0
@export_range(0.0, 120.0, 1.0, "suffix:s") var watch_again: float = 0.0
## The line at the top says to get them away from the Well: for so many points near it, or
## for half of watch_cost if somebody has got in within so many seconds.
@export_range(0.0, 100.0, 0.5) var watch_crowd: float = 0.0
@export_range(0.0, 20.0, 0.5, "suffix:s") var watch_since_in: float = 0.0
## In so many of his first runs the number for how fast he is has its unit.
@export_range(0, 50, 1) var speed_told: int = 0
## The Thunderclast walks and has less than this left to the Well: all of it is at stake.
@export_range(0.0, 200.0, 1.0, "suffix:m") var watch_stone: float = 0.0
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
## Where the Fortress is, or the Thunderclast (KitGoalMark): shown so long when
## it is new, and again once he hasn't struck it for so long, unless he is as near.
@export_range(0.0, 120.0, 0.5, "suffix:s") var goal_told: float = 0.0
@export_range(0.0, 600.0, 1.0, "suffix:s") var goal_idle: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:m") var goal_near: float = 0.0
## Outposts and breaker have this many times as much when he starts with all four kits.
@export_range(1.0, 10.0, 0.1) var everything_health: float = 1.0
## How hard he has set it (PlaySettings.hard: easier, as it was, harder): so much of a
## blow counts, so many of them come, so many of the Well's guards, so much Health what is
## made of stone has.
@export var hard_taken: PackedFloat32Array = [1.0, 1.0, 1.0]
@export var hard_crowd: PackedFloat32Array = [1.0, 1.0, 1.0]
@export var hard_guards: PackedFloat32Array = [1.0, 1.0, 1.0]
@export var hard_stones: PackedFloat32Array = [1.0, 1.0, 1.0]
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
## Or by itself, this long after it could first be hurt, down to that share
## (P2-52); 0 for never.
@export_range(0.0, 1200.0, 5.0, "suffix:s") var kneels_most: float = 0.0
## The HUD counts these last seconds down.
@export_range(0.0, 300.0, 5.0, "suffix:s") var kneels_told: float = 0.0
@export_range(0.0, 20.0, 0.05, "suffix:m/s") var walk_speed: float = 0.0
## What stands in its way while it walks loses this much a second.
@export_range(0.0, 1000.0, 1.0, "suffix:/s") var tread_damage: float = 0.0
## At the Well it strikes it: so many blows make a whole one dark (P2-145);
## 0: it is dark as soon as it gets there.
@export_range(0, 9, 1) var stone_blows: int = 0
## The first one comes so long after it got there, each other one so long after
## the last, and for so long before each it draws back.
@export_range(0.0, 20.0, 0.1, "suffix:s") var stone_first_blow: float = 0.0
@export_range(0.1, 20.0, 0.1, "suffix:s") var stone_every: float = 1.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var stone_winds: float = 0.1

@export_group("Slingers' stones")
@export_range(0.0, 1000.0, 0.5) var sling_damage: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var sling_radius: float = 0.0

@export_group("What comes when")
## When he gets something new (P2-43, spec v1.57). AS_THEY_COME: by light, quiet
## seconds apart, also in a fight (v1.54 #9). BETWEEN_WAVES: waves come in sets,
## and he gets one new thing in the quiet spell after each. WHEN_ASKED: light
## fills, and F gives him one of two when he wants it.
enum Comes { AS_THEY_COME, BETWEEN_WAVES, WHEN_ASKED }
## How many kits a run has. ONE_MORE_EACH_TIME: two in his first run, and one
## more for every run he has Held.
enum Many { ALL_FOUR, TWO, ONE_MORE_EACH_TIME }
@export var comes: Comes = Comes.AS_THEY_COME
@export var many: Many = Many.ALL_FOUR
## BETWEEN_WAVES: waves in a set, and how long after its last the next set comes.
@export_range(1, 20, 1) var set_waves: int = 1
@export_range(0.0, 120.0, 0.5, "suffix:s") var set_interval: float = 0.0
## The same wait while the breaker kneels and can be hurt: his time to go for it (P2-52).
@export_range(0.0, 120.0, 0.5, "suffix:s") var set_interval_open: float = 0.0
## How many walkers and runners the sets have, against a wave without sets; the
## last goes for every set after it.
@export var set_sizes: PackedFloat32Array = []
## The quiet spell begins this long after a set's last wave at the earliest,
## once fewer than so many of them are so near him, or at the latest then.
@export_range(0.0, 60.0, 0.5, "suffix:s") var spell_after: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var spell_near: float = 0.0
@export_range(0, 100, 1) var spell_few: int = 0
@export_range(0.0, 60.0, 0.5, "suffix:s") var spell_latest: float = 0.0
## A run with one, two, three and four kits: how many come at him, and the
## Health of the outposts and the breaker, against what is written below.
@export var waves_by_kits: PackedFloat32Array = []
@export var stones_by_kits: PackedFloat32Array = []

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
