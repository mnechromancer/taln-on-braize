class_name CameraRig
extends Node3D
## Third-person rig (spec §7.2). This node is the yaw pivot and follows the
## target; under it sit the pitch pivot, a SpringArm3D and the Camera3D.
## It moves in _process from the target's interpolated transform, so it opts
## out of physics interpolation.
##
## One camera behaviour (P2-31, spec v1.15): every shared-loop Aspect plays
## on the cursor camera, which frees the mouse and tracks a cursor on the
## ground. An Aspect's CameraProfile, applied when a cycle starts
## (apply_profile), changes only the framing and the aim aids: the
## Doomhunter's lock holds a commander in frame, and a held Heave opens the
## aim view (begin_aim_view): close behind Taln, facing the throw, in
## perspective. Aspects off the loop keep the default rig, which follows and
## orbits. The cursor's and the lock's API is neutral where a profile
## doesn't have them.
##
## TODO(spec §7.2): occluder fade to 30% (tuning.occluder_alpha). Until then
## the spring arm's collision is off (collision_mask 0 in the scene).

## The reticle's ring radii and lift off the ground.
const RETICLE_INNER := 0.55
const RETICLE_OUTER := 0.7
const RETICLE_LIFT := 0.06
const RETICLE_COLOR := Color("#D9A55B")
## How far down and up the cursor ray looks for ground.
const CURSOR_RAY_LENGTH := 200.0

signal lock_changed(slot: int)

@export var tuning: CameraTuning
@export var target: Node3D

## The station's swarm (commanders to lock) and ground (cursor and landing
## heights); set by the station, null until then.
var swarm: SwarmServer
var ground: StationGround
## The profile in use; null is the default rig.
var profile: CameraProfile
## Bargains (P2-19) stretch the lock's reach.
var lock_range_mult: float = 1.0
## The locked commander's swarm slot, or -1.
var locked_slot: int = -1
## The stick reticle's flat offset from Taln (cursor mode, gamepad).
var cursor_stick_offset: Vector3 = Vector3.ZERO

## Current zoom distance in meters.
var distance: float:
	get:
		return _distance
var pitch_deg: float:
	get:
		return _pitch_deg

## While set (a menu or window wants the mouse) a click doesn't recapture it.
var capture_locked: bool = false
## Set by PixelView (P3-02, RenderTuning ORTHO_SNAPPED): the camera is
## orthographic, its size what the perspective view would show at the focus
## point (2 x arm length x tan(fov / 2)), so every profile keeps its framing.
var orthographic: bool = false

var _pitch_deg: float = 0.0
var _distance: float = 0.0
var _trauma: float = 0.0
## Extra distance while the target (Taln) is airborne (P2-12).
var _air_zoom: float = 0.0
## Extra distance while locked (the farther the target, the more).
var _lock_zoom: float = 0.0
## The aim view (Heave held, spec v1.13 #12): on while aim_view, blended in
## and out by _aim_weight; the yaw it faces, and the yaw to return to.
var aim_view: bool = false
var _aim_weight: float = 0.0
var _aim_yaw: float = 0.0
var _return_yaw: float = 0.0
## The wide view (a charged Heave on the lane map, spec v1.22 #1): on while
## wide_view, blended by _wide_weight; the ground it frames (x, z).
var wide_view: bool = false
var _wide_weight: float = 0.0
## How much of the way from its own size to the wide view's the view has grown.
var _wide_share: float = 0.0
var _wide_bounds: Rect2 = Rect2()
## The world's own fog density while the wide view thins it (-1: untouched).
var _fog_density: float = -1.0
## Added to what the rig frames, in the world's axes: the lane map looks up
## its lane (spec v1.30). Gone in the wide view.
var look_ahead: Vector3 = Vector3.ZERO
## The ground (x, z) the view keeps to: near its edge the camera stops and he
## walks up the screen, with no more than past_edge metres of nothing in view
## (spec v1.40). No area: the camera follows him wherever he goes.
var view_bounds: Rect2 = Rect2()
var past_edge: float = 0.0
## A look elsewhere (the lane map's first look, spec v1.47): while on, the rig
## frames this ground in place of its target, from this many times as far off;
## eased back to the target by _elsewhere_weight once it ends.
var looks_elsewhere: bool = false
var _elsewhere: Vector3 = Vector3.ZERO
var _elsewhere_zoom: float = 1.0
var _elsewhere_weight: float = 0.0
var _locked_type: StringName = &""
## The cursor: set by checks and bots (wins over the mouse and the stick),
## whether the stick drove it last, its ground point this frame.
var _cursor_override: Variant = null
var _cursor_from_stick: bool = false
## No cursor until the mouse or stick has moved (headless runs have no mouse).
var _cursor_live: bool = false
var _cursor_point: Variant = null
var _drag_orbit: bool = false
var _reticle: MeshInstance3D
## The framing in use: the profile's, or CameraTuning's copied into a profile.
var _frame: CameraProfile

