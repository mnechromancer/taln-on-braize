class_name Heave
extends SurgeBehavior
## Heave, Meteor's starting Surge (Stoneward, Cohesion; P2-12): a pillar of
## stone shoves up under Taln and flings him, so he lands in the crowd. Only
## from the ground: the ground throws him, he never jumps (spec v1.4 #3). The
## arc peaks apex meters up; Taln's mass (Impact's levels) shortens his reach.
##
## On the shared loop (spec v1.13 #12) a tap lands him at the cursor, no
## nearer than HeaveAimTuning.min_reach and no farther than his reach
## (reach()). Held, the camera swings behind him into its aim view and an
## arc of dots shows the flight: the mouse (or right stick) turns the throw
## and moves the landing nearer or farther. Past his reach the arc takes
## Toa'uma's colour and the throw is the overcharge, up to reach ×
## overcharge_mult, the arc's apex rising with it; release throws. Off the
## loop, or with no cursor, it flies its full reach along the aim as before.
##
## The charged shot (P2-33, spec v1.21; on while charge_rate > 0, which the
## lane map sets): held, there is no aim view. The throw follows the cursor
## and its landing runs out from min_reach at charge_rate, through reach and
## on into the overcharge, until release. The arc of a charged shot peaks at
## apex × (distance / reach), no lower than charge_min_apex of it: a longer
## shot flies higher and lands harder, and the ring shows Impact's strike.
##
## The far shot (spec v1.22, a test): with charge_bounds set, a charge pulls
## the camera out to the whole of it and holds that view until he lands. The
## landing runs out faster the longer it is held (charge_accel), as far as
## charge_max_reach, and never past the bounds; the arc stops rising at
## charge_apex_cap.
##
## level_params keys: distance (m, the reach before mass), apex (m).

## The falling star (spec v1.42, a test; FallingStar sets it): while
## star_ready, a held charge needs no time. The landing goes straight to the
## cursor, anywhere inside charge_bounds, on an arc star_apex high under
## star_gravity times his weight, and Toa'uma has no part in it.

signal star_aimed(aiming: bool)
signal star_thrown

const AIM: HeaveAimTuning = preload("res://data/tuning/heave_aim_tuning.tres")
const PALETTE: Palette = preload("res://data/art/palette.tres")
## The landing ring's radii, as a share of its radius.
const RING_INNER := 0.85

@export var pillar_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var pillar_time: float = 0.0
@export_range(0.1, 3.0, 0.05, "suffix:m") var pillar_radius: float = 0.6

## The held aim: its yaw (as CameraRig rotation.y) and landing distance.
var aim_yaw: float = 0.0
var aim_reach: float = 0.0
## The charged shot's rate (m/s; 0: the aim view) and its lowest arc.
var charge_rate: float = 0.0
var charge_min_apex: float = 1.0
## The far shot: how fast the charge's rate grows (m/s²), the farthest it
## lands (m; 0: the overcharge's reach), the highest its arc peaks (m; 0: no
## cap), and the ground (x, z) the camera shows and the landing stays inside
## (no area: no wide view, no edge).
var charge_accel: float = 0.0
var charge_max_reach: float = 0.0
var charge_apex_cap: float = 0.0
var charge_bounds: Rect2 = Rect2()
## How far inside charge_bounds a landing stays.
const BOUNDS_INSET := 1.0
## Seconds after a release to see Taln leave the ground before the wide view closes anyway.
const WIDE_GRACE := 0.5
## The wide view closes this long before he lands, so that the camera is most
## of the way back on him when he strikes (spec v1.50 #2).
const CLOSE_BEFORE := 0.4

## The share of its height at which a falling star's wide view ends.
const STAR_CLOSE_AT := 0.5

var star_ready: bool = false
var star_apex: float = 0.0
var star_gravity: float = 1.0
## The star is in the air: the wide view ends as it starts down.
var star_close: bool = false
## The shot being held, or thrown, is the star.
var _star: bool = false

