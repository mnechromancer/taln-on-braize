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
	## Some of them aren't there. Nine people stand at the back (P2-56).
	CERTAINTY,
	## He sees only what is near him, near the Well or near something that shines.
	SIGHT,
	## Whoever he calls falls within seconds.
	COMPANY,
	## His kits have no names, and change without him.
	NAMES,
	## Nobody says how the Well stands, or the Thunderclast.
	COUNT,
}

@export var id: StringName = &""
## KitMapLayout.id.
@export var map: StringName = &""
## The kit he has from the start of a run there, and has for good once he Held
## it. Empty: all he has.
@export var kit: StringName = &""
@export var rule: Rule = Rule.NONE
## It is open once he has Held all of these.
@export var after: Array[StringName] = []
## The kit's abilities he gets there, and has from then on.
@export var gives: Array[StringName] = []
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

@export_group("Certainty")
## This share of a wave isn't there.
@export_range(0.0, 1.0, 0.05) var ghosts: float = 0.0
## Where nine people stand (x, z), and how near he gets to one before it is gone.
@export var watchers: PackedVector2Array = []
@export_range(0.0, 50.0, 0.5, "suffix:m") var watchers_go: float = 0.0

@export_group("Sight")
## He sees this far round himself, round the Well, a lantern of his, a tower,
## and round one of their stones.
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_well: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_lantern: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_tower: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_stone: float = 0.0
## A hard landing lights so many times its own radius, for this long.
@export_range(0.0, 20.0, 0.1) var sight_landing: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var sight_landing_seconds: float = 0.0
## How much is left of what he doesn't see.
@export_range(0.0, 1.0, 0.01) var dark: float = 0.0

@export_group("Company")
## Whoever he calls stands this long, and costs this share of the motes.
@export_range(0.0, 60.0, 0.5, "suffix:s") var unit_seconds: float = 0.0
@export_range(0.0, 1.0, 0.05) var unit_cost: float = 1.0

@export_group("Names")
## Another kit comes into his hand this often, and he sees which this long before.
@export_range(0.0, 120.0, 1.0, "suffix:s") var kit_seconds: float = 0.0
@export_range(0.0, 20.0, 0.5, "suffix:s") var kit_warning: float = 0.0
