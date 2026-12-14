class_name CameraProfile
extends Resource
## How the camera frames one Aspect's playstyle (P2-17, spec v1.9). Set on
## the AspectDef; the CameraRig applies it when a cycle starts. Shared
## motion, shake and airborne numbers stay in CameraTuning, and so does the
## framing unless override_framing is on. Values live in
## data/tuning/camera/*.tres; the defaults here are deliberately zero.
##
## One camera behaviour (P2-31, spec v1.15): every shared-loop Aspect plays
## on CURSOR, which frees the mouse (confined to the window), tracks a
## cursor on the ground (the right stick moves a reticle) and aims and
## places Surges at it. An Aspect changes only its framing and its aim aids:
## lock_aid lets a key hold a commander in frame. FOLLOW is the default
## third-person rig, for Aspects off the loop.

enum Mode { FOLLOW, CURSOR }

@export var mode: Mode = Mode.FOLLOW
## Aim aid: lock_target holds the nearest commander in frame (the Lock group).
@export var lock_aid: bool = false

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
## The camera looks at this share of the way from Taln to the target.
@export_range(0.0, 1.0, 0.01) var lock_frame_bias: float = 0.0
## Extra distance per meter between Taln and the target, up to lock_distance_max_add.
@export_range(0.0, 2.0, 0.01, "suffix:m/m") var lock_distance_per_m: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var lock_distance_max_add: float = 0.0
## How fast that extra distance eases in and out.
@export_range(0.0, 50.0, 0.1, "suffix:m/s") var lock_zoom_rate: float = 0.0
