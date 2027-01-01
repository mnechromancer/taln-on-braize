class_name KitRootsTuning
extends Resource
## What hangs under the map of the four-kit run (P2-112, spec v2.26, KitRoots).
## Values live in data/tuning/kits/kit_roots_tuning.tres; the defaults here are
## blank.

@export var on: bool = false
## How much bigger the Thunderclast's are than a Fortress's.
@export_range(0.1, 5.0, 0.01) var breaker_size: float = 1.0
## One that has let go: how fast it sinks away more and more, how much it turns,
## and how deep it is gone.
@export_range(0.0, 50.0, 0.1, "suffix:m/s²") var sinks: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:rad/s") var turns: float = 0.0
@export_range(1.0, 200.0, 1.0, "suffix:m") var gone_at: float = 60.0
## How long one takes to grow down again.
@export_range(0.05, 10.0, 0.05, "suffix:s") var grows: float = 1.0
## How far the end of the Well's strands swings for each metre they are long, how
## fast, how much of their light is left a metre farther down, and how long one
## takes to go out.
@export_range(0.0, 1.0, 0.001) var sway: float = 0.0
@export_range(0.0, 10.0, 0.05) var sway_speed: float = 0.0
@export_range(0.5, 1.0, 0.005) var dims: float = 1.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var goes_out: float = 1.0
## The next to go shakes.
@export_range(0.0, 1.0, 0.005, "suffix:rad") var shakes: float = 0.0
## How dark their stone is down there, and how bright what burns in it.
@export_range(0.0, 1.0, 0.01) var dark: float = 0.0
@export_range(0.0, 2.0, 0.01) var lit: float = 1.0
## They may say something about one he sees as near as this, after so long down
## there; about one that has let go no longer than this ago.
@export_range(0.0, 200.0, 0.5, "suffix:m") var sees: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var looks: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var just_fell: float = 0.0
## How far widened a strand is for each metre it is off, so that it still shows.
@export_range(0.0, 0.02, 0.0001, "suffix:m") var widens: float = 0.0
## How near to the line from the eye to him nothing of them is drawn.
@export_range(0.0, 10.0, 0.05, "suffix:m") var clear: float = 0.0
