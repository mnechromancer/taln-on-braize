class_name LaneTuning
extends Resource
## The lane map (P2-33, spec v1.21): three lanes between the Well and three
## breakers, a wave down each on one timer, the Well's Health, and what fells
## a breaker. Also the lane map's settings for Heave's charged shot and the
## weight of a landing. Values live in data/tuning/lane_tuning.tres; the
## defaults here are deliberately zero. First-playable placeholders.

@export_group("Waves")
## Seconds from the cycle's start to the first wave.
@export_range(0.0, 120.0, 0.5, "suffix:s") var first_wave_delay: float = 0.0
## Seconds between waves; every standing breaker sends one at once.
@export_range(1.0, 300.0, 0.5, "suffix:s") var wave_interval: float = 1.0
## Walkers in a lane's first wave, and how many each later wave adds.
@export_range(0, 200, 1) var wave_size: int = 0
@export_range(0.0, 50.0, 0.1) var wave_growth: float = 0.0
## Every nth wave brings a commander down each lane (0: never).
@export_range(0, 50, 1) var commander_every: int = 0
## 0 keeps every walker alive however far Taln is (the slice despawns them).
@export_range(0.0, 500.0, 1.0, "suffix:m") var despawn_distance: float = 0.0

@export_group("The Well")
@export_range(1.0, 100000.0, 1.0) var well_hp: float = 1.0
## Walkers this near leave the lane's flow and attack it; they hit it at its body.
@export_range(0.0, 30.0, 0.1, "suffix:m") var well_pull_radius: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var well_body_radius: float = 0.0

@export_group("Breakers")
## Seconds Taln must stand in a breaker's site, in all, for it to fall.
@export_range(0.0, 600.0, 0.5, "suffix:s") var breaker_hold_seconds: float = 0.0
## Each kill of a kit break made inside the site takes this off the hold.
@export_range(0.0, 10.0, 0.05, "suffix:s") var break_cut_per_kill: float = 0.0

@export_group("Taln on a lane")
## Walkers within this distance of Taln turn on him while he stands at lane
## level; above aggro_height (on the high ground between lanes) they pass by.
@export_range(0.0, 30.0, 0.1, "suffix:m") var aggro_radius: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:m") var aggro_height: float = 0.0

@export_group("Lane readout")
## The HUD's count of each lane: discs this far apart along it, this wide.
@export_range(1.0, 60.0, 0.5, "suffix:m") var probe_step: float = 1.0
@export_range(1.0, 60.0, 0.5, "suffix:m") var probe_radius: float = 1.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var probe_interval: float = 0.05

@export_group("Heave, the charged shot")
## Held, Heave's landing runs out along the aim this fast (0: the aim view of
## spec v1.13 #12 instead).
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var heave_charge_rate: float = 0.0
## A charged shot's arc peaks at apex × (distance / reach), no lower than
## this share of apex: power is height, and height is the landing's weight.
@export_range(0.05, 1.0, 0.01) var heave_charge_min_apex: float = 1.0
## The far shot (spec v1.22, a test): the charge's rate grows this fast while
## held, so a long hold crosses the map.
@export_range(0.0, 500.0, 0.5, "suffix:m/s²") var heave_charge_accel: float = 0.0
## The farthest a charged shot lands (0: the overcharge's reach).
@export_range(0.0, 500.0, 1.0, "suffix:m") var heave_charge_max_reach: float = 0.0
## The highest a charged shot's arc peaks (0: no cap).
@export_range(0.0, 200.0, 0.5, "suffix:m") var heave_charge_apex_cap: float = 0.0
## While charging, the camera pulls out to the whole map and stays there until he lands.
@export var heave_charge_wide_view: bool = false

@export_group("Landing weight")
## A landing that hits at least this many holds the world for hit_stop_seconds
## (real time) at hit_stop_scale.
@export_range(1, 100, 1) var hit_stop_min_hits: int = 1
@export_range(0.0, 0.5, 0.005, "suffix:s") var hit_stop_seconds: float = 0.0
@export_range(0.01, 1.0, 0.01) var hit_stop_scale: float = 1.0
## The crater: its size as a share of the strike's radius, and how long it stays.
@export_range(0.0, 1.0, 0.01) var crater_share: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var crater_seconds: float = 0.0
## How long the landing's count stays on screen.
@export_range(0.0, 10.0, 0.1, "suffix:s") var count_seconds: float = 0.0
