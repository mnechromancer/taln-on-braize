class_name KitSoundTuning
extends Resource
## How loud the four-kit run's sounds are, who gives way to whom and how they
## follow what happens (P2-84, spec v1.98). Every file is as loud as the others,
## so these are the mix. Placeholders until Jamison has heard them.

## Each sound's level (dB). One that isn't here is at 0.
@export var levels: Dictionary[StringName, float] = {}
## Over everything.
@export_range(-24.0, 12.0, 0.5, "suffix:dB") var master_db: float = 0.0
## At this distance from Taln a sound is half as loud.
@export_range(5.0, 200.0, 1.0, "suffix:m") var carry: float = 40.0
## This far to the side of Taln a sound is all the way over; how far over
## that is (1: one ear only).
@export_range(1.0, 100.0, 1.0, "suffix:m") var side_distance: float = 22.0
@export_range(0.0, 1.0, 0.05) var side_most: float = 0.7
## Each time it is pitched a little differently, by up to this share.
@export_range(0.0, 0.2, 0.002) var vary: float = 0.01
## And these, which have no note of their own, by this.
@export var loose: Array[StringName] = []
@export_range(0.0, 0.3, 0.005) var vary_loose: float = 0.06

@export_group("Who gives way")
@export_range(4, 64) var voices: int = 28
## The same one again sooner than this is left out (s): its own, or the last.
@export var gaps: Dictionary[StringName, float] = {}
@export_range(0.0, 1.0, 0.005, "suffix:s") var gap: float = 0.04
## So many of one at a time, before its oldest is cut: its own, or the last.
@export var most: Dictionary[StringName, int] = {}
@export_range(1, 16) var most_of_one: int = 3
## When every voice is taken, the one worth least goes. 1 if it isn't here.
@export var worth: Dictionary[StringName, int] = {}
## These quiet what is there all the time, by this share.
@export var ducks: Dictionary[StringName, float] = {}
@export_range(0.05, 5.0, 0.05, "suffix:s") var duck_return: float = 0.7

@export_group("What is there all the time")
## How long one of them takes to come and to go.
@export_range(0.01, 5.0, 0.01, "suffix:s") var bed_fade: float = 0.6
## All of them: how far off he hears them, how many are its full level.
@export_range(5.0, 200.0, 1.0, "suffix:m") var swarm_reach: float = 32.0
@export_range(1.0, 300.0, 1.0) var swarm_full: float = 40.0
## Air past him: from this speed on, all of it at the second.
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var rush_from: float = 9.0
@export_range(1.0, 120.0, 0.5, "suffix:m/s") var rush_full: float = 45.0
## How much higher it is then.
@export_range(1.0, 3.0, 0.05) var rush_pitch: float = 1.45
@export_range(0.0, 1.0, 0.05) var paused_share: float = 0.3
## How much lower everything that goes on is while the world is slow.
@export_range(0.2, 1.0, 0.05) var slow_pitch: float = 0.7
## Under the map nothing higher than this comes through from above.
@export_range(100.0, 20000.0, 10.0, "suffix:Hz") var under_cutoff: float = 620.0
@export_range(0.01, 2.0, 0.01, "suffix:s") var under_fade: float = 0.16

@export_group("What happens")
## A blow that costs him this much is as loud as it gets.
@export_range(1.0, 200.0, 1.0) var hurt_full: float = 25.0
## Deaths of one moment: at most this many are heard, spread over this long.
@export_range(1, 32) var kills_heard: int = 7
@export_range(0.0, 1.0, 0.01, "suffix:s") var kills_spread: float = 0.16
## An ability that takes at least this long to come back says so.
@export_range(0.0, 60.0, 0.5, "suffix:s") var ready_least: float = 3.0
## The Thunderclast gets up when the last Fortress has come down: so long after it.
@export_range(0.0, 10.0, 0.1, "suffix:s") var roars_after: float = 2.4
## Winding up: how much higher it goes over how long.
@export_range(1.0, 3.0, 0.05) var wind_pitch: float = 1.5
@export_range(0.1, 10.0, 0.1, "suffix:s") var wind_full: float = 1.6
## His heart once he has little left: from how loud, and how much faster with nothing left.
@export_range(0.0, 1.0, 0.05) var heart_least: float = 0.5
@export_range(1.0, 3.0, 0.05) var heart_pitch: float = 1.4

@export_group("Voices")
## Syllables a second, and how long each one waits after a comma and a full stop.
@export var pace: Dictionary[StringName, float] = {}
@export_range(0.0, 2.0, 0.01, "suffix:s") var comma: float = 0.16
@export_range(0.0, 2.0, 0.01, "suffix:s") var stop: float = 0.3
## The last syllable of a sentence goes down by this share, that of a question up.
@export_range(0.0, 0.5, 0.01) var falls: float = 0.12
@export_range(0.0, 0.5, 0.01) var asks: float = 0.16
## They leave off this long before their line goes.
@export_range(0.0, 3.0, 0.05, "suffix:s") var leaves_off: float = 0.5


func gain(cue: StringName) -> float:
	return db_to_linear(levels.get(cue, 0.0) + master_db)


## How much of a sound is left this far from Taln.
func at_distance(metres: float) -> float:
	return 1.0 / Vector2(1.0, sqrt(3.0) * metres / carry).length()
