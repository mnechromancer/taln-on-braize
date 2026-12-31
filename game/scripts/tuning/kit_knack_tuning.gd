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

@export_group("Learned from Fused")
## Slide: coming down at least this fast with {space} still down, he goes on along the
## ground where he looks with this share of it, for so long at most. The ground holds him
## this much less, and whoever is in his way takes this share of a landing.
@export var slide_from: float = 12.0
@export var slide_keep: float = 0.95
@export var slide_seconds: float = 1.6
@export var slide_grip: float = 0.35
@export var slide_share: float = 0.6
@export var slide_wide: float = 1.5
## Hang: the button is down for so long in the air before he stops there, for so long at
## most (both by the clock on the wall). He leaves at least this fast.
@export var hang_after: float = 0.16
@export var hang_seconds: float = 1.1
@export var hang_least: float = 20.0
## Up with stone: spikes so far round where he comes up.
@export var upstone_radius: float = 5.0
@export var upstone_damage: float = 34.0
@export var upstone_lift: float = 7.0
@export var upstone_stagger: float = 0.8
@export var upstone_spikes: int = 9
## A wall that flies apart: so far round each of its blocks.
@export var burst_radius: float = 3.4
@export var burst_damage: float = 46.0
@export var burst_push: float = 14.0
@export var burst_lift: float = 6.0
## Changing places: how far off a soldier may be and how near to where he looks, how long
## until the next leap, and what it does to whoever stands round him there.
@export var swap_range: float = 60.0
@export var swap_off: float = 2.4
@export var swap_nearest: float = 4.0
@export var swap_cooldown: float = 2.0
@export var swap_radius: float = 3.6
@export var swap_damage: float = 28.0
@export var swap_push: float = 12.0
## The husk he leaves as he goes under: how long until the next one.
@export var decoy_cooldown: float = 7.0
@export var decoy_damage: float = 12.0
