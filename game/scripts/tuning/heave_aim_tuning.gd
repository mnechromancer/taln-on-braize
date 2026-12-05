class_name HeaveAimTuning
extends Resource
## Heave's aim (spec v1.13 #12): a tap lands at the cursor within reach; a
## hold opens the aim view, where the mouse (or right stick) turns the throw
## and moves the landing nearer or farther, past reach into the overcharge.
## Placeholders until Meteor's next playtest.

## The nearest a throw lands; a cursor closer than this throws this far.
@export_range(0.0, 20.0, 0.1, "suffix:m") var min_reach: float = 0.0

@export_group("Steering")
## Turn per pixel of horizontal mouse motion in the aim view.
@export_range(0.0, 2.0, 0.01, "suffix:°/px") var yaw_per_px: float = 0.0
## Landing distance per pixel of vertical mouse motion (up is farther).
@export_range(0.0, 1.0, 0.005, "suffix:m/px") var reach_per_px: float = 0.0
## The right stick's turn and reach rates in the aim view.
@export_range(0.0, 720.0, 1.0, "suffix:°/s") var stick_yaw_rate: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var stick_reach_rate: float = 0.0

@export_group("Arc")
## Dots drawn along the predicted flight.
@export_range(2, 128, 1) var arc_dots: int = 2
## Each dot's size.
@export_range(0.01, 1.0, 0.01, "suffix:m") var arc_dot_size: float = 0.1
## Palette roles: a plain throw, and one past reach (the overcharge).
@export var plain_role: StringName = &"bone"
@export var overcharge_role: StringName = &"voidlight_rim"
