class_name KitNoticedTuning
extends Resource
## What they talk about after a run, if something was unlike his other runs (P2-118,
## spec v2.32, KitNoticed). Values live in data/tuning/kits/kit_noticed_tuning.tres.
## Each of these is where a thing begins to stand out: at twice as much it stands out
## twice as far, and what stands out farthest is what they talk about.

## Off: they say what belongs to the station, as before.
@export var on: bool = false
## After the first time he Holds a station they talk about the station, unless
## something stands out this far.
@export_range(1.0, 5.0, 0.05) var first_time: float = 1.0
## No farther than this, and dice of so much on top, so it isn't the same thing each time.
@export_range(1.0, 5.0, 0.05) var farthest: float = 1.0
@export_range(0.0, 2.0, 0.05) var dice: float = 0.0

@export_group("Him")
## Down so often; and so often by the same kind of them, or so much of what he took was theirs.
@export_range(1, 20, 1) var downs: int = 1
@export_range(1, 20, 1) var downs_by: int = 1
@export_range(0.05, 1.0, 0.01) var share_by: float = 1.0
## Never down, and no more than this off his Health in the whole run. Once it is known what
## a run takes off him, no more than this share of that.
@export_range(0.0, 500.0, 5.0) var unhurt: float = 0.0
@export_range(0.05, 1.0, 0.05) var unhurt_share: float = 0.05
## He ran into a stone if he was as fast as this.
@export_range(0.0, 60.0, 1.0, "suffix:m/s") var ram_speed: float = 0.0
## One kit in his hand for so much of the run, with more than one to choose from.
@export_range(0.05, 1.0, 0.01) var one_kit: float = 1.0

@export_group("Them and the Well")
## Held with no more than this left of the Well, or with at least this.
@export_range(0.0, 1.0, 0.01) var close: float = 0.0
@export_range(0.0, 1.0, 0.01) var whole: float = 1.0
## Held, and the Thunderclast had so far to go.
@export_range(0.0, 100.0, 1.0, "suffix:m") var near: float = 0.0

@export_group("His other runs")
## What one is like is known after so many.
@export_range(1, 20, 1) var runs_known: int = 1
## So many times as often as in his others, and no fewer than this: into stones, under the
## map, under one landing, elites.
@export_range(1.0, 5.0, 0.05) var unusual: float = 1.0
@export var more: Dictionary[StringName, int] = {}
## So much longer or shorter than they are.
@export_range(1.0, 5.0, 0.05) var longer: float = 1.0
@export_range(0.05, 1.0, 0.05) var shorter: float = 1.0
## Closed so many times in a row at one station.
@export_range(1, 20, 1) var closed: int = 1
## All of them he ever broke at his stations.
@export var totals: Array[int] = []

@export_group("His best")
## More than ever before, and no less than this, gets a line on the end screen.
@export var least: Dictionary[StringName, int] = {}
