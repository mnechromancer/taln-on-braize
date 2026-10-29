class_name CameraProfile
extends Resource
## How the camera frames one Aspect's playstyle (P2-17, spec v1.9). Set on
## the AspectDef; the CameraRig applies it when a cycle starts. Shared
## motion, shake and airborne numbers stay in CameraTuning, and so does the
## framing unless override_framing is on. Values live in
## data/tuning/camera/*.tres; the defaults here are deliberately zero.
##
## Modes: FOLLOW is the default third-person rig. OVERHEAD_CURSOR frees the
## mouse (confined to the window) and places structures at the cursor's
## ground point; the right stick moves a reticle. TARGET_LOCK holds a
## commander in frame on a key. VELOCITY_FOLLOWER eases the yaw behind fast
## movement, pulls out with speed and air time and leads the landing.
## OBSERVER is framing only.

enum Mode { FOLLOW, OVERHEAD_CURSOR, TARGET_LOCK, VELOCITY_FOLLOWER, OBSERVER }

@export var mode: Mode = Mode.FOLLOW

@export_group("Framing")
## Off, the framing below is ignored and CameraTuning's is used.
@export var override_framing: bool = false
@export_range(0.0, 50.0, 0.1, "suffix:m") var default_distance: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var zoom_min: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var zoom_max: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var default_pitch_deg: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var pitch_min_deg: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var pitch_max_deg: float = 0.0
@export_range(1.0, 179.0, 0.5, "suffix:°") var fov_deg: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var target_height: float = 0.0

@export_group("Cursor")
## How fast the right stick moves the reticle away from Taln.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var cursor_stick_speed: float = 0.0
## The stick reticle stays within this distance of Taln.
@export_range(0.0, 100.0, 0.5, "suffix:m") var cursor_max_distance: float = 0.0
## Yaw per D-pad press (gamepad orbit while the stick moves the reticle).
@export_range(0.0, 180.0, 1.0, "suffix:°") var orbit_step_deg: float = 0.0
## Orbit per pixel of middle-mouse drag.
@export_range(0.0, 2.0, 0.01, "suffix:°/px") var drag_orbit_deg: float = 0.0

@export_group("Lock")
## A lock takes the nearest live commander within this distance.
@export_range(0.0, 200.0, 0.5, "suffix:m") var lock_range: float = 0.0
@export_range(0.0, 1000.0, 1.0, "suffix:°/s") var lock_yaw_rate_deg: float = 0.0
## The camera looks at this share of the way from Taln to the target.
@export_range(0.0, 1.0, 0.01) var lock_frame_bias: float = 0.0
## Extra distance per meter between Taln and the target, up to lock_distance_max_add.
@export_range(0.0, 2.0, 0.01, "suffix:m/m") var lock_distance_per_m: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var lock_distance_max_add: float = 0.0
## How fast that extra distance eases in and out.
@export_range(0.0, 50.0, 0.1, "suffix:m/s") var lock_zoom_rate: float = 0.0

@export_group("Follower")
## Above this flat speed the yaw eases behind Taln's velocity.
@export_range(0.0, 100.0, 0.1, "suffix:m/s") var speed_threshold: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:/s") var yaw_ease_rate: float = 0.0
## Orbit input suspends the ease for this long.
@export_range(0.0, 10.0, 0.1, "suffix:s") var input_override_hold: float = 0.0
## Extra distance per m/s past speed_threshold, plus per second in the air, up to pullout_max.
@export_range(0.0, 5.0, 0.01, "suffix:m per m/s") var pullout_per_speed: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var airtime_pullout_rate: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:m") var pullout_max: float = 0.0
## Pitch added per m/s past speed_threshold (negative looks down), down to pitch_max_add.
@export_range(-10.0, 0.0, 0.1, "suffix:° per m/s") var pitch_per_speed: float = 0.0
@export_range(-60.0, 0.0, 0.5, "suffix:°") var pitch_max_add: float = 0.0
## How fast the pull-out and pitch ease toward their targets.
@export_range(0.0, 50.0, 0.1, "suffix:/s") var pullout_ease_rate: float = 0.0
## While airborne the camera looks ahead along the flat velocity this long,
## or until the landing if that comes sooner.
@export_range(0.0, 5.0, 0.05, "suffix:s") var lead_time: float = 0.0
