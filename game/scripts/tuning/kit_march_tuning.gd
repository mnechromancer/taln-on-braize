class_name KitMarchTuning
extends Resource
## The whole way (P2-81, spec v1.95): his nine places in a row with one Well.
## Values live in data/tuning/kits/kit_march_tuning.tres; the defaults here are
## deliberately zero.

## Off: nobody sees it.
@export var on: bool = false

@export_group("Each place")
## One number for each of the nine. What has to come down there: 0 any one
## Fortress, 1 the Thunderclast, which kneels from the start.
@export var goals: PackedInt32Array = []
## How many of them come, how much they take, and how much their stones take,
## against that station's own numbers.
@export var crowds: PackedFloat32Array = []
@export var toughers: PackedFloat32Array = []
@export var stones: PackedFloat32Array = []
## Waves he has behind him as he gets there, so that slingers and big ones come sooner.
@export var waves: PackedInt32Array = []
## So many of his first waves there come up as near as a run's very first, and
## all of them so much sooner after one another (a share), for he isn't there long.
@export_range(1, 20, 1) var near_waves: int = 1
@export_range(0.1, 1.0, 0.05) var wave_wait: float = 1.0
## Each time he has gone the whole way, so many more of them come (a share).
@export_range(0.0, 2.0, 0.05) var more_each_time: float = 0.0

@export_group("Between two places")
## He picks one of so many things to give up.
@export_range(1, 8, 1) var things: int = 1
## The Well gets back so much of its Health.
@export_range(0.0, 1.0, 0.01) var well_back: float = 0.0
## Every so many places he can begin again from there, with no less than this in the Well.
@export_range(1, 9, 1) var third: int = 1
@export_range(0.0, 1.0, 0.01) var third_well: float = 0.0

@export_group("What they say")
## From this place on (0 is the first) he is far gone, and they talk like it so
## long after he got there.
@export_range(0, 9, 1) var deep_from: int = 0
@export_range(0.0, 120.0, 0.5, "suffix:s") var deep_after: float = 0.0

@export_group("At his wall")
## He is at it this near the middle of what he has written on.
@export_range(0.0, 20.0, 0.1, "suffix:m") var wall_near: float = 0.0
## Blows for a mark, and seconds between two.
@export_range(1, 20, 1) var blows: int = 1
@export_range(0.0, 5.0, 0.05, "suffix:s") var blow_every: float = 0.0
## How long after the Thunderclast is down they say something, and how long
## after that again if he isn't at the wall by then.
@export_range(0.0, 60.0, 0.5, "suffix:s") var down_after: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var walk_after: float = 0.0
## How long it stays quiet after his mark, and then before they come.
@export_range(0.0, 60.0, 0.5, "suffix:s") var quiet_first: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var quiet_then: float = 0.0
## How many come out of the dark then, from how far off, and how long he looks at them.
@export_range(0, 400, 1) var comes: int = 0
@export_range(0.0, 200.0, 1.0, "suffix:m") var comes_from: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var comes_for: float = 0.0
## Meanwhile the picture goes up over his wall: this far up and back, looking this
## far down, in so many seconds.
@export var lift_up: float = 0.0
@export var lift_back: float = 0.0
@export_range(-90.0, 90.0, 0.5, "suffix:°") var lift_pitch: float = 0.0
@export_range(0.1, 60.0, 0.5, "suffix:s") var lift_for: float = 1.0
## And so much of the light stays, that their eyes are seen.
@export_range(0.0, 1.0, 0.05) var light_stays: float = 1.0
## The dark goes off him this fast once it is quiet, in seconds.
@export_range(0.1, 60.0, 0.5, "suffix:s") var light_comes: float = 1.0
