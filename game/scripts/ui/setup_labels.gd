class_name SetupLabels
extends CanvasLayer
## A name over each setup spot on the lane map (P2-33, spec v1.24): which
## setup it is for, its level and how far the next one is, its Health when
## hurt. At the window's resolution, over the pixel render, so the whole-map
## view can be aimed by them.

const LIFT := 3.6
## Over an outpost's top.
const OUTPOST_LIFT := 1.0
## How far out a name stands in the whole-map view, in ring radii.
const WIDE_OUT := 1.4
const FONT_SIZE := 14
const OUTLINE := 4

@export var map: LaneMap
@export var rig: CameraRig

var _outpost_labels: Dictionary[LaneOutpost, Label] = {}
var _labels: Dictionary[SetupSpot, Label] = {}


func _process(_delta: float) -> void:
	if map == null or rig == null:
		return
	var camera: Camera3D = rig.view_camera()
	for spot in map.spots:
		if not _labels.has(spot):
			_labels[spot] = _add_label()
		var label: Label = _labels[spot]
		_place(label, camera, spot.global_position, spot.tuning.spot_radius, LIFT, text_for(spot))
	for lane in map.regions:
		for outpost: LaneOutpost in map.outposts.get(lane, []):
			if not _outpost_labels.has(outpost):
				_outpost_labels[outpost] = _add_label()
			var name_label: Label = _outpost_labels[outpost]
			_place(name_label, camera, outpost.global_position, outpost.tuning.outpost_radius,
					LaneOutpost.HEIGHT + OUTPOST_LIFT, outpost_text(outpost, map.front_outpost(lane)))
			name_label.visible = name_label.visible and outpost.is_standing()


## Puts a name over the ring at at; in the whole-map view the rings are small
## and close, so it stands outside its ring, away from the lane's middle.
func _place(label: Label, camera: Camera3D, ring_at: Vector3, radius: float, lift: float, text: String) -> void:
	var wide: bool = rig.wide_weight() > 0.5
	var side: float = signf(ring_at.x - map.map_bounds().get_center().x)
	var at: Vector3 = ring_at + (Vector3(side * radius * WIDE_OUT, 0.0, 0.0) if wide else Vector3.UP * lift)
	label.visible = not camera.is_position_behind(at)
	label.text = text
	label.reset_size()
	label.position = camera.unproject_position(at) - label.size * Vector2((0.5 - side * 0.5) if wide else 0.5, 0.5)


## An outpost's Health; the one in front also says what it needs.
static func outpost_text(outpost: LaneOutpost, front: LaneOutpost) -> String:
	var text: String = UiText.OUTPOST_NAME % ceili(outpost.health_share() * 100.0)
	if outpost == front:
		text += "\n" + UiText.outpost_need(outpost.open, outpost.on_taln)
	elif outpost.on_taln:
		text += "\n" + UiText.OUTPOST_ON_TALN
	return text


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
