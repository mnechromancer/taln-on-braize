class_name LaneSoundTuning
extends Resource
## How loud the lane's sounds are and how they follow what happens (P2-33,
## spec v1.31). Which take of each is art/sound/lane/picks.json's; these are
## the sound page's levels. Placeholders until Jamison has heard them.

## Each sound's own level against a common loudness, and what he adds to it.
@export var levels: Dictionary[StringName, float] = {}
@export var trims: Dictionary[StringName, float] = {}
## Over everything.
@export_range(-24.0, 12.0, 0.5, "suffix:dB") var master_db: float = 0.0
## At this distance from Taln a sound is half as loud.
@export_range(5.0, 200.0, 1.0, "suffix:m") var carry: float = 45.0
## This far to the side of Taln a sound is all the way over; how far over
## that is (1: one ear only).
@export_range(1.0, 100.0, 1.0, "suffix:m") var side_distance: float = 22.0
@export_range(0.0, 1.0, 0.05) var side_most: float = 0.7
## The most played at once; past it the least of them is cut.
@export_range(4, 64) var voices: int = 28

@export_group("Taln")
## Winding up: how loud it starts, seconds to its loudest, how it is pitched.
@export_range(0.0, 1.0, 0.05) var charge_from: float = 0.3
@export_range(0.1, 10.0, 0.1, "suffix:s") var charge_swell: float = 1.6
@export_range(0.2, 2.0, 0.05) var charge_pitch: float = 0.8
## A throw this fast is at its loudest and lowest.
@export_range(1.0, 200.0, 1.0, "suffix:m/s") var throw_speed_full: float = 45.0
## A fall slower than the first makes no sound; at the second it is loudest.
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var land_speed_from: float = 5.0
@export_range(1.0, 60.0, 0.1, "suffix:m/s") var land_speed_full: float = 23.7
## Each enemy a landing hits adds this, at most the second.
@export_range(0.0, 0.2, 0.005) var land_per_hit: float = 0.015
@export_range(0.0, 1.0, 0.05) var land_hits_most: float = 0.25
## A full landing quiets the swarm and the place by this share, for this long.
@export_range(0.0, 1.0, 0.05) var duck_share: float = 0.6
@export_range(0.0, 2.0, 0.05, "suffix:s") var duck_time: float = 0.25
@export_range(0.01, 3.0, 0.05, "suffix:s") var duck_return: float = 0.3
## Being struck is heard at most this often.
@export_range(0.0, 2.0, 0.05, "suffix:s") var hurt_gap: float = 0.15

@export_group("The lane")
## Deaths of one moment: at most this many are heard, spread over this long.
@export_range(1, 32) var kills_heard: int = 8
@export_range(0.0, 1.0, 0.01, "suffix:s") var kills_spread: float = 0.13
## These die lower and louder.
@export var big_types: Array[StringName] = []
@export_range(0.1, 1.0, 0.05) var big_pitch: float = 0.55
@export_range(1.0, 4.0, 0.1) var big_volume: float = 1.4
@export_range(0.0, 2.0, 0.01, "suffix:s") var ally_gap: float = 0.07
@export_range(0.0, 5.0, 0.05, "suffix:s") var well_gap: float = 0.3
## The swarm's own noise: how far off it is heard, and how many are its full level.
@export_range(5.0, 200.0, 1.0, "suffix:m") var swarm_reach: float = 45.0
@export_range(1.0, 300.0, 1.0) var swarm_full: float = 30.0
@export_range(0.5, 3.0, 0.05) var swarm_most: float = 1.25
## The swarm and the place while a menu holds the game, and while the breaker
## falls at the end.
@export_range(0.0, 1.0, 0.05) var paused_share: float = 0.35
@export_range(0.0, 1.0, 0.05) var fall_share: float = 0.35
## Each crack of the breaker is pitched this much lower than the one before.
@export_range(0.0, 0.4, 0.01) var crack_drop: float = 0.14


## A sound's gain before what happened changes it.
func gain(cue: StringName) -> float:
	return db_to_linear(levels.get(cue, 0.0) + trims.get(cue, 0.0) + master_db)


## How much of a sound is left this far from Taln.
func at_distance(metres: float) -> float:
	return 1.0 / Vector2(1.0, sqrt(3.0) * metres / carry).length()