var _aiming: bool = false
## Seconds the charge has been held.
var _charge_time: float = 0.0
## The wide view is open; after a release, until he has flown and landed.
var _wide: bool = false
var _wide_flew: bool = false
var _wide_grace: float = 0.0
## The height he was thrown from.
var _left_at: float = 0.0
## True while a charged shot is held and thrown: its arc scales with its power.
var _charged: bool = false
## Set for the one cast a release makes: the throw's direction and distance.
var _pending_dir: Vector3 = Vector3.ZERO
var _pending_reach: float = -1.0
var _pillar: MeshInstance3D
var _pillar_left: float = 0.0
var _pillar_base: Vector3 = Vector3.ZERO
var _arc: MultiMeshInstance3D
var _arc_material := StandardMaterial3D.new()
var _ring: MeshInstance3D
var _mark: MeshInstance3D
## The mark's radius as a share of the rig's marker scale.
const MARK_SHARE := 0.35

@onready var _flash: FlashRing = $Flash


func _ready() -> void:
	_flash.color = pillar_color
	_flash.time = pillar_time
	_pillar = MeshInstance3D.new()
	_pillar.top_level = true
	_pillar.visible = false
	_pillar.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var column := CylinderMesh.new()
	column.top_radius = pillar_radius
	column.bottom_radius = pillar_radius * 1.3
	column.height = 1.0
	_pillar.mesh = column
	var material := StandardMaterial3D.new()
	material.albedo_color = pillar_color
	material.roughness = 1.0
	_pillar.material_override = material
	add_child(_pillar)
	_build_arc()


func _process(delta: float) -> void:
	if _aiming:
		if _charged:
			_charge(delta)
		else:
			_steer_with_stick(delta)
		if not is_ready():
			cancel_aim()
		else:
			_show_arc()
	_show_mark()
	if not _aiming and _wide and star_close and taln.velocity.y < 0.0 and taln.global_position.y < star_apex * STAR_CLOSE_AT:
		# The camera is on its way down when the star strikes, so its whole ring is seen.
		_end_wide()
	if not _aiming and _wide:
		# Thrown: the whole map stays in view until he comes down.
		_wide_grace -= delta
		if taln.airborne:
			_wide_flew = true
			if _comes_down_within(CLOSE_BEFORE):
				_end_wide()
		elif _wide_flew or _wide_grace <= 0.0:
			_end_wide()
	if _pillar_left <= 0.0:
		return
	_pillar_left = maxf(_pillar_left - delta, 0.0)
	_pillar.visible = _pillar_left > 0.0
	# Shoots up fast, then sinks back into the ground.
	var t: float = 1.0 - _pillar_left / pillar_time
	var height: float = maxf(sin(t * PI) * params().apex * 0.5, 0.01)
	_pillar.scale = Vector3(1.0, height, 1.0)
	_pillar.global_position = _pillar_base + Vector3.UP * height * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if not _aiming or _charged or not (event is InputEventMouseMotion):
		return
	var motion: InputEventMouseMotion = event
	_steer(-motion.relative.x * deg_to_rad(AIM.yaw_per_px), -motion.relative.y * AIM.reach_per_px)


## Ready, and Taln is standing on something to be thrown from.
func is_ready() -> bool:
	return super.is_ready() and taln.is_on_floor() and not taln.airborne


func _aim_range() -> float:
	return params().distance


# --- reach and the throw ----------------------------------------------------

## How far a plain throw reaches: the level's distance, pushed by bargains,
## shortened by Taln's mass.
func reach() -> float:
	return params().distance * taln.loadout.launch_mult * taln.loadout.surge_magnitude_mult / maxf(taln.mass, 0.01)


## How far an overcharged throw can reach.
func max_reach() -> float:
	return reach() * taln.toauma.tuning.overcharge_mult * taln.loadout.overcharge_magnitude_mult


## Whether a throw this far is past reach: the overcharge.
func is_overcharge(distance: float) -> bool:
	return not _star and distance > reach() + 0.01


