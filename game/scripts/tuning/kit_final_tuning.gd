class_name KitFinalTuning
extends Resource
## The Final Desolation (P2-177, spec v2.88, KitFinal): Braize without an end. Values live
## in data/tuning/kits/kit_final_tuning.tres; the defaults here are deliberately zero.

@export var on: bool = false

@export_group("Each place")
## What has to come down there, one number for each of his nine stations: 0 any one Fortress,
## 1 the Thunderclast, which kneels from the start.
@export var goals: PackedInt32Array = []
## How many of them come, how much they take and how much their stones take against that
## station's own numbers, as he begins.
@export var crowds: PackedFloat32Array = []
@export var toughers: PackedFloat32Array = []
@export var stones: PackedFloat32Array = []
## So much more of each for every place behind him, on top of the one before.
@export var crowd_grows: float = 0.0
## And never more than so many times as many, however far he is: the rest is in how tough
## they are, or a computer can't follow.
@export var crowd_grows_most: float = 99.0
@export var tougher_grows: float = 0.0
@export var stones_grow: float = 0.0
## Waves he has behind him at the first place, and so many more at each after it, up to most.
@export var waves: int = 0
@export var waves_more: int = 0
@export var waves_most: int = 0
@export_range(0.1, 1.0, 0.05) var wave_wait: float = 1.0
@export_range(1, 20, 1) var near_waves: int = 1

## As hard for everybody, whatever he has set (PlaySettings.hard).
@export_range(0, 2, 1) var hard: int = 1
## What one of them takes off the Well, against a run like any other.
@export var toll: float = 1.0
## Fused come too, from this place on: the first after so long, another one every so often,
## so many at once, with so many lights and one more for every so many places.
@export_range(0, 50, 1) var fused_from: int = 0
@export var fused_first: float = 0.0
@export var fused_every: float = 0.0
@export_range(0, 6, 1) var fused_most: int = 0
@export_range(1, 9, 1) var fused_lights: int = 1
@export_range(1, 9, 1) var fused_lights_most: int = 1
@export_range(1, 20, 1) var fused_lights_after: int = 1
## How far from the Well one comes in.
@export var fused_off: float = 0.0

@export_group("The years")
## So many years go by in a second of it.
@export var years_a_second: float = 0.0

@export_group("Between two places")
## He picks one of so many, and the Well gets so much back anyway.
@export_range(1, 5, 1) var offers: int = 1
@export_range(0.0, 1.0, 0.01) var well_back: float = 0.0
## Or so much, if he picks that.
@export_range(0.0, 1.0, 0.01) var well_more: float = 0.0

@export_group("Will you break?")
## He picks one of so many to go on without.
@export_range(1, 5, 1) var asks: int = 1
## Those that did at least so much come first (P2-181): what he never uses is no price.
@export_range(0, 500, 1) var asks_from: int = 1
## No press counts for so long: he was in a fight a moment ago.
@export var waits: float = 0.0
## The Well has so much then, every one of them so near it is gone, the next wave comes
## after so long, and a Thunderclast that stood there strikes again after so long.
@export_range(0.0, 1.0, 0.01) var well_again: float = 0.0
@export var clears: float = 0.0
@export var rests: float = 0.0
@export var blow_after: float = 0.0
