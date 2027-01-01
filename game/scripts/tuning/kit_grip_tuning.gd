class_name KitGripTuning
extends Resource
## What the Thunderclast that comes up out of the ground does on the four-kit run
## (P2-86, spec v2.00): how long it stands, how it follows somebody under the
## ground, when it closes, whom it hurts, and how long it is stuck after what.
## Values live in data/tuning/kits/kit_grip_tuning.tres; the defaults here are
## deliberately zero.

@export_group("Before it goes")
## It stands open so long between two times, and takes so long to go into the ground.
@export_range(0.0, 60.0, 0.1, "suffix:s") var waits: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var sinks: float = 0.0
## It goes for whoever is so near it, and for him this often if he is one of them.
@export_range(0.0, 100.0, 0.5, "suffix:m") var sees: float = 0.0
@export_range(0.0, 1.0, 0.05) var for_him: float = 0.0
@export_group("Under the ground")
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var pace: float = 0.0
## Its ring stays where it is once its middle is so near him, or after so long.
@export_range(0.0, 20.0, 0.1, "suffix:m") var near: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var follows: float = 0.0
## How far from where it lay it goes while it doesn't walk for the Well yet.
@export_range(0.0, 200.0, 0.5, "suffix:m") var from_home: float = 0.0
@export_group("The ring")
@export_range(0.0, 20.0, 0.1, "suffix:m") var wide: float = 0.0
## The ring stays where it is so long, then the fingers come up and close in so long.
@export_range(0.0, 10.0, 0.05, "suffix:s") var warns: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var closes: float = 0.0
## Higher up than this it closes under him.
@export_range(0.0, 20.0, 0.1, "suffix:m") var over_it: float = 0.0
## What it does to him, to those of his and to its own, and how it throws them.
@export_range(0.0, 1000.0, 1.0) var damage: float = 0.0
@export_range(0.0, 1000.0, 1.0) var ally_damage: float = 0.0
@export_range(0.0, 1000.0, 1.0) var own_damage: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var throws_out: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var throws_up: float = 0.0
@export_group("Stuck")
## So long after it has closed on nothing or on somebody, and on something that is
## hard: a wall, a tower, a pillar, his giant.
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck_met: float = 0.0
## What a hit on it counts for then, and while it lies open.
@export_range(1.0, 5.0, 0.05) var takes: float = 1.0
@export_range(1.0, 5.0, 0.05) var takes_open: float = 1.0
## What a wall or a tower in it does to it.
@export_range(0.0, 1000.0, 1.0) var wall_damage: float = 0.0
@export_group("Broken open")
## He comes up from under the map in the middle of it: what that does to it, how
## long it lies open, and how fast he goes up out of it.
@export_range(0.0, 1000.0, 1.0) var burst: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var lies_open: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var burst_up: float = 0.0
## Or he comes down in it from above while it closes, so fast at least and so
## long after at most: this many times what his landing does.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var palm_speed: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var palm_after: float = 0.0
@export_range(0.0, 10.0, 0.05) var palm: float = 0.0
@export_group("On its way to the Well")
## It stands so long, goes so far along its road (times the map's walk_pace), and
## is stuck for so long.
@export_range(0.0, 60.0, 0.1, "suffix:s") var waits_walking: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var dash: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck_walking: float = 0.0
