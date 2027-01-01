class_name KitTreeTuning
extends Resource
## The campaign (P2-176, spec v2.87): what a point costs in a kit's tree, where points
## come from and how much harder a chapter is for whoever has more of them (KitTree,
## KitChapter). Values live in data/tuning/kits/kit_tree_tuning.tres; the defaults here
## are deliberately zero.

## Off: his stations give him their abilities in the middle of a run, as before.
@export var on: bool = false

@export_group("The tree")
## So many points in the rows over it open each row of a kit.
@export var rows: PackedInt32Array = []
@export_range(1, 9, 1) var ability: int = 1
@export_range(1, 9, 1) var way: int = 1
@export_range(1, 9, 1) var more: int = 1
@export_range(1, 9, 1) var big: int = 1
## One number for each time a kit hits harder.
@export var harder: PackedInt32Array = []

@export_group("What the small ones do")
## Meteor: a landing reaches so many times as far.
@export var wide: float = 1.0
## Plaguebringer: thorns come so many times as fast.
@export var thorns: float = 1.0
## Earthshaper: so many times as much stone, and it comes back so many times as fast.
@export var deep: float = 1.0
## Summoner: room for so many more, and so many times the light they cost to begin with.
@export var room: int = 0
@export var room_motes: float = 1.0

@export_group("Points")
## The second one of a chapter comes with the first Fortress, or in this quiet spell.
@export_range(1, 9, 1) var second_spell: int = 1
## What is open on Roshar once which stations are Held.
@export var roshar: Array[StringName] = []
@export var roshar_after: Array[Array] = []

@export_group("How hard")
## How many times as many come where he has set it so on the map, for one more point the
## first time he Holds it like that (P2-184). 1: nobody is asked.
@export var twice: float = 1.0
## And how much more their Fortresses and the Thunderclast take then, or he is through before the many get to him.
@export var twice_stones: float = 1.0
## So much more for each point he has: how many come, how much they take, how much their stones take.
@export var crowd_a_point: float = 0.0
@export var tougher_a_point: float = 0.0
@export var stones_a_point: float = 0.0
## The places on Roshar were made for somebody with all four kits: the same three for
## each of them, for whoever comes there as early as he can.
@export var roshar_crowd: PackedFloat32Array = []
@export var roshar_tougher: PackedFloat32Array = []
@export var roshar_stones: PackedFloat32Array = []
