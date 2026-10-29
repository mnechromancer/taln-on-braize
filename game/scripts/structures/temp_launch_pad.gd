class_name TempLaunchPad
extends Structure
## A launch pad raised for a while (Spring Stone, P2-19): a LaunchPad child
## that throws Taln when he steps on it, gone when its lifetime runs out. No
## Health and no lure: the swarm ignores it.

var tuning: LaunchTuning
## Where its arc comes down, and how high it peaks above the pad.
var target: Vector3 = Vector3.ZERO
var apex: float = 0.0
var pad: LaunchPad


func _init() -> void:
	kind = &"spring_stone"


func _ready() -> void:
	pad = LaunchPad.new()
	pad.tuning = tuning
	pad.target = target
	pad.apex = apex
	pad.taln = taln
	add_child(pad)
