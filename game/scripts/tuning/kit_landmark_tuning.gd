class_name KitLandmarkTuning
extends Resource
## What stands far behind a map of Braize, and the first look at it (P2-96,
## spec v2.10). Values live in data/tuning/kits/kit_landmark_tuning.tres.

@export_group("How it looks")
## How high up it the ground's light goes, and what the air leaves of it.
@export_range(1.0, 80.0, 0.5, "suffix:m") var foot: float = 1.0
@export_range(0.0, 1.0, 0.01) var air: float = 0.0
## How bright its own lights are, and how much of that falls on its stone.
@export_range(0.0, 4.0, 0.05) var shines: float = 0.0
@export_range(0.0, 4.0, 0.05) var falls: float = 0.0

@export_group("A light that goes out")
## After the last blow: how long until it begins, how long it takes, how much it flares first.
@export_range(0.0, 5.0, 0.05, "suffix:s") var waits: float = 0.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var takes: float = 1.0
@export_range(0.0, 4.0, 0.05) var flare: float = 0.0

@export_group("The first look")
## The first time he is on a map he is shown it: how long, then how long the way down to him.
@export_range(0.0, 10.0, 0.1, "suffix:s") var look_seconds: float = 0.0
@export_range(0.0, 5.0, 0.1, "suffix:s") var down_seconds: float = 0.0
## From where: before the map's far end, how high, and how far it goes on in that time.
@export var look_from: Vector2 = Vector2.ZERO
@export_range(0.0, 60.0, 0.5, "suffix:m") var look_moves: float = 0.0
## The way down to him and up from him goes over what stands on the map: this much
## of the whole way higher in the middle.
@export_range(0.0, 1.0, 0.01) var look_over: float = 0.0
## At what height of it.
@export_range(0.0, 80.0, 0.5, "suffix:m") var look_at_height: float = 0.0
## One that goes round the map: from how far behind the middle, how high, how far
## round the camera turns before it looks up the map, and how long that takes.
@export var round_from: Vector2 = Vector2.ZERO
@export_range(0.0, 360.0, 1.0, "suffix:°") var round_turns: float = 0.0
@export_range(0.1, 12.0, 0.1, "suffix:s") var round_seconds: float = 1.0

@export_group("Beside a menu")
## The start screen's picture: from where behind him (right, up, back), and how
## long the way down to him is once he begins.
@export var title_from: Vector3 = Vector3.ZERO
@export_range(0.1, 5.0, 0.1, "suffix:s") var title_seconds: float = 1.0
## Where it stands beside a menu, from the picture's middle (0) to its right edge (1),
## and how long the camera takes to turn there after the last look.
@export_range(0.0, 1.0, 0.01) var beside: float = 0.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var beside_seconds: float = 1.0

@export_group("The last look")
## When a run is over: how long he sees them fall, how long the way up is, how long he looks.
@export_range(0.0, 5.0, 0.1, "suffix:s") var last_waits: float = 0.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var up_seconds: float = 1.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var last_seconds: float = 0.0
