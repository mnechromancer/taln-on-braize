class_name KitFortTuning
extends Resource
## A Fortress on the four-kit run while it is worn down and when it falls
## (P2-63): how it looks, and what one of its nine stones does when it comes
## down. Its Health and what else it does are the run's.

## Off: the blocks and posts of before (KitDress.outpost).
@export var on: bool = true
## What is left of it between the eye and him isn't drawn where his line of sight goes lower than this (P2-109).
@export_range(0.0, 20.0, 0.1, "suffix:m") var stumps_high: float = 6.0
@export_group("One of its nine comes down")
## Seconds until it lies there, and how far from the Fortress's edge.
@export var comes_down: float = 0.72
@export var lies_out: float = 2.6
## Whom it falls on: how near they stand, and what it does to them.
@export var crush_radius: float = 2.6
@export var crush: float = 40.0
@export_group("Its nine stones")
## Radians a second, each second, that a loose one goes over by.
@export var tips: float = 5.0
## How far over it lies, in radians from where it leaned.
@export var over: float = 1.72
## Seconds it lies there, and seconds until it is gone into the ground.
@export var lies: float = 2.6
@export var sinks: float = 1.6
@export_group("Its two halves")
## How far each has gone over, in radians, when it has nothing left.
@export var apart: float = 0.13
## How far a blow shakes them, in radians, and how fast that is over.
@export var shake: float = 0.03
@export var still_again: float = 5.0
@export_group("What burns in it")
## Whole, and with nothing left.
@export var lit: float = 0.5
@export var lit_worn: float = 1.25
## What is left of it in the stumps of one that fell.
@export var lit_down: float = 0.08
## Share of its slabs with a crack round them when it is nearly down.
@export_range(0.0, 1.0) var veins: float = 0.4
@export_range(0.0, 1.0) var dark: float = 0.2
@export var rim: float = 0.7
@export_group("Over it")
@export var turns: float = 0.35
@export var floats: float = 0.16
@export_group("Down")
## Seconds what fell lies there before it goes into the ground. The stumps stay.
@export var ruin: float = 5.0
## Metres an open eye is drawn before the rocks round it.
@export var eye_pull: float = 0.8
