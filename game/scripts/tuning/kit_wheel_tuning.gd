class_name KitWheelTuning
extends Resource
## The Fortress whose nine stones go round it on the four-kit run (P2-91, spec
## v2.05): how far out they go and how fast, what they do to whoever is in their
## way, when they close in or fly out, and how long they are stuck after what.
## Values live in data/tuning/kits/kit_wheel_tuning.tres; the defaults here are
## deliberately zero.

@export_group("Round it")
## How far out they go, to their middles, and how wide and high each is there.
@export_range(0.0, 20.0, 0.1, "suffix:m") var ring: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var wide: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var high: float = 0.0
## Radians a second, whole and with nothing left. Fewer of them go faster.
@export_range(0.0, 5.0, 0.01) var slow: float = 0.0
@export_range(0.0, 5.0, 0.01) var fast: float = 0.0
## While they have marked the ground, this share of it.
@export_range(0.0, 2.0, 0.05) var marks_pace: float = 0.0
## One goes up so high for its own people, once they are so near, and so fast.
@export_range(0.0, 10.0, 0.1, "suffix:m") var lets_through: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var sees_own: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var lifts: float = 0.0
## Above this it goes over whoever is there.
@export_range(0.0, 5.0, 0.05, "suffix:m") var clears: float = 0.0
## What one does to him and to those of his, how it throws them, and how long before the next one can.
@export_range(0.0, 1000.0, 1.0) var damage: float = 0.0
@export_range(0.0, 1000.0, 1.0) var ally_damage: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var throws: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var throws_up: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var again: float = 0.0
@export_group("In and out")
## So long they go round between two times, and so long the ground is marked.
@export_range(0.0, 60.0, 0.1, "suffix:s") var goes_round: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var warns: float = 0.0
## In: so near the middle they close, and nobody may be nearer than this.
@export_range(0.0, 20.0, 0.1, "suffix:m") var closed: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var in_reach: float = 0.0
## Out: so far they fly, and nobody may be between these two.
@export_range(0.0, 30.0, 0.1, "suffix:m") var flown: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var out_from: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var out_to: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:m/s") var flies: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var comes_back: float = 0.0
## What either does to him and to those of his, and how it throws them. Higher up than this it doesn't reach.
@export_range(0.0, 1000.0, 1.0) var strikes: float = 0.0
@export_range(0.0, 1000.0, 1.0) var strikes_allies: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var flings: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var flings_up: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var over_it: float = 0.0
## Then they stand still for so long, with every eye of it open.
@export_range(0.0, 20.0, 0.1, "suffix:s") var stands: float = 0.0
## He is told what they do if he is so near.
@export_range(0.0, 100.0, 1.0, "suffix:m") var told_near: float = 0.0
@export_group("Stuck")
## So long a wall or a tower keeps them, and his giant; the next one can't for so long.
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var stuck_giant: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var free_for: float = 0.0
## What that does to it, what a hit counts for as long, and what the tower or the giant pays.
@export_range(0.0, 1000.0, 1.0) var wall_damage: float = 0.0
@export_range(1.0, 5.0, 0.05) var takes: float = 1.0
@export_range(0.0, 1000.0, 1.0) var giant_pays: float = 0.0
@export_group("Meteor into one of them")
## So fast at least; it does this many times what his landing does, and they go the other way.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var knock_speed: float = 0.0
@export_range(0.0, 10.0, 0.05) var knock: float = 0.0
@export_group("How it looks")
## How far one stands off the ground, how much it goes up and down there, and how far it leans the way it goes.
@export_range(0.0, 5.0, 0.05, "suffix:m") var off_ground: float = 0.0
## Between the camera and him only this much of one is drawn, from the ground up.
@export_range(0.0, 5.0, 0.05, "suffix:m") var point: float = 0.0
@export_range(0.0, 2.0, 0.01, "suffix:m") var bobs: float = 0.0
@export_range(0.0, 1.0, 0.01) var leans: float = 0.0
@export_range(0.0, 1.0, 0.01) var shakes: float = 0.0
## Through the sight nothing of them is drawn nearer the eye than this.
@export_range(0.0, 20.0, 0.1, "suffix:m") var eye_room: float = 0.0
