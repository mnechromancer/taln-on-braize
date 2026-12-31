class_name KitLand
extends Resource
## What one map of Braize looks like and no other does (P2-96, spec v2.10;
## Art Direction: areas differ by landform, ground and the Well's pattern, never
## by color): how its ground is cracked, what its stones are like, what lies on
## it, how thick the air is, and what stands far behind it (KitLandmark). KitPlace
## reads it in play, so a changed one needs no builder run. They are in
## data/map/kits/lands/, one for each map.

## NET: slabs of any shape. ROWS: long ones side by side. RINGS: round a place.
## SEAM: the net, and one wide one from end to end.
enum Cracks { NET, ROWS, RINGS, SEAM }
## What stands round the map, what its pillars are and how its high ground is laid.
enum Rock { COLUMNS, NEEDLES, FINS, STUBS, HALVES, TERRACES, STAIRS, RANKS, STROKES, LINING, MILLS }

@export_group("The ground")
@export var cracks: Cracks = Cracks.NET
## Metres across a slab, and how many times as long as wide it is.
@export_range(1.0, 40.0, 0.1, "suffix:m") var crack_cell: float = 7.5
@export_range(0.2, 20.0, 0.1) var crack_long: float = 1.0
## How far each row is moved against the next, 0 to 1.
@export_range(0.0, 1.0, 0.05) var crack_shift: float = 0.5
## Rows go from side to side instead of away from him.
@export var crack_across: bool = false
## What the rings go round, or where the wide seam is (x, z).
@export var crack_middle: Vector2 = Vector2.ZERO
## Half as wide as the one seam is where it is widest.
@export_range(0.0, 3.0, 0.05, "suffix:m") var crack_split: float = 0.0
## How much one slab differs from the next.
@export_range(0.0, 2.0, 0.05) var slabs: float = 1.0
## Pale ash the wind has laid down, and which way it lies (degrees; 0 is away from him).
@export_range(0.0, 1.0, 0.05) var ash: float = 0.0
@export_range(-180.0, 180.0, 1.0, "suffix:°") var ash_way: float = 0.0

@export_group("The stones")
@export var rock: Rock = Rock.COLUMNS
## This many times as much of it lies about as KitPlaceTuning says.
@export_range(0.0, 4.0, 0.05) var loose: float = 1.0

## The nine round the Well: "Slab", "Horn" or "Stump" (KitWell).
@export var well: StringName = &"Slab"

@export_group("The air")
## These many times as much as KitPlaceTuning says.
@export_range(0.0, 4.0, 0.05) var fog: float = 1.0
@export_range(0.0, 4.0, 0.05) var haze: float = 1.0
@export_range(0.0, 4.0, 0.05) var specks: float = 1.0
@export var wind: Vector3 = Vector3(2.2, -1.1, 0.8)

@export_group("What stands behind it")
## Its name in kit_lands.glb; empty: nothing does.
@export var landmark: StringName = &""
## From the middle of the map's far end: to the right, and farther off.
@export var landmark_at: Vector2 = Vector2(0.0, 60.0)
@export_range(0.1, 4.0, 0.05) var landmark_size: float = 1.0
@export_range(-180.0, 180.0, 1.0, "suffix:°") var landmark_turn: float = 0.0
## It goes round the whole map (P2-123): the camera looks at it from over the middle.
@export var landmark_round: bool = false
