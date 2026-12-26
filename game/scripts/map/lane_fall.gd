class_name LaneFall
extends CanvasLayer
## The end of a held run on the lane map (spec v1.50). The last breaker comes
## down, the camera pulls out to the whole lane, and a light runs from the
## breaker to the Well and takes every enemy it passes. The end screen waits
## until it is over; any press after a moment cuts it short. The run is over
## and counted before it begins, so nothing in here pays, counts or harms.
## It also shows the breaker cracking as its hold is worn (crack()).

## Over, after its full length or cut short by a press.
signal ended(skipped: bool)
## The light leaves the breaker; it is at the Well fall_sweep_seconds later.
signal light_left

const SOURCE := &"fall"
const LIGHT := &"honor"
const PALETTE: Palette = preload("res://data/art/palette.tres")
const TITLE_SIZE := 72
## Where the title stands, as a share of the screen's height.
const TITLE_AT := 0.3
## The light is a wall this high with a glow this long behind it (m).
const FRONT_HEIGHT := 3.0
const FRONT_DEPTH := 1.2
const GLOW_LENGTH := 16.0
const GLOW_ALPHA := 0.3
## How far apart the discs stand that take the swarm along the front (m).
const TAKE_STEP := 6.0

var map: LaneMap
var taln: Taln
var rig: CameraRig
var swarm: SwarmServer

var active: bool = false
## Real seconds since the breaker fell.
var elapsed: float = 0.0
## Where the light is, from the breaker (0) to the Well (1).
var front: float = 0.0

var _lane: Region
var _breaker: LaneBreaker
var _beacon: Node3D
var _crack_left: float = 0.0
var _frame_scale: float = 1.0
var _skipped: bool = false
var _dark: ColorRect
var _title: Label
var _wall: MeshInstance3D
var _glow: MeshInstance3D
var _ring: FlashRing


func _ready() -> void:
	layer = 35
	_dark = ColorRect.new()
	_dark.color = Color(0.0, 0.0, 0.0, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title = Label.new()
	_title.text = UiText.OUTCOME_HELD
	_title.visible = false
	_title.add_theme_font_size_override(&"font_size", TITLE_SIZE)
	_title.add_theme_constant_override(&"outline_size", 12)
	_title.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.anchor_top = TITLE_AT
	_title.anchor_bottom = TITLE_AT
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_title)
	_wall = _build_light(Vector3(1.0, FRONT_HEIGHT, FRONT_DEPTH), 0.95)
	_glow = _build_light(Vector3(1.0, 0.05, GLOW_LENGTH), GLOW_ALPHA)
	_ring = FlashRing.new()
	_ring.color = PALETTE.color(LIGHT)
	add_child(_ring)


## The hold of lane's breaker has crossed a third: it shakes and flashes.
func crack(lane: Region) -> void:
	var t: LaneTuning = map.lane_tuning
	if active or t.fall_crack_seconds <= 0.0:
		return
	_take(lane)
	_crack_left = t.fall_crack_seconds
	if _breaker:
		_breaker.thirds += 1
	_flash(lane.site.global_position, map.region_tuning.site_radius * 2.0, t.fall_crack_seconds)
	rig.add_trauma(t.fall_crack_trauma)


## Begins at the breaker that fell last. False where there is nothing to show:
## one still stands (a run ended by hand), or it is tuned off.
func begin() -> bool:
	var t: LaneTuning = map.lane_tuning
	if active or _lane == null or t.fall_sweep_seconds <= 0.0 or not map.standing_lanes().is_empty():
		return false
	active = true
	elapsed = 0.0
	front = 0.0
	_crack_left = 0.0
	_skipped = false
	var heave := taln.loadout.get_behavior(&"heave") as Heave
	if heave:
		heave.cancel_aim()
	taln.control_locked = true
	taln.loadout.process_mode = Node.PROCESS_MODE_DISABLED
	taln.health.set_invulnerable(SOURCE, true)
	taln.agony.set_suspended(SOURCE, true)
	(map.get_node(^"Catalysis") as Catalysis).hold(SOURCE, true)
	(map.get_node(^"SpawnDirector") as SpawnDirector).frozen = true
	swarm.set_frozen(true)
	# Nothing is left to do on the lane, so nothing says it.
	var names := map.get_node_or_null(^"SetupLabels") as CanvasLayer
	if names:
		names.visible = false
	_flash(_lane.site.global_position, map.region_tuning.site_radius * 4.0, t.fall_sink_seconds)
	rig.add_trauma(1.0)
	Engine.time_scale = t.fall_stop_scale
	return true


## The breaker that is falling; the map names it as it falls.
func fell(lane: Region) -> void:
	_take(lane)


func finish(skipped: bool) -> void:
	if not active:
		return
	active = false
	Engine.time_scale = 1.0
	_wall.visible = false
	_glow.visible = false
	_title.visible = false
	_dark.color.a = map.lane_tuning.fall_dark
	ended.emit(skipped)


