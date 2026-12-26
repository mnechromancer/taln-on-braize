class_name CameraTuning
extends Resource
## Camera rig numbers (core-systems-spec §7.2). Values live in
## data/tuning/camera_tuning.tres; the defaults here are deliberately zero.

@export_group("Framing")
@export_range(0.0, 50.0, 0.1, "suffix:m") var default_distance: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var zoom_min: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var zoom_max: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var default_pitch_deg: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var pitch_min_deg: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var pitch_max_deg: float = 0.0
@export_range(1.0, 179.0, 0.5, "suffix:°") var fov_deg: float = 0.0
## Height above the target's origin that the rig looks at.
@export_range(0.0, 5.0, 0.05, "suffix:m") var target_height: float = 0.0

@export_group("Motion")
@export_range(0.0, 100.0, 0.1, "suffix:/s") var follow_lerp_rate: float = 0.0
@export_range(0.0, 1000.0, 1.0, "suffix:°/s") var orbit_speed_deg: float = 0.0
@export_range(0.0, 2.0, 0.01, "suffix:°/px") var mouse_sensitivity_deg: float = 0.0
## Distance change per mouse-wheel notch.
@export_range(0.0, 10.0, 0.1, "suffix:m") var zoom_step: float = 0.0
## Distance change per second while a zoom button is held.
@export_range(0.0, 50.0, 0.1, "suffix:m/s") var zoom_rate: float = 0.0

@export_group("Collision")
@export_range(0.0, 2.0, 0.01, "suffix:m") var spring_margin: float = 0.0
## Opacity of geometry between the camera and Taln.
@export_range(0.0, 1.0, 0.01) var occluder_alpha: float = 0.0

@export_group("Shake")
@export_range(0.0, 10.0, 0.1, "suffix:/s") var trauma_decay: float = 0.0
## Camera offset at trauma 1.0, before the global scale.
@export_range(0.0, 5.0, 0.01, "suffix:m") var shake_max_offset: float = 0.0
## Player setting; multiplies all shake.
@export_range(0.0, 2.0, 0.05) var shake_global_scale: float = 0.0
@export_range(0.0, 1.0, 0.05) var shoulder_wall_trauma: float = 0.0
## Trauma per m/s of fall speed when Taln lands, past landing_trauma_min_speed (P2-12).
@export_range(0.0, 0.2, 0.005) var landing_trauma_per_speed: float = 0.0
@export_range(0.0, 50.0, 0.5, "suffix:m/s") var landing_trauma_min_speed: float = 0.0

@export_group("Airborne")
## While Taln is airborne the camera pulls out this much farther, easing at airborne_zoom_rate.
@export_range(0.0, 20.0, 0.1, "suffix:m") var airborne_zoom_add: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:/s") var airborne_zoom_rate: float = 0.0

@export_group("Aim view")
## Heave's held aim (spec v1.13 #12): the camera swings close behind Taln,
## facing the throw, in perspective whatever the render's projection.
@export_range(0.0, 30.0, 0.1, "suffix:m") var aim_distance: float = 0.0
@export_range(-90.0, 0.0, 0.5, "suffix:°") var aim_pitch_deg: float = 0.0
@export_range(1.0, 179.0, 0.5, "suffix:°") var aim_fov_deg: float = 0.0
## The point the aim view looks at, above Taln's feet.
@export_range(0.0, 5.0, 0.05, "suffix:m") var aim_target_height: float = 0.0
## How far right of Taln the aim view sits (over his shoulder), so the arc
## reads as a curve rather than a line straight ahead.
@export_range(-5.0, 5.0, 0.05, "suffix:m") var aim_shoulder_offset: float = 0.0
## How fast the camera blends into and out of the aim view.
@export_range(0.0, 50.0, 0.5, "suffix:/s") var aim_blend_rate: float = 0.0

@export_group("Wide view")
## A charged Heave on the lane map (spec v1.22 #1): the camera pulls out
## until the whole map is in frame, at this pitch, with this much room around
## it (1 = edge to edge).
@export_range(-90.0, 0.0, 0.5, "suffix:°") var wide_pitch_deg: float = 0.0
@export_range(1.0, 2.0, 0.01) var wide_margin: float = 1.0
## How long the camera takes out to the wide view and back (spec v1.50 #1).
@export_range(0.01, 5.0, 0.05, "suffix:s") var wide_out_seconds: float = 1.0
@export_range(0.01, 5.0, 0.05, "suffix:s") var wide_back_seconds: float = 1.0
## How fast the camera comes back to Taln from the look down the lane (spec v1.47).
@export_range(0.0, 50.0, 0.5, "suffix:/s") var elsewhere_blend_rate: float = 0.0
## Thins the fog as the camera pulls out, so the whole map is as bright as the
## play view (spec v1.24 #7); off, the fog darkens it with distance.
@export var wide_clears_fog: bool = false
