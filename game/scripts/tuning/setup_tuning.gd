class_name SetupTuning
extends Resource
## The lane map's setups (P2-33, spec v1.24): fixed spots along the lane, each
## for one setup (a tower, a wall or a mending stone), raised, upgraded and
## repaired by landing on it. Per-level arrays hold level 1 first. Values live
## in data/tuning/setup_tuning.tres; the defaults here are deliberately zero.
## First-playable placeholders.

@export_group("Landing on a spot")
## A landing this near the spot's middle works it.
@export_range(0.1, 20.0, 0.1, "suffix:m") var spot_radius: float = 0.1
## Within pin_radius it counts whole; at the spot's edge, edge_share of it.
@export_range(0.0, 20.0, 0.1, "suffix:m") var pin_radius: float = 0.0
@export_range(0.0, 1.0, 0.01) var edge_share: float = 0.0
## A landing falling at full_speed or faster does 1 work; slower, in
## proportion; under min_speed (a step off a ledge), none.
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var min_speed: float = 0.0
@export_range(0.1, 60.0, 0.1, "suffix:m/s") var full_speed: float = 1.0
## Seconds after a landing before the same spot can be worked again.
@export_range(0.0, 60.0, 0.5, "suffix:s") var rest_seconds: float = 0.0
## Work each level takes; its size is the highest level.
@export var level_work: Array[float] = []
## Share of its Health a standing setup gets back per 1 work.
@export_range(0.0, 1.0, 0.01) var repair_share: float = 0.0

@export_group("Tower")
@export var tower_hp: Array[float] = []
@export var tower_damage: Array[float] = []
@export_range(0.05, 10.0, 0.05, "suffix:s") var tower_interval: float = 1.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var tower_range: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var tower_burst_radius: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var tower_pull_radius: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var tower_body_radius: float = 0.0

@export_group("Wall")
## The whole wall's Health, shared by its posts.
@export var wall_hp: Array[float] = []
@export_range(1, 20, 1) var wall_posts: int = 1
@export_range(0.1, 5.0, 0.05, "suffix:m") var wall_post_radius: float = 0.1
## Walkers this near a post attack it.
@export_range(0.0, 30.0, 0.1, "suffix:m") var wall_pull_radius: float = 0.0

@export_group("Mending stone")
@export var mend_hp: Array[float] = []
## Health a second it gives every construct within mend_radius.
@export var mend_rate: Array[float] = []
@export_range(0.0, 60.0, 0.5, "suffix:m") var mend_radius: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var mend_pull_radius: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var mend_body_radius: float = 0.0


func max_level() -> int:
	return level_work.size()


## Work a landing does distance from the spot's middle at fall_speed (0 to 1).
func work_for(distance: float, fall_speed: float) -> float:
	if distance > spot_radius or fall_speed < min_speed:
		return 0.0
	var off: float = clampf((distance - pin_radius) / maxf(spot_radius - pin_radius, 0.01), 0.0, 1.0)
	return lerpf(1.0, edge_share, off) * clampf(fall_speed / full_speed, 0.0, 1.0)
