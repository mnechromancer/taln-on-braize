class_name RenderTuning
extends Resource
## The pixel render (Art Direction v1.2, Rendered as pixels; spec v1.11, P3-02).
## Values live in data/tuning/render_tuning.tres; the defaults here are
## deliberately neutral.

enum CameraProjection { PERSPECTIVE, ORTHO_SNAPPED }

## Off: the world renders straight to the window, as before P3-02.
@export var enabled: bool = false
## The palette the outline, crease and seam roles below are read from.
@export var palette: Palette

@export_group("Resolution")
## The internal height the world renders at, before the whole-number upscale.
## The scale is the integer that brings window height / scale nearest this.
@export_range(90, 1080, 1, "suffix:px") var target_internal_height: int = 360
## Extra internal pixels rendered on every side, so the snapped camera's
## sub-pixel shift never shows an edge.
@export_range(0, 8, 1, "suffix:px") var snap_margin: int = 0

@export_group("Camera")
## PERSPECTIVE keeps the rig's camera; ORTHO_SNAPPED makes it orthographic
## (size from each profile's distance and field of view) and snaps it to the
## internal pixel grid so still geometry never crawls.
@export var projection: CameraProjection = CameraProjection.PERSPECTIVE

@export_group("Outline")
@export var outline_enabled: bool = false
## Silhouettes: a depth jump of at least this (in metres) between neighbouring
## internal pixels draws the darker side in the outline role.
@export_range(0.0, 20.0, 0.01, "suffix:m") var outline_depth_threshold: float = 0.0
## Creases: neighbours whose normals differ by at least this (1 - dot) draw the
## crease role, scaled by how lit the pixel already is (only Invested light
## catches an edge).
@export_range(0.0, 2.0, 0.01) var outline_normal_threshold: float = 0.0
@export var outline_role: StringName = &"sky"
@export var crease_role: StringName = &"bone"
@export_range(0.0, 1.0, 0.01) var crease_strength: float = 0.0

@export_group("Light")
## Light on the environment falls off in this many hard steps.
@export_range(1, 16, 1) var light_steps: int = 1
## How far the 4x4 ordered (Bayer) dither pushes a pixel across a step edge (0:
## hard bands, 1: a full step).
@export_range(0.0, 1.0, 0.01) var dither_strength: float = 0.0

@export_group("Well seams")
## The Well glowing up through cracks in the ground: a world-space Voronoi crack
## net of this cell size, these crack widths, this share of edges lit.
@export var seam_role: StringName = &"well_glow"
@export_range(0.5, 64.0, 0.1, "suffix:m") var seam_cell: float = 8.0
@export_range(0.0, 1.0, 0.01, "suffix:m") var seam_width: float = 0.0
@export_range(0.0, 1.0, 0.01) var seam_share: float = 0.0
@export_range(0.0, 8.0, 0.01) var seam_glow: float = 0.0

@export_group("Lane map")
## How far the lane's floor goes from ground base toward ground mid, and its lit
## colour from ground mid toward bone (spec v1.28); 0 leaves it as the high
## ground beside it. And the lane map's own fog: the camera stands far enough
## off for the station's to eat the floor.
@export_range(0.0, 1.0, 0.01) var lane_floor_lift: float = 0.0
@export_range(0.0, 1.0, 0.01) var lane_floor_lit_lift: float = 0.0
@export_range(0.0, 0.1, 0.001) var lane_fog_density: float = 0.0

@export_group("Pixel layer")
## The 2D layer's ground decals (P3-04): drawn at this many metres per texel
## (about one internal pixel at the default framings), projected straight down
## through this depth.
@export_range(0.005, 0.5, 0.005, "suffix:m") var decal_texel: float = 0.05
@export_range(0.05, 8.0, 0.05, "suffix:m") var decal_depth: float = 1.0
## Each decal's glow of its own colour on top of the ground's light: the breaker
## site's ring and the Well pools.
@export_range(0.0, 8.0, 0.01) var site_ring_glow: float = 0.0
@export_range(0.0, 8.0, 0.01) var well_pool_glow: float = 0.0


## The whole-number upscale for a window this tall: the integer that brings the
## internal height nearest the target, at least 1.
static func scale_for(window_height: int, target_height: int) -> int:
	if target_height <= 0:
		return 1
	return maxi(1, roundi(float(window_height) / float(target_height)))


## The internal size (before the snap margin) for a window: its size divided by
## the scale, rounded up so the upscaled image always covers the window.
static func internal_size_for(window: Vector2i, target_height: int) -> Vector2i:
	return internal_size_at(window, scale_for(window.y, target_height))


## The whole-number upscale that leaves at least this many lines, where the
## window has them.
static func scale_leaving(window_height: int, lines: int) -> int:
	return maxi(1, window_height / maxi(1, lines))


static func internal_size_at(window: Vector2i, s: int) -> Vector2i:
	return Vector2i(ceili(float(window.x) / s), ceili(float(window.y) / s))
