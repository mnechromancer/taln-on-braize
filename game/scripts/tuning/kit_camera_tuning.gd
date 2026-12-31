class_name KitCameraTuning
extends Resource
## The four-kit run's camera (P2-41, spec v1.54). Values live in
## data/tuning/kits/kit_camera_tuning.tres; the defaults here are neutral.

@export_group("Turning")
@export_range(0.0, 1.0, 0.005, "suffix:°/px") var mouse_deg: float = 0.0
@export_range(0.0, 720.0, 1.0, "suffix:°/s") var stick_deg: float = 0.0
@export_range(-89.0, 89.0, 1.0, "suffix:°") var pitch_lowest_deg: float = 0.0
@export_range(-89.0, 89.0, 1.0, "suffix:°") var pitch_highest_deg: float = 0.0
@export_range(-89.0, 89.0, 1.0, "suffix:°") var start_pitch_deg: float = 0.0

@export_group("Behind his shoulder")
@export_range(1.0, 170.0, 1.0, "suffix:°") var fov_deg: float = 60.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var distance: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:m") var height: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:m") var shoulder: float = 0.0
## At full speed (fast_speed): this much farther off, this much wider.
@export_range(0.0, 100.0, 1.0, "suffix:m/s") var slow_speed: float = 0.0
@export_range(0.0, 100.0, 1.0, "suffix:m/s") var fast_speed: float = 0.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var fast_distance: float = 0.0
@export_range(0.0, 90.0, 1.0, "suffix:°") var fast_fov_deg: float = 0.0
## High up: farther off per metre of height; the lift while he is in the air.
@export_range(0.0, 2.0, 0.01) var height_distance: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var air_lift: float = 0.0
## It leans with his fall by this share of the angle he falls at.
@export_range(0.0, 1.0, 0.01) var fall_lean: float = 0.0
## It comes down after him by no more than this, or he falls behind his own buttons.
@export_range(0.0, 10.0, 0.05, "suffix:m") var fall_behind: float = 10.0
## Stone between him and the camera draws it in; this close at the nearest.
@export_range(0.0, 5.0, 0.05, "suffix:m") var nearest: float = 0.0
## And this much higher up then, and nearer to straight behind him.
@export_range(0.0, 5.0, 0.05, "suffix:m") var near_lift: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var near_side: float = 0.0
## His head stays this near to the middle of the picture then, going by half of its height.
@export_range(0.0, 1.0, 0.05) var near_head: float = 1.0

@export_group("Sight")
@export_range(1.0, 20.0, 0.1) var sight_zoom: float = 1.0
@export_range(1.0, 20.0, 0.1) var sight_zoom_least: float = 1.0
@export_range(1.0, 20.0, 0.1) var sight_zoom_most: float = 1.0
@export_range(0.0, 2.0, 0.01, "suffix:s") var sight_seconds: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:m") var sight_height: float = 0.0

@export_group("The whole map, from behind")
## For a wound-up throw: far enough back for all of it, this steep.
@export_range(1.0, 170.0, 1.0, "suffix:°") var map_fov_deg: float = 60.0
@export_range(-89.0, 0.0, 1.0, "suffix:°") var map_pitch_deg: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var map_seconds: float = 0.0

@export_group("Over the map")
@export_range(1.0, 170.0, 1.0, "suffix:°") var over_fov_deg: float = 60.0
@export_range(-89.0, 0.0, 1.0, "suffix:°") var over_pitch_deg: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:m") var over_distance: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:m") var over_least: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:m") var over_most: float = 0.0
## The cursor this near an edge of the window (a share of its height) moves the view.
@export_range(0.0, 0.5, 0.005) var over_edge: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:m/s") var over_pan_speed: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var over_seconds: float = 0.0

@export_group("Under the map")
@export_range(1.0, 170.0, 1.0, "suffix:°") var under_fov_deg: float = 60.0
@export_range(0.0, 50.0, 0.1, "suffix:m") var under_distance: float = 0.0
@export_range(-20.0, 0.0, 0.1, "suffix:m") var under_height: float = 0.0
@export_range(0.0, 89.0, 1.0, "suffix:°") var under_pitch_add_deg: float = 0.0
@export_range(0.0, 89.0, 1.0, "suffix:°") var under_pitch_least_deg: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var under_seconds: float = 0.0
## What is behind everything from down there.
@export var under_role: StringName = &"sky"

@export_group("Blows")
@export_range(0.0, 20.0, 0.1, "suffix:/s") var shake_decay: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:°") var shake_deg: float = 0.0
