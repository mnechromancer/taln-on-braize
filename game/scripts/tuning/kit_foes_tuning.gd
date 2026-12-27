class_name KitFoesTuning
extends Resource
## The four-kit run's enemies with a trade, its elites, and who fights on a road
## once its outpost is down (P2-49, spec v1.64). What each of them is (Health,
## speed, plate) is in data/swarm/kits/; when they come and what they do is
## here. Values live in data/tuning/kits/kit_foes_tuning.tres.

@export_group("Waves")
## Every third wave from this one on: bearers side by side on the busier road.
## 0 for any of these: never.
@export_range(0, 100, 1) var bearers_from: int = 0
@export_range(0, 20, 1) var bearers: int = 0
@export_range(0.0, 10.0, 0.05, "suffix:m") var bearer_gap: float = 0.0
## Every third wave from this one on: lamplighters among the crowd.
@export_range(0, 100, 1) var lamps_from: int = 0
@export_range(0, 20, 1) var lamps: int = 0
## Every third wave from this one on: one elite, each in its turn; and two from
## that one on.
@export_range(0, 100, 1) var elites_from: int = 0
@export_range(0, 100, 1) var elites_pair_from: int = 0
@export var elites: Array[StringName] = []
## What it costs the Well when one of them gets there, by id.
@export var tolls: Dictionary[StringName, float] = {}
## He is told of one when it comes this near him, or this near the Well.
@export_range(0.0, 200.0, 0.5, "suffix:m") var met_near: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:m") var met_near_well: float = 0.0

@export_group("Lamplighter")
## Dead, or beside something of his, it goes off this much later.
@export_range(0.0, 5.0, 0.05, "suffix:s") var fuse: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var boom_radius: float = 0.0
@export_range(0.0, 1000.0, 1.0) var boom_foes: float = 0.0
@export_range(0.0, 1000.0, 1.0) var boom_taln: float = 0.0
@export_range(0.0, 1000.0, 1.0) var boom_others: float = 0.0
## This near to him it goes off.
@export_range(0.0, 10.0, 0.05, "suffix:m") var lamp_reach: float = 0.0

@export_group("Duelist")
## It steps aside from a quick thorn this often, this far and this fast.
@export_range(0.0, 10.0, 0.05, "suffix:s") var aside_every: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var aside: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var aside_seconds: float = 0.0
## It leaps at him from between these distances, this long after the last time.
@export_range(0.0, 100.0, 0.1, "suffix:m") var leap_least: float = 0.0
@export_range(0.0, 100.0, 0.1, "suffix:m") var leap_most: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var leap_every: float = 0.0
## It crouches this long; until then the ring goes along with him.
@export_range(0.0, 10.0, 0.05, "suffix:s") var crouch: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var crouch_follows: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var leap_seconds: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var leap_height: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var leap_radius: float = 0.0
@export_range(0.0, 1000.0, 1.0) var leap_taln: float = 0.0
@export_range(0.0, 1000.0, 1.0) var leap_others: float = 0.0
## Then it is stuck this long, and every blow does this many times as much.
@export_range(0.0, 10.0, 0.05, "suffix:s") var stuck: float = 0.0
@export_range(1.0, 20.0, 0.1) var stuck_hurt: float = 1.0

@export_group("Student")
## So much from one kit, and it shuts to that kit for this long, which then does
## this share of its damage.
@export_range(0.0, 10000.0, 1.0) var learns_at: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var shut_seconds: float = 0.0
@export_range(0.0, 1.0, 0.01) var shut_share: float = 1.0

@export_group("Porter")
## What its plates let through.
@export_range(0.0, 1.0, 0.01) var plate_share: float = 1.0
## So much in the light under its belly, or once he comes up beneath it this
## near, and it lies on its side this long.
@export_range(0.0, 10000.0, 1.0) var tips_at: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var beneath: float = 0.0
@export_range(0.0, 10000.0, 1.0) var beneath_damage: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var tipped: float = 0.0
## A landing this hard makes it stand still this long.
@export_range(0.0, 10000.0, 1.0) var staggers_at: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var stagger: float = 0.0
## It has this many in it, and kneels this often to let some out.
@export_range(0, 100, 1) var carries: int = 0
@export_range(0, 100, 1) var lets_out: int = 0
@export_range(0.0, 60.0, 0.5, "suffix:s") var kneels_every: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var kneels: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var kneels_opens: float = 0.0
## Only while he is this near.
@export_range(0.0, 200.0, 0.5, "suffix:m") var kneels_near: float = 0.0
## What it treads on, a second: his army, his towers, his walls.
@export_range(0.0, 1000.0, 1.0) var tread_units: float = 0.0
@export_range(0.0, 1000.0, 1.0) var tread_towers: float = 0.0
@export_range(0.0, 1000.0, 1.0) var tread_blocks: float = 0.0

@export_group("Roads he has cleared")
## Who else walks a road once its outpost is down, and how many of each; who
## falls is back with the next wave. Empty: nobody but the Well's guards.
@export var won: Dictionary[StringName, int] = {}
