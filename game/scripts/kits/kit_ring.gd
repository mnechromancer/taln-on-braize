class_name KitRing
extends Resource
## One ring of stones round the Well of a four-kit map that has some (KitTurns,
## P2-142, spec v2.56). Its places are counted from the map's far end (-Z) on,
## as a clock goes, and all of them are as wide as each other.

## From the Well to the middle of one of its stones.
@export_range(1.0, 200.0, 0.5, "suffix:m") var radius: float = 1.0
@export_range(3, 90, 1) var places: int = 9
## The places that have no stone when a run begins: the ways through.
@export var open: PackedInt32Array = []
@export_range(0.5, 20.0, 0.1, "suffix:m") var thick: float = 1.0
@export_range(0.5, 20.0, 0.1, "suffix:m") var high: float = 1.0
## As a clock goes (1) or the other way (-1).
@export_range(-1, 1, 2) var way: int = 1
## So many places each time.
@export_range(1, 20, 1) var steps: int = 1
## The first wave it goes on with, and with every how many after that.
@export_range(1, 99, 1) var from_wave: int = 1
@export_range(1, 20, 1) var waves: int = 1
## So long after the wave has set out, when it gets there.
@export_range(0.0, 60.0, 0.5, "suffix:s") var after: float = 0.0
## Which road's Fortress turns it: once that is down it stands still. -1: none does.
@export var road: int = -1
## Which of KitText.RINGS the player reads.
@export var id: StringName = &""


## How long one of its stones is, so that they touch.
func long() -> float:
	return 2.0 * radius * tan(PI / places)


## The bearing of a place, or of one between two (radians, 0 is -Z, as a clock goes).
func bearing(place: float) -> float:
	return TAU * place / places


## Out from the Well that way.
static func out(at_bearing: float) -> Vector2:
	return Vector2(sin(at_bearing), -cos(at_bearing))


## Whether this far from the Well is in it, with so much room on both sides.
func covers(off: float, room: float) -> bool:
	return off > radius - thick * 0.5 - room and off < Vector2(radius + thick * 0.5, long() * 0.5).length() + room
