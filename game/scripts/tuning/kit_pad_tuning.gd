class_name KitPadTuning
extends Resource
## How a controller feels on the four-kit run (P2-53, spec v1.68). Values live
## in data/tuning/kits/kit_pad_tuning.tres; the defaults here are deliberately
## zero. What the player sets himself is PadSettings'.

@export_group("The right stick")
## Above 1, a small push turns the view slowly.
@export_range(1.0, 4.0, 0.05) var bend: float = 1.0
## Up and down against left and right.
@export_range(0.0, 1.0, 0.01) var up_share: float = 0.0
## Right over for this long, and it turns this much faster.
@export_range(0.0, 2.0, 0.05, "suffix:s") var rush_after: float = 0.0
@export_range(1.0, 4.0, 0.05) var rush: float = 1.0
## The view turns this much slower while he looks at somebody, this near the middle.
@export_range(0.0, 1.0, 0.01) var slower_on_foe: float = 0.0
@export_range(0.0, 3.0, 0.05, "suffix:m") var foe_pad: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:m") var foe_reach: float = 0.0
## Screen heights a second: the ring on the whole map, the cursor over it.
@export_range(0.0, 5.0, 0.05) var ring_speed: float = 0.0
@export_range(0.0, 5.0, 0.05) var cursor_speed: float = 0.0

@export_group("Gyro")
## Slower than this and it is only his hands: it fades out below.
@export_range(0.0, 1.0, 0.005, "suffix:rad/s") var still: float = 0.0
## Screen heights for a radian, on the whole map and over it.
@export_range(0.0, 5.0, 0.05) var gyro_ring: float = 0.0
## Turned less than this since the map came out, the ring goes on by itself.
@export_range(0.0, 45.0, 0.5, "suffix:deg") var gyro_ring_after: float = 0.0

@export_group("Buttons")
## The D-pad held this long is the kit's auto, not taking it in hand.
@export_range(0.1, 2.0, 0.05, "suffix:s") var hold_seconds: float = 0.1
## How far a trigger or stick goes before the controller counts as in use, and
## how far the mouse has to, to be in use again.
@export_range(0.1, 1.0, 0.05) var in_use: float = 0.1
@export_range(0.0, 500.0, 1.0, "suffix:px") var mouse_in_use: float = 0.0

@export_group("Shaking")
@export_range(0.0, 1.0, 0.01) var shake_share: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var shake_seconds: float = 0.0

@export_group("Its light")
## How bright it is, and how bright under the map, on his way back and in a pause.
@export_range(0.0, 1.0, 0.01) var light: float = 0.0
@export_range(0.0, 1.0, 0.01) var light_low: float = 0.0
## A lamp shows a color paler than the screen does.
@export_range(1.0, 3.0, 0.05) var light_strong: float = 1.0
## By kit, how far round the wheel its hue goes: on a lamp Meteor's orange and
## the Earthshaper's are one.
@export var light_hues: Dictionary[StringName, float] = {}
## Below this share of his Health it goes down and up, so often a second.
@export_range(0.0, 1.0, 0.01) var light_hurt: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:Hz") var light_beats: float = 0.0
## While somebody is about to get into the Well it goes from his color to theirs and back, so often.
@export_range(0.0, 5.0, 0.05, "suffix:Hz") var light_warns: float = 0.0
