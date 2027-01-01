class_name KitClastTuning
extends Resource
## How the Thunderclast's body moves on the four-kit run (P2-48). Looks only.

## What stands in the way of a blow, and of him; 0: as big as the stone in the scene.
@export_range(0.0, 10.0, 0.1, "suffix:m") var radius: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var height: float = 0.0
## An arm of it between the eye and him isn't drawn where his line of sight goes lower than this (P2-109).
@export_range(0.0, 20.0, 0.1, "suffix:m") var cut_high: float = 11.0
## Where its eyes are in the straight body, and on which part.
@export var eyes: Array[Vector3] = [Vector3(-0.8, 7.75, 3.3), Vector3(0.8, 7.75, 3.3), Vector3(0.0, 5.6, 2.3)]
@export var eyes_on: Array[StringName] = [&"Head", &"Head", &"Chest"]
## Metres an open eye is drawn before what is round it.
@export var eye_pull: float = 1.2
## Metres its hips go down while it kneels, and seconds to get up.
@export var kneel_down: float = 1.9
@export var rise_seconds: float = 2.2
## How much of its red shows while it is shut.
@export_range(0.0, 1.0) var shut_light: float = 0.12
## Walking: seconds a step (as the run's thumps), how high a foot goes, and how far its weight goes down, over and up.
@export var step_seconds: float = 1.1
@export var step_high: float = 0.9
@export var stoop: float = 0.35
@export var sway: float = 0.35
@export var bob: float = 0.22
## Seconds before a throw that its arm goes back.
@export var wind_seconds: float = 0.8
## How far it tosses itself about to get him off its back (radians).
@export var bucks_far: float = 0.16
## Falling: how much of the end's slow world it leaves out, so it lies still before the end screen.
@export_range(0.0, 1.0) var fall_own_time: float = 0.6
## The light in its chest.
@export var heart_energy: float = 3.0
@export var heart_range: float = 6.0
## How much less light its stone takes than the ground does: it stays the darkest thing on the map.
@export_range(0.0, 1.0) var dark: float = 0.55
## Share of its slabs with a red crack round them.
@export_range(0.0, 1.0) var veins: float = 0.27
@export var wisps: int = 28
## Their light on its edges.
@export var rim: float = 1.1