@onready var _pitch_pivot: Node3D = $PitchPivot
@onready var _spring_arm: SpringArm3D = $PitchPivot/SpringArm3D
@onready var _camera: Camera3D = $PitchPivot/SpringArm3D/Camera3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build_reticle()
	apply_profile(null)
	if target:
		global_position = _focus_point()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Switches to an Aspect's framing and mode (null: the default rig), back at
## its default distance and pitch, with no lock or cursor carried over.
func apply_profile(value: CameraProfile) -> void:
	profile = value
	_frame = profile if profile and profile.override_framing else _tuning_framing()
	_pitch_deg = _framing().default_pitch_deg
	_distance = _framing().default_distance
	_camera.fov = _framing().fov_deg
	_lock_zoom = 0.0
	_cursor_override = null
	_cursor_from_stick = false
	_cursor_live = false
	_cursor_point = null
	cursor_stick_offset = Vector3.ZERO
	_drag_orbit = false
	_set_lock(-1)
	if not capture_locked and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = play_mouse_mode()
	_apply_pitch_and_zoom()


func mode() -> CameraProfile.Mode:
	return profile.mode if profile else CameraProfile.Mode.FOLLOW


## The mouse mode play wants: confined to the window with a free cursor,
## captured otherwise.
func play_mouse_mode() -> Input.MouseMode:
	if aim_view:
		return Input.MOUSE_MODE_CAPTURED
	return Input.MOUSE_MODE_CONFINED if has_free_cursor() else Input.MOUSE_MODE_CAPTURED


## What the mouse should be after something else set it: menus hard-capture
## on close, which the free cursor turns back into confined (and the other
## way round), unless a window holds the mouse.
func recovered_mouse_mode(current: Input.MouseMode) -> Input.MouseMode:
	if capture_locked:
		return current
	if current == Input.MOUSE_MODE_CAPTURED or current == Input.MOUSE_MODE_CONFINED:
		return play_mouse_mode()
	return current


