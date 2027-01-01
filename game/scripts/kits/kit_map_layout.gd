class_name KitMapLayout
extends Resource
## A map of the four-kit run (P2-47, spec v1.62): its ground, its roads, what
## stands on it and what is different about a run there. The builders make the
## scene from it (tools/build_kit_run*.gd) and KitRun reads the rest of it in
## play, so a changed layout needs its builder run again. Places are (x, z).
## The maps are in data/map/kits/.

## The map kit_run.tscn has.
const FIRST := &"two"

enum Goal { WELL, TOWN, OTHER, WALKERS, LAKE }

@export var id: StringName = &""
## The ground he may be on.
@export var rect: Rect2 = Rect2()
## The ground under it is square: this many metres each way (a multiple of 16), round here.
@export_range(16, 1024, 16, "suffix:m") var ground_size: int = 16
@export var ground_at: Vector2 = Vector2.ZERO
@export var start: Vector2 = Vector2.ZERO
@export var well: Vector2 = Vector2.ZERO
@export var breaker: Vector2 = Vector2.ZERO
## From left to right, as he looks from the Well. A stone's and a guard's road is a place in this list.
@export var roads: Array[KitRoad] = []
## The Well is in the middle, so each Fortress is turned to face it. Elsewhere they all look down the map.
@export var faces_well: bool = false

@export_group("What stands there")
@export var pillars: PackedVector2Array = []
## High ground: a corner and its size, and how high each is.
@export var ledges: Array[Rect2] = []
@export var ledge_heights: PackedFloat32Array = []
## Where a tower can stand, and which kind.
@export var seams: PackedVector2Array = []
@export var seam_kinds: Array[StringName] = []

## Which kind of ground is where, by whose it is (KitText.GROUNDS). A place in
## none of them belongs to nobody.
@export var stretches: Array[Rect2] = []
@export var stretch_kinds: Array[StringName] = []

## A pillar comes down when he throws himself into it (KitPillars).
@export var pillars_fall: bool = true

@export_group("Gates")
## Ways through a wall, one of which is always shut (KitGates, P2-51); how wide
## and deep each is; and which of the first road's points go through an open one.
@export var gates: PackedVector2Array = []
@export var gate_size: Vector2 = Vector2.ZERO
@export var gate_points: PackedInt32Array = []

@export_group("Rings")
## Rings of stone that turn round the Well, the innermost first (KitTurns, P2-142).
## The first KitTurns.A_RING places of every road for each of them are theirs to
## say, so a road's own begin behind those.
@export var rings: Array[KitRing] = []

@export_group("His marks")
## A wall he has made a mark on after every run: the middle of its foot (x, z)
## as he looks at it from the Well, and how much of it is his. The one beside it
## has as many, and they aren't his. 0: there is none.
@export var tally_at: Vector2 = Vector2.ZERO
@export var others_at: Vector2 = Vector2.ZERO
@export_range(0.0, 100.0, 0.5, "suffix:m") var tally_wide: float = 0.0

@export_group("Where it is")
## How the place looks; empty: as Braize does (KitPlace).
@export var place: KitPlaceTuning
## What this map of Braize looks like and no other does (P2-96); empty: plain ground and columns.
@export var land: KitLand
## What they go for: the Well, a town (KitTown), something the run brings itself, people on their way (KitWalk), or huts in a lake (KitLake).
@export var goal: Goal = Goal.WELL

@export_group("A run there")
## Which Thunderclast it has: &"" for the one that throws, KitClast.RAM for the
## one that runs, KitClast.HAND for the one that comes up out of the ground.
@export var clast: StringName = &""
## How many kits a run there has; 0: as KitRunTuning says.
@export_range(0, 4, 1) var kits_most: int = 0
## This many times as many walkers and runners on each road.
@export_range(0.0, 10.0, 0.05) var crowd: float = 1.0
## A wave comes down this many of the roads; which one it leaves out goes round.
@export_range(1, 9, 1) var roads_a_wave: int = 1
## The same until he has `alone_until` kits; 0: no difference. A station keeps to the other one.
@export_range(0, 9, 1) var roads_alone: int = 0
@export_range(1, 4, 1) var alone_until: int = 2
## The Well's own guards, this many times as many on each road.
@export_range(1.0, 5.0, 0.25) var guards_times: float = 1.0
## Its Fortresses have this many times the Health they have elsewhere. A station has `stones` instead.
@export_range(0.1, 5.0, 0.05) var fortress_times: float = 1.0
## And its Thunderclast, where the waves keep him away from it.
@export_range(0.1, 5.0, 0.05) var clast_times: float = 1.0
## Its own way to the Well, from the Well out. Empty: down one of the roads.
@export var breaker_points: PackedVector2Array = []
## The breaker walks this many times as fast as KitRunTuning says.
@export_range(0.1, 10.0, 0.05) var walk_pace: float = 1.0
## Under a road whose outpost is down he goes this many times as fast, so near
## the middle of it. 1: no faster.
@export_range(1.0, 10.0, 0.1) var under_pace: float = 1.0
@export_range(0.0, 50.0, 0.5, "suffix:m") var under_near: float = 0.0


## The roads a wave comes down, from left to right.
func roads_of(wave: int, alone: bool = false) -> Array[int]:
	var out: Array[int] = []
	out.assign(range(roads.size()))
	for i in maxi(roads.size() - (roads_alone if alone and roads_alone > 0 else roads_a_wave), 0):
		out.erase((wave + 1 + i) % roads.size())
	return out


## The kind of ground a place is, or &"".
func stretch_at(at: Vector3) -> StringName:
	for i in stretches.size():
		if stretches[i].has_point(Vector2(at.x, at.z)):
			return stretch_kinds[i]
	return &""


## The road farthest from here; of two as far, the one more to the right.
func farthest_road(from: Vector3) -> int:
	var best: int = 0
	for i in roads.size():
		if roads[i].off_all(from) >= roads[best].off_all(from) - 0.01:
			best = i
	return best


## Whether a ring's stones come by there, with so much room.
func on_ring(at: Vector2, room: float) -> bool:
	return rings.any(func(ring: KitRing) -> bool: return ring.covers(at.distance_to(well), room))


## The scene a map is played in.
static func scene_of(map: StringName) -> String:
	return "res://scenes/kit_run%s.tscn" % ("" if map == FIRST else "_" + map)


static func of(map: StringName) -> KitMapLayout:
	return load("res://data/map/kits/%s.tres" % map) as KitMapLayout


static func on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, 0.0, at.y)
