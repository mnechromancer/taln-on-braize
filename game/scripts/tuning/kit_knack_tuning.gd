class_name KitKnackTuning
extends Resource
## Two ways to do a thing, one of them for each kit (P2-95, spec v2.09, KitKnack).

## Off: a kit hits harder at once, as before v2.09.
@export var on: bool = true
## So many of them struck or ill by it at once, and Taln or Toa'uma may say something.
@export_range(1, 20) var worth_a_word: int = 1

@export_group("Meteor")
## Coming down at least this fast throws whoever is ahead: so far on, so far to
## each side, for this share of what the landing does.
@export var ahead_from: float = 15.0
@export var ahead_far: float = 13.0
@export var ahead_half: float = 1.7
@export var ahead_share: float = 0.5
@export var ahead_push: float = 13.0
@export var ahead_lift: float = 5.0
## A Fortress or a Thunderclast in that line, against a landing on it.
@export var ahead_stone: float = 0.4
## A wall of his in that line slides off at this share of his speed.
@export var ahead_wall: float = 0.6

@export_group("Plaguebringer")
## What whoever bursts leaves behind: how wide, how long, how many of them at
## once and how far apart at least.
@export var cloud_radius: float = 2.3
@export var cloud_seconds: float = 2.6
@export var clouds_most: int = 6
@export var clouds_apart: float = 2.6
## Everybody so near to an eye that a full thorn struck falls ill.
@export var gaze_radius: float = 5.0

@export_group("Earthshaper")
## A wall he pushed waits so long where it stopped before it comes back, and only
## if it went so far. It stops short of him by this much.
@export var back_after: float = 0.45
@export var back_from: float = 3.0
@export var back_off_him: float = 1.5
## A block they break: what it does to whoever stands round it.
@export var rubble_radius: float = 2.6
@export var rubble_damage: float = 26.0
@export var rubble_push: float = 5.0
@export var rubble_lift: float = 3.5

@export_group("Summoner")
## Whoever of his falls strikes once more, all round.
@export var last_radius: float = 3.0
@export var last_damage: float = 22.0
@export var last_push: float = 8.0
@export var last_lift: float = 4.0
