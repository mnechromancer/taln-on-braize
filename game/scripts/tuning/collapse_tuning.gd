class_name CollapseTuning
extends Resource
## The Doomhunter's break on the shared loop (Design Doc §12: "A commander
## holds a crowd together around it. The kill: the commander's crowd
## collapses with it"; P2-30). Values live in data/tuning/collapse_tuning.tres;
## the defaults here are deliberately zero. Placeholders until the P2-30
## playtests.

## The Aspects that carry the collapse, by id. It also needs the Aspect on
## the shared loop (AspectDef.shared_loop): off, the Doomhunter plays as
## before.
@export var aspects: Array[StringName] = []
## The commander types whose death collapses their crowd; each one's
## commander_radius (its aura) is the collapse's reach.
@export var commanders: Array[SwarmType] = []
## The collapse reaches this share of the aura's radius.
@export_range(0.0, 3.0, 0.05) var radius_mult: float = 0.0
## Kinetic damage to every enemy within reach, before the crowd's share.
@export_range(0.0, 1000.0, 1.0) var damage_base: float = 0.0
## Extra damage per enemy the commander held within reach when it fell: a
## bigger held crowd collapses harder.
@export_range(0.0, 100.0, 0.5) var damage_per_held: float = 0.0
## The collapse's damage ceiling.
@export_range(0.0, 5000.0, 1.0) var damage_max: float = 0.0
