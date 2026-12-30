class_name KitSummonTuning
extends Resource
## Summoner on the four-kit run (P2-41, spec v1.54): his army, what it costs,
## and how it stands.
## Values live in data/tuning/kits/kit_summon_tuning.tres; the defaults here are zero.

@export_group("Motes")
@export_range(0.0, 10000.0, 0.01) var motes_start: float = 0.0
@export_range(0.0, 10000.0, 0.01) var motes_most: float = 0.0
@export_range(0.0, 10000.0, 0.01) var motes_per_second: float = 0.0
@export_range(0.0, 10000.0, 0.01) var motes_per_kill: float = 0.0
## A runner or a slinger, and a big one.
@export_range(0.0, 10000.0, 0.01) var motes_per_other: float = 0.0
@export_range(0.0, 10000.0, 0.01) var motes_per_big: float = 0.0
## How many can be up; more with each step.
@export_range(0, 1000, 1) var room: int = 0
@export_range(0, 1000, 1) var room_per_step: int = 0

@export_group("Bolt")
## He marks one of them, and the army goes for it.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var bolt_interval: float = 0.0
@export_range(0.0, 10000.0, 0.01) var bolt_damage: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var bolt_range: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var bolt_pad: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var mark_seconds: float = 0.0
@export_range(0.0, 10000.0, 0.01) var bolt_stone: float = 0.0

@export_group("Standing")
## How far in front of him they walk.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var ahead: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var row_gap: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var row_depth: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var send_range: float = 0.0
## Whoever has his place this near the Well stays when he sends the others off.
@export_range(0.0, 60.0, 0.5, "suffix:m") var at_well: float = 0.0

@export_group("Hounds and shots")
## When he throws himself they run after him.
@export_range(0.0, 20.0, 0.01) var rush_mult: float = 0.0
@export_range(0.0, 20.0, 0.01) var rush_damage: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var rush_seconds: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var rush_radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var carry_seconds: float = 0.0

@export_group("Bull")
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var charge_speed: float = 0.0
@export_range(0.0, 10000.0, 0.01) var charge_damage: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var charge_stagger: float = 0.0
@export_range(0.0, 10000.0, 0.01) var charge_stone: float = 0.0

@export_group("Lantern")
@export_range(0.0, 1000.0, 0.01, "suffix:m") var lantern_radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:/s") var lantern_mend: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:/s") var lantern_walls: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:/s") var lantern_towers: float = 0.0
## It gets one of the fallen up again, with this share of its Health.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var wake_seconds: float = 0.0
@export_range(0.0, 20.0, 0.01) var wake_share: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var fallen_seconds: float = 0.0

@export_group("Giant")
@export_range(0, 1000, 1) var giant_least: int = 0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var giant_radius: float = 0.0
@export_range(0.0, 20.0, 0.01) var giant_hp_mult: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var giant_seconds: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var giant_cooldown: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var giant_stomp: float = 0.0

@export_group("On its own")
## It raises whoever is scarcest.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var auto_interval: float = 0.0
## Places its army fills by itself, of those it has. With all of them it kept
## the Well whole for ten minutes and nobody playing.
@export_range(0, 100, 1) var auto_room: int = 0
## It binds a giant from this many, near a stone or a big one.
@export_range(0, 1000, 1) var auto_giant_at: int = 0
## Fewer hounds than this, and somebody who throws this near him: hounds are next.
@export_range(0, 100, 1) var auto_hounds: int = 0
@export_range(0.0, 1000.0, 0.5, "suffix:m") var auto_hound_range: float = 0.0
## How far off a walking breaker they stand: with their hands, and those who throw.
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_boss_near: float = 0.0
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_boss_far: float = 0.0
## How far to the left and right of the middle of its road.
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_boss_aside: float = 0.0

@export_group("Army against stone")
## Of a blow, against Braize's stones.
@export_range(0.0, 20.0, 0.01) var stone_mult: float = 0.0
