class_name GateDef
extends Resource
## One gate on the persistent map (spec v1.4 #4, #11): a route between
## regions that stays shut until it's opened through meta-progression, then
## stays open every cycle after. P2-23: a gate is hidden until the breaker of
## the region it leads out of falls (revealed_by); then banked Agony opens it
## between cycles. Gate .tres files live under data/map/.

@export var id: StringName = &""
@export var display_name: String = ""
## Banked Agony to open it for good (stub meta condition; it competes with cap raises).
@export_range(0, 99, 1) var cost: int = 0
## The region whose breaker falling reveals it.
@export var revealed_by: StringName = &""
## What's in the way (a label for now): &"ledge", &"chasm" or &"broken_ground".
@export var kind: StringName = &""
