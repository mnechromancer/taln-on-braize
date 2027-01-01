class_name KitChunksTuning
extends Resource
## How what he built comes down on the four-kit run (P2-170, KitChunks).

## Off: it is gone from one picture to the next.
@export var on: bool = true
## How many pieces there are at once. The oldest go first.
@export_range(16, 400) var many: int = 140
## How many pieces across, up and through, for a block of a wall, for a tower's post
## and its head, and for each of a Cairn's three stones.
@export var wall_into: Vector3i = Vector3i(2, 3, 1)
@export var tower_into: Vector3i = Vector3i(2, 3, 2)
@export var head_into: Vector3i = Vector3i(2, 1, 2)
@export var cairn_into: Vector3i = Vector3i(2, 1, 2)
@export_group("How they fall")
## Out from the middle, up, and the way it was pushed (m/s).
@export var apart: float = 1.8
@export var up: float = 1.6
@export var pushed: float = 3.0
@export var gravity: float = 20.0
## How much of its speed is left after it hits the ground, and how fast one turns (rad/s).
@export_range(0.0, 1.0) var bounces: float = 0.22
@export var spins: float = 2.4
## How uneven they are, as a share of a piece.
@export_range(0.0, 0.4) var rough: float = 0.16
## A wall that bursts: how much faster its pieces go, and how far on the way it slid.
@export var burst_hard: float = 3.6
@export var burst_on: float = 2.5
@export_group("How bright")
## By day the pieces of a wall or a tower are this much brighter, like what they are of.
@export var by_day: float = 1.75
@export_group("After that")
## How long they lie there, and how long the ground takes them back for (s).
@export var lies: float = 1.2
@export var sinks: float = 0.6
## How long something that isn't broken takes to go into the ground (s).
@export var goes_in: float = 0.35
