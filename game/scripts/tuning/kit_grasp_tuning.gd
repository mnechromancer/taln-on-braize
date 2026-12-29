class_name KitGraspTuning
extends KitClastTuning
## How the body of the Thunderclast that comes up out of the ground moves (P2-86,
## spec v2.00). What it does is KitGripTuning's. A finger's bends are given from
## its foot up, in radians, toward the middle: its root's, its middle's, its tip's.

## The same as eye_pull, for the eye in its palm: nothing is before that one but him.
@export_range(0.0, 3.0, 0.1, "suffix:m") var palm_pull: float = 0.0
@export_group("Its nine fingers")
## How far from the middle they stand, and in the ring it goes under the ground as.
@export_range(0.0, 20.0, 0.1, "suffix:m") var ring: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var ring_under: float = 0.0
## So much of the tips stands out of the ground there, and how long a finger is.
@export_range(0.0, 5.0, 0.05, "suffix:m") var tips_out: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var long: float = 0.0
## How far the ring turns for each metre it goes.
@export_range(0.0, 1.0, 0.01, "suffix:rad") var turns: float = 0.0
@export var crown: Vector3 = Vector3.ZERO
@export var fist: Vector3 = Vector3.ZERO
@export var open: Vector3 = Vector3.ZERO
## While it is shut it lies like this.
@export var shut: Vector3 = Vector3.ZERO
@export_group("Moving")
## How fast a finger gets to where it is to be: into its crown, into the ground, and thrown open.
@export_range(0.0, 50.0, 0.1) var opens: float = 0.0
@export_range(0.0, 50.0, 0.1) var sinks: float = 0.0
@export_range(0.0, 50.0, 0.1) var flung: float = 0.0
## One after the other: seconds from each to the next.
@export_range(0.0, 1.0, 0.01, "suffix:s") var after_another: float = 0.0
## It drums: so often, and so far.
@export_range(0.0, 5.0, 0.05, "suffix:Hz") var drums: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:rad") var drums_far: float = 0.0
## All of it leans toward whoever it goes for next.
@export_range(0.0, 1.0, 0.01, "suffix:rad") var leans: float = 0.0
## Closed, it shakes to get free.
@export_range(0.0, 0.5, 0.005, "suffix:rad") var shakes: float = 0.0
