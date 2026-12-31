class_name KitStoryTuning
extends Resource
## Taln's story on the four-kit run (P2-51, spec v1.66): its stations and when
## somebody talks. Values live in data/tuning/kits/kit_story_tuning.tres; the
## defaults here are deliberately zero.

@export var stations: Array[KitStation] = []
## The Desolations before Braize, as he remembers them (P2-57): runs beside his
## story, all open from the start. They give him nothing and leave no mark.
## Without past_on nothing of them can be seen.
@export var past: Array[KitStation] = []
@export var past_on: bool = false
## Whether his path has a row to try any station without the ones before it.
## For whoever tests the game; nothing done there is kept.
@export var try_on: bool = false

@export_group("Again")
## Back at a station he has Held, without one more thing and with all his kits
## from the start (P2-76): so many times as many of them, and as much Health for
## the Fortress and the Thunderclast. Without again_on he can't go back.
@export var again_on: bool = false
@export_range(0.1, 10.0, 0.05) var again_crowd: float = 1.0
@export_range(0.1, 10.0, 0.05) var again_stones: float = 1.0

@export_group("The Well closed there")
## Each time in a row that it closes at a station so many times as many of them
## come the next time, with as much Health for what is made of stone (P2-109),
## but never less than closed_least. 1: always the same.
@export_range(0.5, 1.0, 0.01) var closed_eases: float = 1.0
@export_range(0.1, 1.0, 0.01) var closed_least: float = 1.0

@export_group("How a Fortress is broken")
## This near to it he stands before it and is told to throw himself away again, and a
## landing on it counts from this speed on (KitStation.says_how).
@export_range(0.0, 50.0, 0.5, "suffix:m") var how_near: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var how_fast: float = 0.0
## A wall of his this close to the Fortress is one he can push into it.
@export_range(0.0, 60.0, 0.5, "suffix:m") var wall_near: float = 0.0

@export_group("What they say")
## After he begins, and after the Fortress falls.
@export_range(0.0, 30.0, 0.1, "suffix:s") var begin_after: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:s") var fortress_after: float = 0.0
## A new ability of a kit he knows already comes this soon.
@export_range(0.0, 60.0, 0.5, "suffix:s") var gift_after: float = 0.0

@export_group("Gates")
## Which way through is shut changes with every so many waves, after this long a
## warning, and it takes this long to come up.
@export_range(1, 20, 1) var gate_waves: int = 1
@export_range(0.0, 10.0, 0.1, "suffix:s") var gate_warning: float = 0.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var gate_rise: float = 0.05
@export_range(0.0, 20.0, 0.1, "suffix:m") var gate_height: float = 0.0
## Whoever stands there is thrown clear this hard.
@export_range(0.0, 100.0, 0.5) var gate_push: float = 0.0


func station(id: StringName) -> KitStation:
	for one in stations + past:
		if one.id == id:
			return one
	return null