func _process(delta: float) -> void:
	var recovered: Input.MouseMode = recovered_mouse_mode(Input.mouse_mode)
	if recovered != Input.mouse_mode:
		Input.mouse_mode = recovered
	var stick: Vector2 = Input.get_vector("cam_orbit_left", "cam_orbit_right", "cam_orbit_up", "cam_orbit_down")
	_update_aim_view(delta)
	_wide_weight = move_toward(_wide_weight, 1.0 if wide_view else 0.0,
			delta / (tuning.wide_out_seconds if wide_view else tuning.wide_back_seconds))
	if not looks_elsewhere:
		_elsewhere_weight = lerpf(_elsewhere_weight, 0.0, 1.0 - exp(-tuning.elsewhere_blend_rate * delta))
		if _elsewhere_weight < 0.005:
			_elsewhere_weight = 0.0
	if aim_view:
		pass  # The stick steers the throw (Heave reads it).
	elif has_free_cursor():
		_move_stick_cursor(stick, delta)
	else:
		var stick_step: float = tuning.orbit_speed_deg * delta
		_orbit(-stick.x * stick_step, -stick.y * stick_step)
	_distance += Input.get_axis("cam_zoom_in", "cam_zoom_out") * tuning.zoom_rate * delta
	var airborne: bool = target is Taln and (target as Taln).airborne
	_air_zoom = move_toward(_air_zoom, tuning.airborne_zoom_add if airborne else 0.0,
			tuning.airborne_zoom_rate * delta)
	_update_lock(delta)
	_apply_pitch_and_zoom()
	_thin_fog()

	if target:
		var weight: float = 1.0 - exp(-tuning.follow_lerp_rate * delta)
		global_position = global_position.lerp(_focus_point(), weight)
	if has_free_cursor():
		_cursor_point = _find_cursor_point()
	_show_reticle()

	_update_shake(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mouse_release"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("lock_target"):
		if has_lock_aid():
			toggle_lock()
			get_viewport().set_input_as_handled()
	elif has_free_cursor() and event.is_action_pressed("cam_orbit_step_left"):
		_orbit(profile.orbit_step_deg, 0.0)
	elif has_free_cursor() and event.is_action_pressed("cam_orbit_step_right"):
		_orbit(-profile.orbit_step_deg, 0.0)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_MIDDLE:
			_drag_orbit = button.pressed and has_free_cursor()
		elif button.pressed and button.button_index == MOUSE_BUTTON_LEFT \
				and Input.mouse_mode != play_mouse_mode() and not capture_locked:
			Input.mouse_mode = play_mouse_mode()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("cam_zoom_in_step"):
			_distance -= tuning.zoom_step
		elif event.is_action_pressed("cam_zoom_out_step"):
			_distance += tuning.zoom_step
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if aim_view:
			pass  # The mouse steers the throw (Heave reads it).
		elif has_free_cursor():
			_cursor_from_stick = false
			_cursor_live = true
			if _drag_orbit:
				_orbit(-motion.relative.x * profile.drag_orbit_deg, -motion.relative.y * profile.drag_orbit_deg)
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_orbit(-motion.relative.x * tuning.mouse_sensitivity_deg,
					-motion.relative.y * tuning.mouse_sensitivity_deg)


## Adds screen-shake trauma, clamped to 0–1.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## How much the view shakes now, 0 to 1.
func trauma() -> float:
	return _trauma


## Yaw-only basis for camera-relative movement on the ground plane.
func get_ground_basis() -> Basis:
	return Basis(Vector3.UP, rotation.y)


# --- the free cursor ------------------------------------------------------------------

func has_free_cursor() -> bool:
	return mode() == CameraProfile.Mode.CURSOR


## The cursor's point on the ground, or null (no free cursor, or the ray
## found nothing).
func cursor_point() -> Variant:
	if not has_free_cursor():
		return null
	if _cursor_override != null:
		return _cursor_override
	return _cursor_point


## Pins the cursor to a world point (checks and bots); null hands it back
## to the mouse and stick.
func set_cursor_world(point: Variant) -> void:
	_cursor_override = point
	_cursor_point = point


func _move_stick_cursor(stick: Vector2, delta: float) -> void:
	if stick.is_zero_approx():
		return
	_cursor_from_stick = true
	_cursor_live = true
	var move: Vector3 = get_ground_basis() * Vector3(stick.x, 0.0, stick.y) * profile.cursor_stick_speed * delta
	cursor_stick_offset = (cursor_stick_offset + move).limit_length(profile.cursor_max_distance)


func _find_cursor_point() -> Variant:
	if _cursor_override != null:
		return _cursor_override
	if target == null or not _cursor_live:
		return null
	var foot: Vector3 = target.global_position
	if _cursor_from_stick:
		return _on_ground(foot + cursor_stick_offset)
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = _camera.project_ray_origin(mouse)
	var dir: Vector3 = _camera.project_ray_normal(mouse)
	# The wide view's camera stands farther off than the plain ray reaches.
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * maxf(CURSOR_RAY_LENGTH, _spring_arm.spring_length * 2.0))
	if target is CollisionObject3D:
		query.exclude = [(target as CollisionObject3D).get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit.position
	# Nothing hit: the plane at Taln's feet, then onto the ground there.
	var plane := Plane(Vector3.UP, foot.y)
	var on_plane: Variant = plane.intersects_ray(from, dir)
	return _on_ground(on_plane as Vector3) if on_plane != null else null


func _on_ground(point: Vector3) -> Vector3:
	if ground:
		point.y = ground.get_surface_height_at(point.x, point.z)
	return point


func _build_reticle() -> void:
	_reticle = MeshInstance3D.new()
	_reticle.name = "Reticle"
	_reticle.mesh = SkillBehavior.build_ring_mesh(RETICLE_INNER, RETICLE_OUTER, 32)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = RETICLE_COLOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_reticle.material_override = material
	_reticle.top_level = true
	_reticle.visible = false
	_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_reticle)


