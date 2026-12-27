class_name KitPlagueTuning
extends Resource
## Plaguebringer on the four-kit run (P2-41, spec v1.54): far shots, who
## falls ill, and when they burst.
## Values live in data/tuning/kits/kit_plague_tuning.tres; the defaults here are zero.

@export_group("Thorn")
## Between two thorns; longer through the sight.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var thorn_interval: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var thorn_interval_sighted: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var thorn_reach: float = 0.0
## Into the body: this, and it makes them ill. Into the eye: this, or it bursts whoever is ill already.
@export_range(0.0, 10000.0, 0.01) var thorn_body: float = 0.0
@export_range(0.0, 10000.0, 0.01) var thorn_eye: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var thorn_push: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var thorn_stagger: float = 0.0
## Into one of Braize's stones, and into its open eye; a full one.
@export_range(0.0, 10000.0, 0.01) var thorn_stone: float = 0.0
@export_range(0.0, 10000.0, 0.01) var thorn_stone_eye: float = 0.0
@export_range(0.0, 10000.0, 0.01) var thorn_stone_eye_full: float = 0.0

@export_group("Sight")
## Drawn this long a thorn goes through all of them.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var draw_seconds: float = 0.0
@export_range(0.0, 20.0, 0.01) var full_mult: float = 0.0
## He walks at this share of a run.
@export_range(0.0, 20.0, 0.01) var sight_pace: float = 0.0

@export_group("Burst")
## To whoever bursts, and to a big one.
@export_range(0.0, 10000.0, 0.01) var burst_damage: float = 0.0
@export_range(0.0, 10000.0, 0.01) var burst_big: float = 0.0
## The next sick one this near bursts too; from a big one.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var burst_chain: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var burst_chain_big: float = 0.0
## The well ones near it.
@export_range(0.0, 10000.0, 0.01) var burst_splash: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var burst_splash_radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var burst_splash_big: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var burst_cooldown: float = 0.0

@export_group("Spores")
@export_range(0.0, 1000.0, 0.01, "suffix:m") var spore_radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var spore_seconds: float = 0.0
## They go at this pace in it.
@export_range(0.0, 20.0, 0.01) var spore_slow: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var spore_cooldown: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var spore_range: float = 0.0

@export_group("Husk")
## What he leaves behind when he leaps: they go for it, and it bursts.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var husk_pull: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var husk_seconds: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var husk_radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var husk_stagger: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var husk_cooldown: float = 0.0

@export_group("On its own")
## A thorn at whoever matters most.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var auto_interval: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var auto_range: float = 0.0
## It bursts them once this many are ill.
@export_range(0, 1000, 1) var auto_burst_at: int = 0
## By itself it waits longer than he has to: it doesn't hold the Well alone.
@export_range(0.0, 120.0, 0.5, "suffix:s") var auto_burst_cooldown: float = 0.0
## Whoever is ill this near him is burst.
@export_range(0.0, 1000.0, 0.5, "suffix:m") var auto_burst_range: float = 0.0
## The sick this near the Well are worth a burst.
@export_range(0.0, 1000.0, 0.5, "suffix:m") var auto_burst_well: float = 0.0
## Spores go to so many who aren't ill yet, from this far to this far.
@export_range(0, 1000, 1) var auto_spore_crowd: int = 0
@export_range(0.0, 1000.0, 0.5, "suffix:m") var auto_spore_from: float = 0.0
@export_range(0.0, 1000.0, 0.5, "suffix:m") var auto_spore_to: float = 0.0
## Where he looks they go no nearer than this: he would see only the cloud.
@export_range(0.0, 1000.0, 0.5, "suffix:m") var auto_spore_from_lane: float = 0.0
## Seconds of their walk it is thrown ahead of them.
@export_range(0.0, 10.0, 0.1, "suffix:s") var auto_spore_lead: float = 0.0
@export_range(0.0, 120.0, 0.5, "suffix:s") var auto_spore_cooldown: float = 0.0
## How much more somebody counts where he is about to land.
@export_range(0.0, 100.0, 0.5) var auto_landing_worth: float = 0.0
