class_name SetupLabels
extends CanvasLayer
## A name over each setup spot on the lane map (P2-33, spec v1.24): which
## setup it is for, its level and how far the next one is, its Health when
## hurt. At the window's resolution, over the pixel render, so the whole-map
## view can be aimed by them.

const LIFT := 3.6
## How far out a name stands in the whole-map view, in ring radii.
const WIDE_OUT := 1.4
const FONT_SIZE := 14
const OUTLINE := 4

@export var map: LaneMap
@export var rig: CameraRig

var _labels: Dictionary[SetupSpot, Label] = {}


func _process(_delta: float) -> void:
	if map == null or rig == null:
		return
	var camera: Camera3D = rig.view_camera()
	for spot in map.spots:
		if not _labels.has(spot):
			_labels[spot] = _add_label()
		var label: Label = _labels[spot]
		var wide: bool = rig.wide_weight() > 0.5
		var side: float = signf(spot.global_position.x - map.map_bounds().get_center().x)
		# In the whole-map view the rings are small and close: the name stands
		# outside its ring, away from the lane's middle.
		var at: Vector3 = spot.global_position + (Vector3(side * spot.tuning.spot_radius * WIDE_OUT, 0.0, 0.0) if wide
				else Vector3.UP * LIFT)
		label.visible = not camera.is_position_behind(at)
		label.text = text_for(spot)
		label.reset_size()
		label.position = camera.unproject_position(at) - label.size * Vector2((0.5 - side * 0.5) if wide else 0.5, 0.5)


static func text_for(spot: SetupSpot) -> String:
	var name_text: String = UiText.SETUP_NAMES[spot.kind]
	if spot.level == 0:
		return UiText.SETUP_BARE % [name_text, roundi(spot.progress() * 100.0)]
	var text: String = UiText.SETUP_LEVEL % [name_text, spot.level]
	if not spot.is_maxed():
		text += UiText.SETUP_NEXT % roundi(spot.progress() * 100.0)
	if spot.health_share() < 0.995:
		text += UiText.SETUP_HEALTH % ceili(spot.health_share() * 100.0)
	return text


func _add_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_constant_override(&"outline_size", OUTLINE)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	add_child(label)
	return label