func _show_reticle() -> void:
	var point: Variant = cursor_point()
	var held_still: bool = target is Taln and (target as Taln).control_locked
	_reticle.visible = point != null and not aim_view and not held_still and not looks_elsewhere
	if point != null:
		_reticle.global_position = (point as Vector3) + Vector3.UP * RETICLE_LIFT
		_reticle.scale = Vector3.ONE * marker_scale()


# --- the lock (an aim aid; the Doomhunter's) ----------------------------------------------

func has_lock_aid() -> bool:
	return profile != null and profile.lock_aid


func is_locked() -> bool:
	return locked_slot >= 0


## The locked commander's position, or Vector3.INF.
func lock_position() -> Vector3:
	return swarm.get_enemy_position(locked_slot) if is_locked() and swarm else Vector3.INF


## Locks the nearest live commander in range, or drops the lock if one is held.
## Returns whether a lock is held afterwards.
func toggle_lock() -> bool:
	if is_locked():
		_set_lock(-1)
		return false
	_set_lock(_nearest_commander())
	return is_locked()


func _nearest_commander() -> int:
	if swarm == null or target == null or not has_lock_aid():
		return -1
	var best: int = -1
	var best_dist: float = profile.lock_range * lock_range_mult
	for slot: int in swarm.get_commander_slots():
		var at: Vector3 = swarm.get_enemy_position(slot)
		var d: float = _flat(at - target.global_position).length()
		if d < best_dist:
			best = slot
			best_dist = d
	return best


func _set_lock(slot: int) -> void:
	var changed: bool = slot != locked_slot
	locked_slot = slot
	_locked_type = swarm.get_enemy_type_id(slot) if slot >= 0 and swarm else &""
	if changed:
		lock_changed.emit(slot)


## The lock frames: the focus leans toward the commander (_focus_point) and
## the camera pulls out with the distance to it. It never turns the camera;
## the cursor camera's yaw is the player's.
func _update_lock(delta: float) -> void:
	if not has_lock_aid():
		_lock_zoom = 0.0
		return
	# The commander died, or its slot went to something else.
	if is_locked() and (not swarm.is_enemy_alive(locked_slot) or swarm.get_enemy_type_id(locked_slot) != _locked_type):
		_set_lock(-1)
	var want_zoom: float = 0.0
	if is_locked():
		var to: Vector3 = _flat(lock_position() - target.global_position)
		want_zoom = minf(profile.lock_distance_per_m * to.length(), profile.lock_distance_max_add)
	_lock_zoom = move_toward(_lock_zoom, want_zoom, profile.lock_zoom_rate * delta)


# --- shared -------------------------------------------------------------------------------

func _framing() -> CameraProfile:
	return _frame


func _tuning_framing() -> CameraProfile:
	var f := CameraProfile.new()
	f.default_distance = tuning.default_distance
	f.zoom_min = tuning.zoom_min
	f.zoom_max = tuning.zoom_max
	f.default_pitch_deg = tuning.default_pitch_deg
	f.pitch_min_deg = tuning.pitch_min_deg
	f.pitch_max_deg = tuning.pitch_max_deg
	f.fov_deg = tuning.fov_deg
	f.target_height = tuning.target_height
	return f


func _orbit(yaw_deg: float, pitch_deg: float) -> void:
	rotation.y += deg_to_rad(yaw_deg)
	_pitch_deg += pitch_deg


func _apply_pitch_and_zoom() -> void:
	var f: CameraProfile = _framing()
	_pitch_deg = clampf(_pitch_deg, f.pitch_min_deg, f.pitch_max_deg)
	_distance = clampf(_distance, f.zoom_min, f.zoom_max)
	_pitch_pivot.rotation.x = deg_to_rad(clampf(_pitch_deg, -89.0, 0.0))
	_spring_arm.spring_length = _distance * _elsewhere_times() + _air_zoom + _lock_zoom
	_camera.fov = f.fov_deg
	var w: float = aim_weight()
	if w > 0.0:
		_pitch_pivot.rotation.x = lerp_angle(_pitch_pivot.rotation.x, deg_to_rad(tuning.aim_pitch_deg), w)
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, tuning.aim_distance, w)
		_camera.fov = lerpf(f.fov_deg, tuning.aim_fov_deg, w)
	var wide: float = wide_weight()
	if wide > 0.0:
		_pitch_pivot.rotation.x = lerp_angle(_pitch_pivot.rotation.x, deg_to_rad(tuning.wide_pitch_deg), wide)
		# In even steps: each moment makes the view so many times as big. Added
		# metre by metre it doubled in its first two frames (spec v1.50 #1).
		var near: float = _spring_arm.spring_length
		var far: float = _wide_arm()
		_spring_arm.spring_length = near * pow(far / maxf(near, 0.01), wide)
		_wide_share = clampf((_spring_arm.spring_length - near) / maxf(far - near, 0.01), 0.0, 1.0)
	else:
		_wide_share = 0.0
	if orthographic and w <= 0.0:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = CameraRig.ortho_size(_spring_arm.spring_length, _camera.fov)
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE


