class_name KitBodyTuning
extends TalnTuning
## Taln's body on the four-kit run (P2-41, spec v1.54): what TalnTuning has,
## and how he slides, leaps, goes under the map and comes back. Values live in
## data/tuning/kits/kit_body_tuning.tres; the defaults here are deliberately zero.

@export_group("Running")
## How quickly he picks up and drops speed on foot (a share per second, eased).
@export_range(0.0, 60.0, 0.5, "suffix:/s") var run_rate: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:/s") var stop_rate: float = 0.0
## Over a run he slides: speed he loses, how far he can steer it, and how many
## times as fast he brakes when he pushes back.
@export_range(0.0, 60.0, 0.1, "suffix:m/s²") var slide_grip: float = 0.0
@export_range(0.0, 720.0, 1.0, "suffix:°/s") var slide_turn_deg: float = 0.0
@export_range(0.0, 20.0, 0.1) var slide_brake_mult: float = 0.0
## He never goes faster than this.
@export_range(0.0, 200.0, 1.0, "suffix:m/s") var top_speed: float = 0.0
## A fall slower than this is a step down: no landing.
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var landing_speed: float = 0.0

@export_group("Mending")
## Seconds without a blow before he mends by himself, and how fast.
@export_range(0.0, 20.0, 0.1, "suffix:s") var mend_delay: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:/s") var mend_rate: float = 0.0
## Under this share of his Health the edges of the screen are red and he hears his heart.
@export_range(0.0, 1.0, 0.01) var last_share: float = 0.0

@export_group("Space")
## The leap on Space: how far, how high at the top, how long until the next.
@export_range(0.0, 50.0, 0.5, "suffix:m") var leap_distance: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var leap_height: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var leap_cooldown: float = 0.0
## Nobody can touch him this long as he leaves.
@export_range(0.0, 5.0, 0.05, "suffix:s") var leap_safe_time: float = 0.0
## Space in the air: straight down at this speed or faster (a share of his own
## speed, plus this), keeping this share of his way over the ground.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var drop_speed: float = 0.0
@export_range(0.0, 5.0, 0.01) var drop_speed_share: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var drop_speed_add: float = 0.0
@export_range(0.0, 1.0, 0.01) var drop_keep: float = 0.0

@export_group("Under the map")
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var under_speed: float = 0.0
@export_range(0.0, 200.0, 0.5, "suffix:/s") var under_mend_rate: float = 0.0
## How deep he goes, and how long going down or up takes.
@export_range(0.0, 20.0, 0.1, "suffix:m") var under_depth: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var under_seconds: float = 0.0
## Coming up: his own speed upward, whom he throws off, how long they reel,
## and how long until he can go down again.
@export_range(0.0, 50.0, 0.1, "suffix:m/s") var rise_speed: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var rise_radius: float = 0.0
@export_range(0.0, 500.0, 0.5) var rise_damage: float = 0.0
@export_range(0.0, 100.0, 0.5) var rise_push: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var rise_stagger: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var under_cooldown: float = 0.0

## The left button down there: a blow up at whoever walks over him.
@export_range(0.0, 10.0, 0.05, "suffix:s") var below_interval: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var below_radius: float = 0.0
@export_range(0.0, 500.0, 0.5) var below_damage: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var below_lift: float = 0.0

@export_group("Going down")
## How long he lies there, and how long nobody can touch him once he is back.
@export_range(0.0, 30.0, 0.1, "suffix:s") var down_seconds: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:s") var back_safe_time: float = 0.0

@export_group("Buttons")
## Pressed this long before it is ready, a button still counts once it is.
@export_range(0.0, 1.0, 0.01, "suffix:s") var press_early: float = 0.0
