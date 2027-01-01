class_name KitCycleTuning
extends Resource
## The cycle of Desolations (P2-173, spec v2.84, KitCycle): five times back on
## Roshar, and four times on Braize between them. One place in a list for each
## of the five.

## Off: no row for it on the Roshar screen.
@export var on: bool = true

@export_group("The five")
## KitStoryTuning.past, in the order he comes back to them. The last one is where
## he goes down.
@export var places: Array[StringName] = []
## Days before they come, for one lesson each.
@export var days: PackedInt32Array = []
## Another day once so many live.
@export var day_more_from: int = 0
## This many times as many of them come, against that place by itself, and how much each takes.
@export var crowds: PackedFloat32Array = []
@export var toughers: PackedFloat32Array = []
@export var stones: PackedFloat32Array = []
## How many of his kits he has there.
@export var kits: PackedInt32Array = []

@export_group("People")
@export var people: int = 0
## So many of them live on if everybody he stood before got through, and if nobody did.
@export_range(0.0, 1.0, 0.01) var best: float = 0.0
@export_range(0.0, 1.0, 0.01) var worst: float = 0.0
@export var people_least: int = 0
@export var people_most: int = 0
## The Well's guards, against that place by itself: as many times as there are
## people against how many there were at first, within these.
@export var guards_least: float = 0.0
@export var guards_most: float = 0.0
## They forget this many lessons, and up to so many more the fewer of them live.
@export var forget: int = 0
@export var forget_more: float = 0.0

@export_group("What he teaches")
## Each in two steps, known and known well. His own and theirs hit so many times
## as hard and take so many times as much.
@export var bronze: PackedFloat32Array = []
## So many with spears go with him, and come again so long after one fell.
@export var drill: PackedInt32Array = []
@export var drill_again: float = 0.0
## Walls across each road, of so many blocks, so far before what he stands
## before and so far apart.
@export var masons: PackedInt32Array = []
@export var mason_blocks: int = 0
@export var mason_from: float = 0.0
@export var mason_apart: float = 0.0
## A second, a share of what they have; and his own Health back so many times as fast.
@export var surgeons: PackedFloat32Array = []
@export var surgeons_him: PackedFloat32Array = []
## So many with slings stand round what they guard, so far out.
@export var slings: PackedInt32Array = []
@export var slings_out: float = 0.0
## A Fused comes with so many of its lights out, and he hears of it so long before.
@export var signals: PackedInt32Array = []
@export var signals_before: float = 0.0
## So many fires along each road for each level: the nearest so far from what he guards, and so
## far apart and beside the road. The farthest is lit first, the next one so long after it.
@export var fires: PackedInt32Array = []
@export_range(0.0, 60.0, 0.5, "suffix:m") var fire_from: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var fire_apart: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var fire_beside: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var fire_next: float = 0.0
@export_range(0.1, 5.0, 0.05) var fire_big: float = 1.0
## They burn until the last Fused is down, and at least this long; that long when they are tried.
@export_range(0.0, 60.0, 0.5, "suffix:s") var fires_least: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var fires_try: float = 0.0
## Whoever gets in costs this much of what it would.
@export var cellars: PackedFloat32Array = []
## They forget so many lessons fewer.
@export var letters: PackedInt32Array = []

@export_group("The Fused")
## When one comes, in seconds of the run, one list for each of the five; and with how
## many lights. Which kinds each has is KitCycle.KINDS_AT.
@export var fused_at: Array[PackedFloat32Array] = []
@export var fused_lights: PackedInt32Array = []
@export var fused_tougher: PackedFloat32Array = []
## Those that are due wait while so many are on the map.
@export var fused_most: int = 0

@export_group("The days before")
## Where the camera stands before the place: so far out, so high, so far aside; and how far out of its middle it looks.
@export var days_from: Vector3 = Vector3.ZERO
@export_range(0.0, 20.0, 0.1, "suffix:m") var days_at: float = 0.0
## Where the place is on the picture, from its middle (0) to its right edge (1): the screen is at the left.
@export_range(0.0, 1.0, 0.01) var days_beside: float = 0.0
## A day goes by, after a lesson. What they know now is there in the middle of the night.
@export_range(0.0, 5.0, 0.05, "suffix:s") var day_goes: float = 0.0
## Dark for so long before he is there and they come, and so long until it has gone again.
@export var days_dark: Vector2 = Vector2.ZERO