## The launch velocity for this level, along direction, at magnitude (the
## full-reach throw: no cursor, or off the shared loop).
func launch_velocity(direction: Vector3, magnitude: float) -> Vector3:
	var p: Dictionary = params()
	var g: float = taln.tuning.gravity
	var up: float = sqrt(2.0 * g * p.apex)
	var flight: float = 2.0 * up / g
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	return flat * (p.distance * magnitude * taln.loadout.launch_mult / maxf(taln.mass, 0.01) / flight) + Vector3.UP * up


## The launch velocity that lands distance meters out along direction on
## level ground. Past reach the apex rises in proportion (the overcharge).
func launch_velocity_to(direction: Vector3, distance: float) -> Vector3:
	var g: float = _gravity()
	var up: float = sqrt(2.0 * g * apex_for(distance))
	var flight: float = 2.0 * up / g
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	return flat * (distance / flight) + Vector3.UP * up


## What pulls on him in this throw (m/s²).
func _gravity() -> float:
	return taln.tuning.gravity * (star_gravity if _star else 1.0)


func apex_for(distance: float) -> float:
	if _star:
		return star_apex
	var share: float = distance / maxf(reach(), 0.01)
	var apex: float = params().apex * maxf(charge_min_apex if _charged else 1.0, share)
	if _charged and charge_apex_cap > 0.0:
		apex = minf(apex, maxf(charge_apex_cap, params().apex))
	return apex


## The farthest a charged shot lands.
func charge_limit() -> float:
	return charge_max_reach if charge_max_reach > 0.0 else max_reach()


## Whether a hold charges the shot instead of opening the aim view.
func charges() -> bool:
	return charge_rate > 0.0 and shared_loop()


## How far the held shot is toward its longest, 0–1.
func charge_progress() -> float:
	if not _aiming or not _charged:
		return 0.0
	var low: float = minf(AIM.min_reach, reach())
	return clampf((aim_reach - low) / maxf(charge_limit() - low, 0.01), 0.0, 1.0)


## One frame of a held charge: the aim follows the cursor, the landing runs
## out, faster the longer it is held, and stops at the edge of the bounds.
func _charge(delta: float) -> void:
	var at: Dictionary = cursor_throw()
	if not at.is_empty():
		aim_yaw = atan2(-(at.dir as Vector3).x, -(at.dir as Vector3).z)
	if _star:
		aim_reach = _inside_bounds(_cursor_distance())
		return
	_charge_time += delta
	var rate: float = charge_rate + charge_accel * _charge_time
	aim_reach = _inside_bounds(minf(aim_reach + rate * delta, charge_limit()))


## How far the cursor is, however far that is.
func _cursor_distance() -> float:
	var rig: CameraRig = taln.loadout.camera_rig
	if rig == null or rig.cursor_point() == null:
		return aim_reach
	var at: Vector3 = rig.cursor_point()
	return Vector2(at.x - taln.global_position.x, at.z - taln.global_position.z).length()


## distance along the aim, shortened to land inside charge_bounds.
func _inside_bounds(distance: float) -> float:
	if not charge_bounds.has_area():
		return distance
	var inner: Rect2 = charge_bounds.grow(-BOUNDS_INSET)
	var from := Vector2(taln.global_position.x, taln.global_position.z)
	var dir3: Vector3 = _yaw_dir(aim_yaw)
	var dir := Vector2(dir3.x, dir3.z)
	for axis in 2:
		if dir[axis] > 0.001:
			distance = minf(distance, (inner.end[axis] - from[axis]) / dir[axis])
		elif dir[axis] < -0.001:
			distance = minf(distance, (inner.position[axis] - from[axis]) / dir[axis])
	return maxf(distance, 0.0)


## Where a tap throws: toward the cursor, as far as it is within
## [min_reach, reach()]; {dir, reach}, or empty with no cursor.
func cursor_throw() -> Dictionary:
	var rig: CameraRig = taln.loadout.camera_rig
	if rig == null or rig.cursor_point() == null:
		return {}
	var at: Vector3 = rig.cursor_point()
	var flat := Vector3(at.x - taln.global_position.x, 0.0, at.z - taln.global_position.z)
	var dir: Vector3 = flat.normalized() if flat.length() > 0.05 else _yaw_dir(rig.rotation.y)
	return {"dir": dir, "reach": clampf(flat.length(), minf(AIM.min_reach, reach()), reach())}


