class_name FirstLook
extends CanvasLayer
## The first look down the lane, a test, off by default (spec v1.47): before a
## run begins the camera stands at the breaker, comes back over the outposts
## and the setup spots to the Well, and names each. Nothing on the lane moves
## until it is over, and any press ends it. LaneMap makes one when it is wanted.

## Over, after this many seconds, or cut short by a press.
signal ended(seconds: float, skipped: bool)

## After -- on the command line: on for that run.
const FLAG := "--look"
const PANEL := Color("0a0a0f", 0.85)
const TITLE := Color("f0ebe0")
const BODY := Color("b9b1a2")
const EDGE := 32.0

var map: LaneMap
var taln: Taln
var rig: CameraRig

var active: bool = false
var elapsed: float = 0.0
## Where it stops, in order: the ground framed and what is said there.
var stops: Array[Dictionary] = []

var _name: Label
var _line: Label


static func wanted(tuning: LaneTuning) -> bool:
	return tuning.first_look_on or FLAG in OS.get_cmdline_user_args()


func _ready() -> void:
	layer = 6
	visible = false
	_build()


## From the breaker, whatever was going on.
func begin() -> void:
	stops = _stops()
	elapsed = 0.0
	active = true
	visible = true
	taln.frozen = true
	taln.control_locked = true
	_frame()


func finish(skipped: bool = false) -> void:
	if not active:
		return
	active = false
	visible = false
	rig.end_look_elsewhere()
	# After this frame's physics: the press that ended it mustn't also act.
	taln.set_deferred(&"frozen", false)
	taln.set_deferred(&"control_locked", false)
	ended.emit(elapsed, skipped)


func length() -> float:
	return stops.size() * map.lane_tuning.first_look_stop_seconds


## The stop it is at or on its way to.
func at_stop() -> int:
	return clampi(floori(elapsed / map.lane_tuning.first_look_stop_seconds), 0, stops.size() - 1)


func _input(event: InputEvent) -> void:
	if active and event.is_pressed() and not event.is_echo() \
			and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
			or event is InputEventAction):
		get_viewport().set_input_as_handled()
		finish(true)


func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	if elapsed >= length():
		finish()
		return
	_frame()


## The camera glides to a stop as it begins, then stands.
func _frame() -> void:
	var t: LaneTuning = map.lane_tuning
	var i: int = at_stop()
	var at: Vector3 = stops[i].at
	if i > 0 and t.first_look_glide_seconds > 0.0:
		var from: Vector3 = stops[i - 1].at
		var share: float = (elapsed - i * t.first_look_stop_seconds) / t.first_look_glide_seconds
		at = from.lerp(at, smoothstep(0.0, 1.0, share))
	at.z += signf(map.well_position.z - stops[0].at.z) * t.first_look_lift
	rig.look_elsewhere(at, t.first_look_zoom)
	var said: Array[String] = stops[i].said
	_name.text = said[0]
	_line.text = said[1]


func _stops() -> Array[Dictionary]:
	var lane: Region = map.current
	var found: Array[Dictionary] = [{"at": lane.site.global_position, "said": UiText.LOOK_BREAKER}]
	var posts: Array = map.outposts[lane]
	if not posts.is_empty():
		found.append({"at": _middle(posts), "said": UiText.LOOK_OUTPOSTS})
	var near: Array = map.spots.duplicate()
	near.sort_custom(func(a: SetupSpot, b: SetupSpot) -> bool:
		return a.global_position.distance_squared_to(map.well_position) < b.global_position.distance_squared_to(map.well_position))
	near.resize(mini(near.size(), map.lane_tuning.first_look_spots))
	if not near.is_empty():
		found.append({"at": _middle(near), "said": UiText.LOOK_RINGS})
	found.append({"at": (map.well_position + taln.global_position) * 0.5, "said": UiText.LOOK_WELL})
	return found


func _middle(nodes: Array) -> Vector3:
	var sum := Vector3.ZERO
	for node: Node3D in nodes:
		sum += node.global_position
	return sum / nodes.size()


func _build() -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override(&"panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(EDGE))
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_name = _label(box, 28, TITLE)
	_line = _label(box, 18, BODY)
	var skip: Label = _label(box, 14, BODY.darkened(0.3))
	skip.text = UiText.LOOK_SKIP


func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