@export_group("The hold")
## The map for each of the four.
@export var hold_maps: Array[StringName] = []
## One of the Well's nine stones goes out by itself each so many seconds, and faster
## the longer it goes on: twice as fast after this many.
@export var hold_stone: float = 0.0
@export var hold_twice: float = 0.0
## What gets in takes this share of one stone.
@export var hold_toll: float = 0.0
@export var hold_toll_big: float = 0.0
## A Fused that is brought down lights so many again.
@export var hold_back: float = 0.0
## Waves: seconds between them, how many in the first, how many more each time, how much
## more each takes; and how many come each time he is back.
@export var hold_every: float = 0.0
@export var hold_first: float = 0.0
@export var hold_more: float = 0.0
@export var hold_tougher: float = 0.0
@export var hold_crowds: PackedFloat32Array = []
@export var hold_runners_from: int = 0
@export var hold_slingers_from: int = 0
@export var hold_brutes_from: int = 0
## The first Fused comes then, the next one so long after the last is down.
@export var hold_fused: float = 0.0
@export var hold_fused_again: float = 0.0
## A hold of this many seconds is worth the years in the list, and lets people grow by that share.
@export var hold_usual: float = 0.0
@export var years: PackedFloat32Array = []
@export var grows: float = 0.0

@export_group("Each place")
## Of itself a place has more of them or fewer than the others, and they take more or less:
## this makes up for it, so that it is when he comes there that counts.
@export var place_crowds: Dictionary[StringName, float] = {}
@export var place_toughers: Dictionary[StringName, float] = {}

@export_group("A Desolation run (P2-178, KitRogue)")
## Off: the five in their order, with all of his kits, as before.
@export var rogue: bool = false
## He begins with one of so many kits, and can have so many at last.
@export_range(1, 4, 1) var run_kits: int = 1
@export_range(1, 4, 1) var run_kits_most: int = 1
## How often he picks one of so many: as he begins, after each place, after each hold.
@export_range(1, 5, 1) var run_offers: int = 1
@export_range(0, 9, 1) var run_gets_first: int = 0
@export_range(0, 9, 1) var run_gets: int = 0
@export_range(0, 9, 1) var run_gets_hold: int = 0
## How often he can ask for three others in a run (P2-181), and how often more for each place.
@export_range(0, 9, 1) var run_others: int = 0
@export_range(0, 9, 1) var run_others_more: int = 0
## How often each kind comes among them, and how many of a kit's things he has before its
## big one can.
@export var run_weights: Dictionary[StringName, float] = {}
@export_range(0, 20, 1) var run_big_from: int = 0
## It is over once fewer people than this are left.
@export_range(1, 1000, 1) var run_people_least: int = 1
## So many places to pick from.
@export_range(1, 5, 1) var run_next: int = 1
## What makes one harder (KitRogue.TWISTS), and what he gets there: more picks, more people.
@export var run_many: float = 1.0
@export var run_stone: float = 1.0
@export var run_tough: float = 1.0
@export_range(0, 6, 1) var run_fused: int = 0
@export var run_fused_after: float = 0.0
@export_range(0, 9, 1) var run_gets_more: int = 0
@export_range(0, 1000, 1) var run_people: int = 0
## What a stone has while he has nothing, against once he has so many things.
@export_range(0.1, 1.0, 0.01) var run_stone_bare: float = 1.0
@export_range(1, 60, 1) var run_gains_usual: int = 1
## The levels, and so much more of them and so much tougher for each.
@export_range(0, 20, 1) var run_levels: int = 0
@export var run_level_crowd: float = 0.0
@export var run_level_tougher: float = 0.0
## More Health for their Fortresses and the Thunderclast.
@export var run_level_stones: float = 0.0