## The orthographic size (visible height, metres) matching a perspective view
## of this field of view at this distance.
static func ortho_size(arm_length: float, fov_deg: float) -> float:
	return 2.0 * arm_length * tan(deg_to_rad(fov_deg) * 0.5)


## The camera the rig drives (PixelView mirrors it).
func view_camera() -> Camera3D:
	return _camera


func _focus_point() -> Vector3:
	var at: Vector3 = target.get_global_transform_interpolated().origin
	if is_locked():
		var lock: Vector3 = lock_position()
		at = at.lerp(Vector3(lock.x, at.y, lock.z), profile.lock_frame_bias)
	at += look_ahead * (1.0 - aim_weight())
	if _elsewhere_weight > 0.0:
		at = at.lerp(Vector3(_elsewhere.x, at.y, _elsewhere.z), smoothstep(0.0, 1.0, _elsewhere_weight))
	at = _kept_in_view(at)
	if _wide_share > 0.0:
		# With the view's size, so that the ground slides one way as it grows.
		var centre: Vector2 = _wide_bounds.get_center()
		at = at.lerp(Vector3(centre.x, at.y, centre.y), _wide_share)
	return at + Vector3.UP * lerpf(_framing().target_height, tuning.aim_target_height, aim_weight())


## at, moved so that the ground in view around it keeps to view_bounds. Along
## an axis too short to fill the screen it stays where it is.
func _kept_in_view(at: Vector3) -> Vector3:
	if not view_bounds.has_area() or aim_weight() > 0.0:
		return at
	var half: Vector2 = _ground_in_view() * 0.5
	var inner: Rect2 = view_bounds.grow(past_edge)
	# The rig frames a point over the ground; the ground at the screen's middle lies this much farther up it.
	var on: Vector2 = Vector2(-sin(rotation.y), -cos(rotation.y)) * _framing().target_height / tan(-_view_pitch())
	for axis in 2:
		var low: float = inner.position[axis] + half[axis] - on[axis]
		var high: float = inner.end[axis] - half[axis] - on[axis]
		if low <= high:
			at[axis * 2] = clampf(at[axis * 2], low, high)
	return at


## The size (x, z) of the ground the profile's framing shows, at its own distance.
func _ground_in_view() -> Vector2:
	var high: float = CameraRig.ortho_size(_distance * _elsewhere_times(), _framing().fov_deg)
	var window: Vector2 = get_viewport().get_visible_rect().size
	var across: float = high * window.x / maxf(window.y, 1.0)
	var deep: float = high / maxf(sin(-_view_pitch()), 0.1)
	var turn := Vector2(absf(cos(rotation.y)), absf(sin(rotation.y)))
	return Vector2(turn.x * across + turn.y * deep, turn.y * across + turn.x * deep)


func _view_pitch() -> float:
	return deg_to_rad(clampf(_pitch_deg, -89.0, 0.0))


# --- the aim view (a held Heave) ----------------------------------------------------------

## Swings the camera close behind Taln, facing yaw (radians, as rotation.y),
## and captures the mouse so its motion steers the throw.
func begin_aim_view(yaw: float) -> void:
	if not aim_view:
		_return_yaw = rotation.y
	aim_view = true
	_aim_yaw = yaw
	if not capture_locked:
		Input.mouse_mode = play_mouse_mode()


## Turns the aim view to face yaw.
func set_aim_yaw(yaw: float) -> void:
	_aim_yaw = yaw


## Back to the profile's framing and the yaw from before the aim.
func end_aim_view() -> void:
	if not aim_view:
		return
	aim_view = false
	if not capture_locked:
		Input.mouse_mode = play_mouse_mode()


