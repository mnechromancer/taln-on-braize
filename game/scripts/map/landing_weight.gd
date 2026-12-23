class_name LandingWeight
extends Node3D
## The weight of a Meteor landing on the lane map (P2-33, spec v1.21): a
## landing that strikes leaves a crater the size of its strike, shows its
## count, and, when it hits enough, holds the world for a few frames.
## Presentation only: it changes no damage and no income.

const PALETTE: Palette = preload("res://data/art/palette.tres")
const CRATER_ROLE := &"sky"
const CRATER_LIFT := 0.04
## A fresh crater's opacity: a scorch on the ground, not a hole in it.
const CRATER_ALPHA := 0.55
## The count's place on screen when it isn't at the landing: under the HUD's lane rows.
const COUNT_Y := 190.0
## How far under the landing it stands, in pixels, clear of Taln's feet.
const COUNT_UNDER := 26.0
const COUNT_OUTLINE := 6
## How far it keeps from a panel of the HUD.
const COUNT_CLEAR := 6.0

@export var tuning: LaneTuning
@export var taln: Taln
## The count stands under the landing it counts (spec v1.36). Off, it is at the
## top of the screen.
@export var count_at_landing: bool = true
## Whose panels the count keeps clear of (spec v1.43).
@export var hud: Hud

## The last landing's hits (0 before any), for the HUD's count and the checks.
var last_hits: int = 0
## Seconds the count still shows.
var count_left: float = 0.0
## Where that landing was.
var count_at: Vector3 = Vector3.ZERO
## Landings that held the world this cycle.
var hit_stops: int = 0

var _craters: Array[MeshInstance3D] = []
var _label: Label
var _impact: Impact
var _frame_scale: float = 1.0


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position.y = COUNT_Y
	_label.add_theme_font_size_override(&"font_size", 28)
	_label.add_theme_constant_override(&"outline_size", COUNT_OUTLINE)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.visible = false
	layer.add_child(_label)
	_watch()
	taln.loadout.skill_added.connect(func(_skill: SkillDef, _behavior: SkillBehavior) -> void: _watch())


func _watch() -> void:
	var impact := taln.loadout.get_behavior(&"impact") as Impact
	if impact == null or impact == _impact:
		return
	_impact = impact
	impact.impacted.connect(_on_impacted)


func _process(delta: float) -> void:
	# Real time: the count runs through a hit-stop. This frame's delta was
	# scaled by the time scale as it stood when the frame began.
	var real: float = delta / maxf(_frame_scale, 0.001)
	_frame_scale = Engine.time_scale
	count_left = maxf(count_left - real, 0.0)
	_label.visible = count_left > 0.0
	_label.modulate.a = clampf(count_left / maxf(tuning.count_seconds * 0.4, 0.01), 0.0, 1.0)
	if _label.visible:
		_place_count()
	for crater: MeshInstance3D in _craters.duplicate():
		var left: float = float(crater.get_meta(&"left")) - delta
		crater.set_meta(&"left", left)
		if left <= 0.0:
			_craters.erase(crater)
			crater.queue_free()
		else:
			(crater.material_override as StandardMaterial3D).albedo_color.a = CRATER_ALPHA * clampf(left / tuning.crater_seconds, 0.0, 1.0)


## Under the landing, wherever the camera has gone since, and on the screen.
func _place_count() -> void:
	var rig: CameraRig = taln.loadout.camera_rig
	if not count_at_landing or rig == null:
		return
	_label.reset_size()
	var room: Vector2 = _label.get_viewport_rect().size - _label.size
	var at: Vector2 = rig.view_camera().unproject_position(count_at) + Vector2(-_label.size.x * 0.5, COUNT_UNDER)
	_label.position = at.clamp(Vector2.ZERO, room.max(Vector2.ZERO))
	if hud == null:
		return
	# He walks on, the landing slides down the screen, and a panel would cover it.
	for panel: Rect2 in hud.covers():
		if panel.grow(COUNT_CLEAR).intersects(Rect2(_label.position, _label.size)):
			var above: bool = panel.get_center().y > _label.get_viewport_rect().get_center().y
			_label.position.y = panel.position.y - _label.size.y - COUNT_CLEAR if above else panel.end.y + COUNT_CLEAR


func _on_impacted(fall_speed: float, hits: int) -> void:
	var at: Vector3 = taln.global_position
	var radius: float = _impact.strike_for(fall_speed, hits).y
	if tuning.crater_seconds > 0.0 and radius > 0.0:
		_add_crater(at, radius * tuning.crater_share)
	if hits <= 0:
		return
	last_hits = hits
	count_at = at
	count_left = tuning.count_seconds
	_label.text = (UiText.STAR_COUNT if _impact.star_strike.y > 0.0 else UiText.LANDING_COUNT) % hits
	if hits >= tuning.hit_stop_min_hits and tuning.hit_stop_seconds > 0.0 and is_equal_approx(Engine.time_scale, 1.0):
		hit_stops += 1
		Engine.time_scale = tuning.hit_stop_scale
		get_tree().create_timer(tuning.hit_stop_seconds, true, false, true).timeout.connect(func() -> void:
			if is_equal_approx(Engine.time_scale, tuning.hit_stop_scale):
				Engine.time_scale = 1.0)


func _add_crater(at: Vector3, radius: float) -> void:
	var crater := MeshInstance3D.new()
	crater.top_level = true
	crater.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 9
	crater.mesh = disc
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(PALETTE.color(CRATER_ROLE), CRATER_ALPHA)
	# Drawn after PixelView's outline pass, as FlashRing is.
	material.render_priority = 1
	crater.material_override = material
	crater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crater.set_meta(&"left", tuning.crater_seconds)
	add_child(crater)
	crater.global_position = at + Vector3.UP * CRATER_LIFT
	_craters.append(crater)


## Craters on the ground now.
func crater_count() -> int:
	return _craters.size()