func aim_direction() -> Vector3:
	if _pending_dir != Vector3.ZERO:
		return _pending_dir
	return super()


func _fire(origin: Vector3, direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	# An Echo that comes while Taln is still in the air finds no ground to heave.
	if taln.airborne:
		return 0
	var distance: float = _pending_reach
	if distance < 0.0 and shared_loop():
		distance = cursor_throw().get("reach", -1.0)
	if distance >= 0.0:
		taln.launch(launch_velocity_to(direction, distance), star_gravity if _star else 1.0)
	else:
		taln.launch(launch_velocity(direction, magnitude))
	_flash.show_at(origin, pillar_radius * 2.5)
	_pillar_base = origin
	_pillar.global_position = origin
	_pillar.scale = Vector3(1.0, 0.01, 1.0)
	_pillar_left = pillar_time
	_pillar.visible = pillar_time > 0.0
	return 0


# --- the held aim -----------------------------------------------------------

func holds_to_aim() -> bool:
	return shared_loop()


func is_aiming() -> bool:
	return _aiming


## Opens the aim view at the cursor's throw (or straight ahead of the camera).
func begin_aim() -> void:
	if _aiming or not is_ready():
		return
	var rig: CameraRig = taln.loadout.camera_rig
	var start: Dictionary = cursor_throw()
	if start.is_empty():
		start = {"dir": super.aim_direction(), "reach": reach()}
	aim_yaw = atan2(-(start.dir as Vector3).x, -(start.dir as Vector3).z)
	aim_reach = start.reach
	_aiming = true
	_charged = charges()
	_star = _charged and star_ready
	if _star:
		star_aimed.emit(true)
	if _charged:
		aim_reach = minf(AIM.min_reach, reach())
		_charge_time = 0.0
		if rig and charge_bounds.has_area():
			rig.begin_wide_view(charge_bounds)
			_wide = true
			_wide_flew = false
	elif rig:
		rig.begin_aim_view(aim_yaw)
	_show_arc()


## Throws along the aim: overcharged when it reaches past reach().
func release_aim() -> void:
	if not _aiming:
		return
	_close_aim()
	_pending_dir = _yaw_dir(aim_yaw)
	_pending_reach = aim_reach
	var star_was: bool = _star
	var thrown: bool = try_cast(is_overcharge(aim_reach))
	if _star:
		star_aimed.emit(false)
		if thrown:
			star_thrown.emit()
	_pending_dir = Vector3.ZERO
	_pending_reach = -1.0
	_charged = false
	_star = false
	_wide_grace = WIDE_GRACE
	star_close = thrown and star_was
	_left_at = taln.global_position.y
	# In the wide view the ring stays where he will land until he does.
	_ring.visible = _wide


## Closes the aim without throwing (Taln left the ground).
func cancel_aim() -> void:
	if _aiming:
		_close_aim()
		_charged = false
		if _star:
			_star = false
			star_aimed.emit(false)
		_end_wide()


## Whether he is falling and reaches the ground he left within seconds.
func _comes_down_within(seconds: float) -> bool:
	var fall: float = -taln.velocity.y
	var height: float = maxf(taln.global_position.y - _left_at, 0.0)
	return fall > 0.0 and fall * seconds + 0.5 * taln.tuning.gravity * seconds * seconds >= height


func _end_wide() -> void:
	if not _wide:
		return
	_wide = false
	_ring.visible = false
	var rig: CameraRig = taln.loadout.camera_rig
	if rig:
		rig.end_wide_view()


## A disc on Taln while the wide view is open: at that distance he is a
## pixel or two.
func _show_mark() -> void:
	var rig: CameraRig = taln.loadout.camera_rig
	_mark.visible = _wide and rig != null and rig.marker_scale() > 1.5
	if _mark.visible:
		_mark.global_position = taln.get_global_transform_interpolated().origin + Vector3.UP * 0.1
		_mark.scale = Vector3.ONE * rig.marker_scale() * MARK_SHARE


## Turns the aim by yaw radians and moves the landing by reach meters.
func steer(yaw: float, distance: float) -> void:
	_steer(yaw, distance)


func _steer(yaw: float, distance: float) -> void:
	aim_yaw = wrapf(aim_yaw + yaw, -PI, PI)
	aim_reach = clampf(aim_reach + distance, minf(AIM.min_reach, reach()), max_reach())
	var rig: CameraRig = taln.loadout.camera_rig
	if rig:
		rig.set_aim_yaw(aim_yaw)


func _steer_with_stick(delta: float) -> void:
	var stick: Vector2 = Input.get_vector("cam_orbit_left", "cam_orbit_right", "cam_orbit_up", "cam_orbit_down")
	if not stick.is_zero_approx():
		_steer(-stick.x * deg_to_rad(AIM.stick_yaw_rate) * delta, -stick.y * AIM.stick_reach_rate * delta)


func _close_aim() -> void:
	_aiming = false
	_arc.visible = false
	_ring.visible = false
	var rig: CameraRig = taln.loadout.camera_rig
	if rig and not _charged:
		rig.end_aim_view()


func _yaw_dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


# --- the arc ----------------------------------------------------------------

func _build_arc() -> void:
	_arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Drawn after the pixel render's outline pass, like FlashRing.
	_arc_material.render_priority = 1
	var dot := BoxMesh.new()
	dot.size = Vector3.ONE * AIM.arc_dot_size
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = dot
	multimesh.instance_count = AIM.arc_dots
	_arc = MultiMeshInstance3D.new()
	_arc.multimesh = multimesh
	_arc.material_override = _arc_material
	_ring = MeshInstance3D.new()
	_ring.mesh = SkillBehavior.build_ring_mesh(RING_INNER, 1.0, 40)
	_ring.material_override = _arc_material
	_mark = MeshInstance3D.new()
	_mark.mesh = SkillBehavior.build_ring_mesh(0.0, 1.0, 16)
	var mark_material := StandardMaterial3D.new()
	mark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark_material.render_priority = 1
	mark_material.albedo_color = pillar_color
	_mark.material_override = mark_material
	for node: GeometryInstance3D in [_arc, _ring, _mark]:
		node.top_level = true
		node.visible = false
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Dots along the flight the release would make, and a ring where it lands
## the size of Impact's strike there.
func _show_arc() -> void:
	var over: bool = is_overcharge(aim_reach)
	_arc_material.albedo_color = PALETTE.color(&"agony_light" if _star else (AIM.overcharge_role if over else AIM.plain_role))
	var origin: Vector3 = taln.global_position
	var velocity: Vector3 = launch_velocity_to(_yaw_dir(aim_yaw), aim_reach)
	var g: float = _gravity()
	var flight: float = 2.0 * velocity.y / g
	var count: int = _arc.multimesh.instance_count
	var rig: CameraRig = taln.loadout.camera_rig
	# Pulled out to the whole map, the dots and the ring grow to stay readable.
	var marker: float = rig.marker_scale() if rig else 1.0
	var dot_basis: Basis = Basis.IDENTITY.scaled(Vector3.ONE * marker)
	for i in count:
		var t: float = flight * float(i + 1) / float(count + 1)
		var at: Vector3 = origin + Vector3(velocity.x, 0.0, velocity.z) * t + Vector3.UP * (velocity.y * t - 0.5 * g * t * t)
		_arc.multimesh.set_instance_transform(i, Transform3D(dot_basis, at))
	var land: Vector3 = origin + Vector3(velocity.x, 0.0, velocity.z) * flight
	if rig and rig.ground:
		land.y = rig.ground.get_surface_height_at(land.x, land.z)
	var radius: float = 1.0
	var impact: Impact = taln.loadout.get_behavior(&"impact") as Impact
	if impact:
		radius = maxf(impact.strike_for(velocity.y).y, radius)
	if marker > 1.5:
		radius = maxf(radius, marker)
	_ring.global_position = land + Vector3.UP * 0.05
	_ring.scale = Vector3(radius, 1.0, radius)
	_arc.visible = true
	_ring.visible = true