## 0 in the profile's framing, 1 fully in the aim view (eased).
func aim_weight() -> float:
	return smoothstep(0.0, 1.0, _aim_weight)


func _update_aim_view(delta: float) -> void:
	var rate: float = 1.0 - exp(-tuning.aim_blend_rate * delta)
	_aim_weight = lerpf(_aim_weight, 1.0 if aim_view else 0.0, rate)
	if aim_view:
		rotation.y = lerp_angle(rotation.y, _aim_yaw, rate)
	elif _aim_weight > 0.0:
		rotation.y = lerp_angle(rotation.y, _return_yaw, rate)
		if _aim_weight < 0.01:
			_aim_weight = 0.0
			rotation.y = _return_yaw


# --- a look elsewhere (the lane map's first look) -----------------------------------------

## Frames the ground at at in place of the target, zoom times as far off. The
## first call jumps there; the next ones only move what is framed.
func look_elsewhere(at: Vector3, zoom: float) -> void:
	_elsewhere = at
	_elsewhere_zoom = zoom
	if looks_elsewhere:
		return
	looks_elsewhere = true
	_elsewhere_weight = 1.0
	_apply_pitch_and_zoom()
	global_position = _focus_point()


## Back to the target, eased.
func end_look_elsewhere() -> void:
	looks_elsewhere = false


## How much farther off the rig stands for it now (1: not at all).
func _elsewhere_times() -> float:
	return lerpf(1.0, _elsewhere_zoom, smoothstep(0.0, 1.0, _elsewhere_weight))


# --- the wide view (a charged Heave on the lane map) --------------------------------------

## Pulls the camera out until bounds (ground x, z) is all in frame, centred.
func begin_wide_view(bounds: Rect2) -> void:
	_wide_bounds = bounds
	wide_view = true


## Back to the profile's framing on Taln.
func end_wide_view() -> void:
	wide_view = false


## 0 in the profile's framing, 1 fully in the wide view (eased).
func wide_weight() -> float:
	return smoothstep(0.0, 1.0, _wide_weight)


## Fog hides by distance, and the wide view stands ten times farther off: its
## density falls as the arm grows, and goes back with the view.
func _thin_fog() -> void:
	var environment: Environment = get_world_3d().environment
	if environment == null or not tuning.wide_clears_fog:
		return
	if wide_weight() > 0.0:
		if _fog_density < 0.0:
			_fog_density = environment.fog_density
		environment.fog_density = _fog_density / marker_scale()
	elif _fog_density >= 0.0:
		environment.fog_density = _fog_density
		_fog_density = -1.0


## How much more ground the view shows than the profile's default framing
## (1 or more): markers drawn on the ground grow by it to stay readable.
func marker_scale() -> float:
	return maxf(_spring_arm.spring_length / maxf(_framing().default_distance, 0.01), 1.0)


## The arm length whose view holds all of _wide_bounds at the wide pitch and
## the rig's yaw: the ground's width across the screen and its depth
## foreshortened by the pitch, against the window's shape.
func _wide_arm() -> float:
	var right := Vector2(cos(rotation.y), -sin(rotation.y))
	var ahead := Vector2(-sin(rotation.y), -cos(rotation.y))
	var half: Vector2 = _wide_bounds.size * 0.5
	var across: float = 0.0
	var up: float = 0.0
	for corner: Vector2 in [half, Vector2(half.x, -half.y)]:
		across = maxf(across, absf(corner.dot(right)))
		up = maxf(up, absf(corner.dot(ahead)))
	up *= sin(deg_to_rad(-tuning.wide_pitch_deg))
	var window: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = window.x / maxf(window.y, 1.0)
	var height: float = 2.0 * maxf(up, across / maxf(aspect, 0.01)) * tuning.wide_margin
	return height / (2.0 * tan(deg_to_rad(_framing().fov_deg) * 0.5))


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _update_shake(delta: float) -> void:
	_trauma = maxf(_trauma - tuning.trauma_decay * delta, 0.0)
	var offset: float = tuning.shake_max_offset * tuning.shake_global_scale * _trauma * _trauma
	# The aim view sits over Taln's shoulder; shake jitters around it.
	_camera.h_offset = tuning.aim_shoulder_offset * aim_weight() + randf_range(-1.0, 1.0) * offset
	_camera.v_offset = randf_range(-1.0, 1.0) * offset
