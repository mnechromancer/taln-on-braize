class_name KitMusicTuning
extends Resource
## How loud each part of the four-kit run's music is and what brings it in
## (P2-87, spec v2.01). Every part is made about as loud as the others, so these
## are the mix. Placeholders until Jamison has heard it.

## Over everything (dB), with the Music row as the game comes.
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var master_db: float = -14.0
## Each part's own level (dB). One that isn't here is at 0.
@export var levels: Dictionary[StringName, float] = {}

@export_group("Theirs")
## Under everything, and on Roshar, where the ground isn't theirs.
@export_range(0.0, 1.0, 0.05) var ground: float = 0.8
@export_range(0.0, 1.0, 0.05) var ground_past: float = 0.4
## How far off they count, and how many are the first beat and all of it.
@export_range(5.0, 200.0, 1.0, "suffix:m") var crowd_reach: float = 38.0
@export_range(0.0, 200.0, 1.0) var crowd_from: float = 2.0
@export_range(1.0, 300.0, 1.0) var crowd_full: float = 34.0
## The Thunderclast on its feet, and on its knees.
@export_range(0.0, 1.0, 0.05) var clast_up: float = 1.0
@export_range(0.0, 1.0, 0.05) var clast_kneels: float = 0.3

@export_group("His kits")
## The one in his hand while nothing happens, and while he strikes.
@export_range(0.0, 1.0, 0.05) var hand_least: float = 0.5
@export_range(0.0, 1.0, 0.05) var hand_most: float = 1.0
## The others he has, under it.
@export_range(0.0, 1.0, 0.05) var others: float = 0.22
## So much of that for each one he breaks, and how long all of it takes to go.
@export_range(0.0, 1.0, 0.005) var heat_each: float = 0.05
@export_range(0.5, 60.0, 0.5, "suffix:s") var heat_lasts: float = 9.0

@export_group("The ten notes")
## While they fight, in a quiet spell, and before and after a run.
@export_range(0.0, 1.0, 0.05) var tune_fight: float = 0.3
@export_range(0.0, 1.0, 0.05) var tune_quiet: float = 1.0
@export_range(0.0, 1.0, 0.05) var tune_menu: float = 0.8
## A note he has just been told of is this loud for so long.
@export_range(0.0, 2.0, 0.05) var fresh: float = 1.4
@export_range(0.0, 60.0, 0.5, "suffix:s") var fresh_for: float = 16.5
## Whose memory each of the nine is, in the order they sound. Told, it is there;
## given up, it is gone. The tenth is his own, his name.
@export var notes: Array[StringName] = []
## These sound with another's.
@export var with: Dictionary[StringName, StringName] = {}
@export var his: StringName = &"name"
## Where each of the ten stands: its beat of ten, and how far over the first one
## (semitones). As in TUNE in art/sound/music/src/music.js.
@export var beats: PackedFloat32Array = [0.0, 1.0, 1.5, 3.0, 4.0, 5.0, 5.5, 7.0, 8.0, 9.0]
@export var steps: PackedInt32Array = [0, 3, 5, 7, 5, 3, 0, -2, -5, 0]

@export_group("Coming and going")
## How long a part takes to come all the way and to go again.
@export_range(0.05, 20.0, 0.05, "suffix:s") var comes: float = 1.6
@export_range(0.05, 20.0, 0.05, "suffix:s") var goes: float = 3.0
## The kit in his hand: at once, as it changes.
@export_range(0.05, 20.0, 0.05, "suffix:s") var hand_comes: float = 0.25
## A note, as he looks at what he could give up.
@export_range(0.05, 20.0, 0.05, "suffix:s") var looks: float = 0.3
## All of it while they talk, and in the pause.
@export_range(0.0, 1.0, 0.05) var talk_share: float = 0.45
@export_range(0.0, 1.0, 0.05) var paused_share: float = 0.5
@export_range(100.0, 20000.0, 10.0, "suffix:Hz") var paused_cutoff: float = 900.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var share_fade: float = 0.5


func gain(part: StringName) -> float:
	return db_to_linear(levels.get(part, 0.0))