## How long it all takes, in real seconds.
func length() -> float:
	var t: LaneTuning = map.lane_tuning
	return t.fall_sweep_after + t.fall_sweep_seconds + t.fall_rest_seconds + t.fall_dark_seconds


func _input(event: InputEvent) -> void:
	if active and not _skipped and elapsed >= map.lane_tuning.fall_skip_after and event.is_pressed() and not event.is_echo() \
			and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
			or event is InputEventAction):
		get_viewport().set_input_as_handled()
		_skipped = true
		elapsed = maxf(elapsed, length() - map.lane_tuning.fall_dark_seconds)


func _process(delta: float) -> void:
	# Real time: this frame's delta was scaled as it stood when the frame began.
	var real: float = delta / maxf(_frame_scale, 0.001)
	_frame_scale = Engine.time_scale
	if active:
		elapsed += real
		_play()
	elif _crack_left > 0.0:
		_crack_left = maxf(_crack_left - real, 0.0)
		_pose(_crack_left / map.lane_tuning.fall_crack_seconds, 0.0)


func _play() -> void:
	var t: LaneTuning = map.lane_tuning
	Engine.time_scale = t.fall_stop_scale if elapsed < t.fall_stop_seconds else 1.0
	# It goes down slowly and then all at once.
	var sunk: float = clampf((elapsed - t.fall_stop_seconds) / t.fall_sink_seconds, 0.0, 1.0)
	_pose(1.0 - sunk, sunk * sunk)
	if elapsed >= t.fall_view_after:
		rig.begin_wide_view(map.map_bounds())
	var was: float = front
	front = clampf((elapsed - t.fall_sweep_after) / t.fall_sweep_seconds, 0.0, 1.0)
	if front > 0.0 and was <= 0.0:
		light_left.emit()
	if front > was:
		_sweep(was, front)
	if front >= 1.0 and was < 1.0:
		_flash(map.well_position, map.region_tuning.site_radius * 3.0, t.fall_rest_seconds)
		_title.visible = true
	_wall.visible = front > 0.0 and front < 1.0
	_glow.visible = _wall.visible
	var dark_from: float = length() - t.fall_dark_seconds
	_dark.color.a = t.fall_dark * clampf((elapsed - dark_from) / maxf(t.fall_dark_seconds, 0.001), 0.0, 1.0)
	if elapsed >= length():
		finish(_skipped)


## The light goes from one share of the way to another, and takes what stood between.
func _sweep(from: float, to: float) -> void:
	var start: Vector3 = _lane.site.global_position
	var bounds: Rect2 = map.map_bounds()
	var toward: float = signf(map.well_position.z - start.z)
	# It starts at the map's end behind the breaker, so nothing is left standing there.
	var first: float = bounds.position.y if toward > 0.0 else bounds.end.y
	var last: float = map.well_position.z
	var z_from: float = lerpf(first, last, from)
	var z_to: float = lerpf(first, last, to)
	var steps: int = maxi(ceili(absf(z_to - z_from) / TAKE_STEP), 1)
	for i in steps:
		var z: float = lerpf(z_from, z_to, float(i + 1) / steps)
		var x: float = bounds.position.x
		while x <= bounds.end.x:
			swarm.kill_in_radius(Vector3(x, 0.0, z), TAKE_STEP, INF)
			x += TAKE_STEP
	var centre := Vector3(bounds.get_center().x, 0.0, z_to)
	_wall.global_position = centre + Vector3.UP * FRONT_HEIGHT * 0.5
	_wall.scale = Vector3(bounds.size.x, 1.0, 1.0)
	_glow.global_position = centre + Vector3(0.0, 0.1, -toward * GLOW_LENGTH * 0.5)
	_glow.scale = Vector3(bounds.size.x, 1.0, 1.0)


func _take(lane: Region) -> void:
	if _lane == lane:
		return
	_lane = lane
	_breaker = map.breakers.get(lane)
	_beacon = lane.site.get_node_or_null(^"Beacon") as Node3D
	if _beacon:
		# Moved every frame here, so the engine's own smoothing would only smear it.
		_beacon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The breaker shaken by strength (0 to 1) and gone by a share, its beacon with it.
func _pose(strength: float, gone: float) -> void:
	if _breaker:
		_breaker.pose(strength, gone, map.lane_tuning.fall_depth)
	if _beacon:
		_beacon.scale = Vector3(maxf(1.0 - gone, 0.01), 1.0, maxf(1.0 - gone, 0.01))


func _flash(at: Vector3, radius: float, seconds: float) -> void:
	_ring.time = seconds
	_ring.show_at(Vector3(at.x, 0.0, at.z), radius)


func _build_light(size: Vector3, alpha: float) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(PALETTE.color(LIGHT), alpha)
	material.disable_fog = true
	# After the pixel render's outline pass, as FlashRing.
	material.render_priority = 1
	var box := BoxMesh.new()
	box.size = size
	var out := MeshInstance3D.new()
	out.mesh = box
	out.material_override = material
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	out.top_level = true
	out.visible = false
	add_child(out)
	return out
