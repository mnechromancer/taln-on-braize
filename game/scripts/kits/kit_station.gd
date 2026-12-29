class_name KitStation
extends Resource
## One station of Taln's story (P2-51, spec v1.66): a map, the kit he comes to
## there, and what he has to do without. Its words are KitText.STATIONS. The
## stations are in data/map/kits/stations/, in the order of
## KitStoryTuning.stations.

## What is different about a run there.
enum Rule {
	NONE,
	## Where he has thrown himself he falls through, for a while.
	FOOTING,
	## No quiet spell between the sets of waves.
	SLEEP,
	## A wall with three ways through, one of them shut (KitMapLayout.gates).
	WAY_OUT,
	## Waves come from any side, and his map doesn't show them.
	WARNING,
}

@export var id: StringName = &""
## KitMapLayout.id.
@export var map: StringName = &""
## The kit he has from the start of a run there, and has for good once he Held it.
@export var kit: StringName = &""
@export var rule: Rule = Rule.NONE
## It is open once he has Held all of these.
@export var after: Array[StringName] = []
## Of the kit's abilities he gets the first so many there.
@export_range(0, 6, 1) var abilities: int = 0
## This many times as many of them as on the map without the story.
@export_range(0.0, 10.0, 0.05) var crowd: float = 1.0
## And its Fortress and Thunderclast have this many times the Health.
@export_range(0.1, 10.0, 0.05) var stones: float = 1.0

@export_group("Footing")
## Where he came down: this wide and for this long. He has so long to get off it.
@export_range(0.0, 20.0, 0.1, "suffix:m") var hole_radius: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var hole_seconds: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var hole_grace: float = 0.0
@export_range(0.0, 1000.0, 1.0) var fall_damage: float = 0.0
## Fallen through, he is under the map this long.
@export_range(0.0, 10.0, 0.1, "suffix:s") var fall_seconds: float = 0.0

@export_group("Warning")
## Where waves come from (x, z), never twice in a row from the same.
@export var wave_places: PackedVector2Array = []
## His map shows whoever is this near him.
@export_range(0.0, 200.0, 0.5, "suffix:m") var sees: float = 0.0
