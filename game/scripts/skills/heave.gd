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
## level_params keys: distance (m, the reach before mass), apex (m).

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

var _aiming: bool = false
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
	return distance > reach() + 0.01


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
	var g: float = taln.tuning.gravity
	var up: float = sqrt(2.0 * g * apex_for(distance))
	var flight: float = 2.0 * up / g
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	return flat * (distance / flight) + Vector3.UP * up


func apex_for(distance: float) -> float:
	var share: float = distance / maxf(reach(), 0.01)
	return params().apex * maxf(charge_min_apex if _charged else 1.0, share)


## Whether a hold charges the shot instead of opening the aim view.
func charges() -> bool:
	return charge_rate > 0.0 and shared_loop()


## How far the held shot is toward its longest, 0–1.
func charge_progress() -> float:
	if not _aiming or not _charged:
		return 0.0
	var low: float = minf(AIM.min_reach, reach())
	return clampf((aim_reach - low) / maxf(max_reach() - low, 0.01), 0.0, 1.0)


## One frame of a held charge: the aim follows the cursor, the landing runs out.
func _charge(delta: float) -> void:
	var at: Dictionary = cursor_throw()
	if not at.is_empty():
		aim_yaw = atan2(-(at.dir as Vector3).x, -(at.dir as Vector3).z)
	aim_reach = minf(aim_reach + charge_rate * delta, max_reach())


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
		taln.launch(launch_velocity_to(direction, distance))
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
	if _charged:
		aim_reach = minf(AIM.min_reach, reach())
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
	try_cast(is_overcharge(aim_reach))
	_pending_dir = Vector3.ZERO
	_pending_reach = -1.0
	_charged = false


## Closes the aim without throwing (Taln left the ground).
func cancel_aim() -> void:
	if _aiming:
		_close_aim()
		_charged = false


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
	for node: GeometryInstance3D in [_arc, _ring]:
		node.top_level = true
		node.visible = false
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Dots along the flight the release would make, and a ring where it lands
## the size of Impact's strike there.
func _show_arc() -> void:
	var over: bool = is_overcharge(aim_reach)
	_arc_material.albedo_color = PALETTE.color(AIM.overcharge_role if over else AIM.plain_role)
	var origin: Vector3 = taln.global_position
	var velocity: Vector3 = launch_velocity_to(_yaw_dir(aim_yaw), aim_reach)
	var g: float = taln.tuning.gravity
	var flight: float = 2.0 * velocity.y / g
	var count: int = _arc.multimesh.instance_count
	for i in count:
		var t: float = flight * float(i + 1) / float(count + 1)
		var at: Vector3 = origin + Vector3(velocity.x, 0.0, velocity.z) * t + Vector3.UP * (velocity.y * t - 0.5 * g * t * t)
		_arc.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	var land: Vector3 = origin + Vector3(velocity.x, 0.0, velocity.z) * flight
	var rig: CameraRig = taln.loadout.camera_rig
	if rig and rig.ground:
		land.y = rig.ground.get_surface_height_at(land.x, land.z)
	var radius: float = 1.0
	var impact: Impact = taln.loadout.get_behavior(&"impact") as Impact
	if impact:
		radius = maxf(impact.strike_for(velocity.y).y, radius)
	_ring.global_position = land + Vector3.UP * 0.05
	_ring.scale = Vector3(radius, 1.0, radius)
	_arc.visible = true
	_ring.visible = true
